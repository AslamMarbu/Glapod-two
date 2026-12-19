import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../engine/pop_spell_controller.dart';
import '../models/difficulty_level.dart';
import '../theme/pop_spell_theme.dart';
import '../widgets/balloon_canvas.dart';
import '../widgets/game_hud.dart';
import '../widgets/game_modals.dart';
import '../widgets/sky_backdrop.dart';
import '../widgets/word_tray.dart';

/// Active gameplay screen with sky scenery, top HUD, hint card, 60fps balloon
/// playfield, animated point/loss banner, bottom word tray, blurred pause
/// protection, and round summary / game over overlays.
class GameplayScreen extends StatelessWidget {
  final PopSpellController controller;

  const GameplayScreen({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final bool isPaused = controller.phase == GamePhase.paused;
    final bool isPlaying = controller.phase == GamePhase.playing;
    final currentWordItem = controller.currentWordItem;
    final banner = controller.bannerMessage;

    final Widget playfieldContent = Stack(
      fit: StackFit.expand,
      children: [
        const SkyBackdrop(
          imageOpacity: 0.55,
          overlayColors: [
            Color(0x80E0F2FE),
            Color(0x00FFFFFF),
            Color(0xA6ECFDF5),
          ],
          overlayStops: [0.0, 0.5, 1.0],
        ),
        Column(
          children: [
            GameTopHud(
              hearts: controller.hearts,
              maxHearts: PopSpellController.initialHearts,
              currentWordNumber: math.min(
                controller.wordIndex + 1,
                math.max(1, controller.roundWords.length),
              ),
              totalWords: controller.roundWords.length,
              score: controller.score,
              muted: controller.muted,
              onPause: controller.pauseGame,
              onToggleMute: controller.toggleMute,
            ),
            if (currentWordItem != null)
              PictureClueCard(
                level: controller.selectedLevel,
                wordItem: currentWordItem,
                onHearWord: () {
                  controller.soundEngine.speakWord(currentWordItem.word);
                },
              ),
            GameplayVolumeBanner(
              muted: controller.muted,
              showVolumeTip: controller.showVolumeTip,
              onTurnOnSound: () =>
                  controller.unmuteAndTest(currentWordItem?.word),
              onTestSound: () => controller.soundEngine
                  .playTestSound(currentWordItem?.word),
              onDismissTip: controller.dismissVolumeTip,
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (currentWordItem != null)
                    BalloonCanvas(
                      wordItem: currentWordItem,
                      wordInstanceKey: controller.wordInstanceKey,
                      targetIndex: controller.targetIndex,
                      config: controller.activeConfig,
                      paused: !isPlaying,
                      autoPopEvent: controller.autoPopEvent,
                      soundEngine: controller.soundEngine,
                      onCorrectLetter: controller.handleCorrectLetter,
                      onWrongTap: controller.handleWrongTap,
                      onTargetMissed: controller.handleTargetMissed,
                    ),
                  if (banner != null)
                    IgnorePointer(
                      child: Align(
                        alignment: const Alignment(0.0, -0.34),
                        child: _PopBounceBanner(
                          key: ValueKey('${banner.text}-${banner.tone}'),
                          message: banner,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (currentWordItem != null)
              WordTray(
                word: currentWordItem.word,
                targetIndex: controller.targetIndex,
                visibilityMode: controller.activeConfig.wordVisibility,
                flashVisible: controller.flashVisible,
                flashProgress: controller.flashProgress,
                wordPeekVisible: controller.wordPeekVisible,
                onTogglePeekWord: controller.togglePeekWord,
                onSkipWord: controller.selectedLevel == DifficultyLevel.advanced
                    ? controller.handleSkipWord
                    : null,
                canSkipWord:
                    controller.selectedLevel == DifficultyLevel.advanced &&
                        controller.wordTimingFinished,
                letterTimeLeftMs: controller.letterTimeLeftMs,
                letterTotalTimeMs: controller.letterTotalTimeMs,
                skippedIndices: controller.skippedIndices,
                streak: controller.streak,
                shakeTrigger: controller.shakeTrigger,
              ),
          ],
        ),
      ],
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        // Blur & dim background completely while paused so word cannot be read
        IgnorePointer(
          ignoring: isPaused,
          child: isPaused
              ? ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Opacity(
                    opacity: 0.35,
                    child: Transform.scale(
                      scale: 1.01,
                      child: playfieldContent,
                    ),
                  ),
                )
              : playfieldContent,
        ),

        // Pause Overlay
        if (isPaused)
          PauseModal(
            level: controller.selectedLevel,
            onResume: controller.resumeGame,
            onRestart: controller.restartFromPause,
            onHome: controller.exitToMenuFromPause,
          ),

        // Round Complete Summary Overlay
        if (controller.phase == GamePhase.roundSummary &&
            controller.roundSummary != null)
          RoundSummaryModal(
            summary: controller.roundSummary!,
            hasMoreWordsInLevel: controller.hasMoreWordsInLevel,
            onContinueLevel: () =>
                controller.startRound(controller.selectedLevel),
            onNextLevel: (nextLevel) => controller.startRound(nextLevel),
            onReplayMastered: () => controller.startRound(
              controller.selectedLevel,
              resetCycleFirst: true,
            ),
            onHome: controller.backToTitleMenu,
          ),

        // Out of Hearts Game Over Overlay
        if (controller.phase == GamePhase.gameOver)
          GameOverModal(
            level: controller.selectedLevel,
            score: controller.score,
            levelTotalPoints: controller.progress
                .forLevel(controller.selectedLevel)
                .totalPoints,
            wordsCompleted: controller.completedWordsInRound,
            onTryAgain: () => controller.startRound(controller.selectedLevel),
            onHome: controller.backToTitleMenu,
          ),
      ],
    );
  }
}

class _PopBounceBanner extends StatefulWidget {
  final BannerMessage message;

  const _PopBounceBanner({
    super.key,
    required this.message,
  });

  @override
  State<_PopBounceBanner> createState() => _PopBounceBannerState();
}

class _PopBounceBannerState extends State<_PopBounceBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.75, end: 1.12)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 55,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.12, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
    ]).animate(_animController);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    switch (widget.message.tone) {
      case BannerTone.loss:
        bgColor = PopSpellTheme.rose600;
        break;
      case BannerTone.info:
        bgColor = PopSpellTheme.violet600;
        break;
      case BannerTone.success:
        bgColor = PopSpellTheme.emerald600;
        break;
    }

    return ScaleTransition(
      scale: _scaleAnim,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x380F172A),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Text(
          widget.message.text,
          textAlign: TextAlign.center,
          style: PopSpellTheme.display(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
