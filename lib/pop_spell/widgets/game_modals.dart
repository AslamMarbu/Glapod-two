import 'dart:ui';
import 'package:flutter/material.dart';
import '../data/levels_data.dart';
import '../models/difficulty_level.dart';
import '../models/player_progress.dart';
import '../models/word_item.dart';
import '../theme/pop_spell_theme.dart';

class PauseModal extends StatelessWidget {
  final DifficultyLevel level;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onHome;

  const PauseModal({
    super.key,
    required this.level,
    required this.onResume,
    required this.onRestart,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          color: PopSpellTheme.slate900.withValues(alpha: 0.65),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x330F172A),
                    blurRadius: 28,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Game Paused',
                    style: PopSpellTheme.display(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: PopSpellTheme.slate900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${kLevelConfigs[level]!.title} Level',
                    style: PopSpellTheme.body(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: PopSpellTheme.slate500,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _ModalButton(
                    onTap: onResume,
                    height: 48,
                    backgroundColor: PopSpellTheme.sky600,
                    foregroundColor: Colors.white,
                    icon: Icons.play_arrow_rounded,
                    label: 'Resume',
                    isDisplay: true,
                  ),
                  const SizedBox(height: 10),
                  _ModalButton(
                    onTap: onRestart,
                    height: 44,
                    backgroundColor: PopSpellTheme.slate100,
                    foregroundColor: PopSpellTheme.slate800,
                    icon: Icons.refresh_rounded,
                    label: 'Restart Round',
                  ),
                  const SizedBox(height: 10),
                  _ModalButton(
                    onTap: onHome,
                    height: 44,
                    backgroundColor: PopSpellTheme.slate100,
                    foregroundColor: PopSpellTheme.slate700,
                    icon: Icons.home_rounded,
                    label: 'Back to Menu',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RoundSummaryModal extends StatelessWidget {
  final RoundSummaryData summary;
  final bool hasMoreWordsInLevel;
  final VoidCallback onContinueLevel;
  final void Function(DifficultyLevel nextLevel) onNextLevel;
  final VoidCallback onReplayMastered;
  final VoidCallback onHome;

  const RoundSummaryModal({
    super.key,
    required this.summary,
    required this.hasMoreWordsInLevel,
    required this.onContinueLevel,
    required this.onNextLevel,
    required this.onReplayMastered,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    final int levelIdx = kLevelOrder.indexOf(summary.level);
    final DifficultyLevel? nextLevel =
        (levelIdx >= 0 && levelIdx < kLevelOrder.length - 1)
            ? kLevelOrder[levelIdx + 1]
            : null;

    return Positioned.fill(
      child: Container(
        color: PopSpellTheme.slate900.withValues(alpha: 0.55),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330F172A),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 5 Stars Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final bool earned = (index + 1) <= summary.starsEarned;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Icon(
                          earned
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: earned ? 34 : 32,
                          color: earned
                              ? PopSpellTheme.amber400
                              : PopSpellTheme.slate200,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),

                  // Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        summary.levelMasteredNow
                            ? Icons.emoji_events_rounded
                            : Icons.auto_awesome_rounded,
                        size: 24,
                        color: summary.levelMasteredNow
                            ? PopSpellTheme.amber500
                            : PopSpellTheme.sky500,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        summary.levelMasteredNow
                            ? 'Level Mastered!'
                            : 'Great Spelling!',
                        style: PopSpellTheme.display(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: PopSpellTheme.slate900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Round stats
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    children: [
                      RichText(
                        text: TextSpan(
                          style: PopSpellTheme.body(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: PopSpellTheme.slate600,
                          ),
                          children: [
                            const TextSpan(text: 'Round: '),
                            TextSpan(
                              text: '+${summary.score} pts',
                              style: PopSpellTheme.monoNum(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: PopSpellTheme.slate900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '·',
                        style: PopSpellTheme.body(color: PopSpellTheme.slate400),
                      ),
                      RichText(
                        text: TextSpan(
                          style: PopSpellTheme.body(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: PopSpellTheme.slate600,
                          ),
                          children: [
                            const TextSpan(text: 'Best Streak: '),
                            TextSpan(
                              text: '${summary.bestStreak}x',
                              style: PopSpellTheme.monoNum(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: PopSpellTheme.slate900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  RichText(
                    text: TextSpan(
                      style: PopSpellTheme.body(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: PopSpellTheme.amber700,
                      ),
                      children: [
                        TextSpan(
                          text:
                              '${kLevelConfigs[summary.level]!.title} Total: ',
                        ),
                        TextSpan(
                          text:
                              '${PopSpellTheme.formatNumber(summary.levelTotalPoints)} pts',
                          style: PopSpellTheme.monoNum(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: PopSpellTheme.amber700,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Spelled Words Review Box
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 165),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: PopSpellTheme.slate50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Words you spelled',
                            style: PopSpellTheme.body(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: PopSpellTheme.slate500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (summary.wordsCompleted.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: summary.wordsCompleted.map((item) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: PopSpellTheme.slate200,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        item.emoji,
                                        style: const TextStyle(fontSize: 15),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        item.word,
                                        style: PopSpellTheme.display(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: PopSpellTheme.slate800,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            )
                          else
                            Text(
                              'No completed words this round — try the next batch!',
                              style: PopSpellTheme.body(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: PopSpellTheme.slate500,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Action Buttons
                  if (hasMoreWordsInLevel)
                    _ModalButton(
                      onTap: onContinueLevel,
                      height: 48,
                      backgroundColor: PopSpellTheme.emerald600,
                      foregroundColor: Colors.white,
                      trailingIcon: Icons.arrow_forward_rounded,
                      label: 'Next 5 New Words',
                      isDisplay: true,
                    )
                  else
                    _ModalButton(
                      onTap: onReplayMastered,
                      height: 48,
                      backgroundColor: PopSpellTheme.emerald600,
                      foregroundColor: Colors.white,
                      icon: Icons.refresh_rounded,
                      label: 'Play Fresh Shuffle',
                      isDisplay: true,
                    ),

                  if (nextLevel != null) ...[
                    const SizedBox(height: 10),
                    _ModalButton(
                      onTap: () => onNextLevel(nextLevel),
                      height: 44,
                      backgroundColor: PopSpellTheme.sky600,
                      foregroundColor: Colors.white,
                      trailingIcon: Icons.arrow_forward_rounded,
                      label: 'Try ${kLevelConfigs[nextLevel]!.title}',
                      isDisplay: true,
                      fontSize: 16,
                    ),
                  ],

                  const SizedBox(height: 10),
                  _ModalButton(
                    onTap: onHome,
                    height: 44,
                    backgroundColor: PopSpellTheme.slate100,
                    foregroundColor: PopSpellTheme.slate700,
                    icon: Icons.home_rounded,
                    label: 'Level Menu',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GameOverModal extends StatelessWidget {
  final DifficultyLevel level;
  final int score;
  final int levelTotalPoints;
  final List<WordItem> wordsCompleted;
  final VoidCallback onTryAgain;
  final VoidCallback onHome;

  const GameOverModal({
    super.key,
    required this.level,
    required this.score,
    required this.levelTotalPoints,
    required this.wordsCompleted,
    required this.onTryAgain,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    final int count = wordsCompleted.length;
    return Positioned.fill(
      child: Container(
        color: PopSpellTheme.slate900.withValues(alpha: 0.55),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330F172A),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🎈', style: TextStyle(fontSize: 40)),
                const SizedBox(height: 8),
                Text(
                  'Out of Hearts!',
                  style: PopSpellTheme.display(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: PopSpellTheme.slate900,
                  ),
                ),
                const SizedBox(height: 6),
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: PopSpellTheme.body(
                      fontSize: 14,
                      color: PopSpellTheme.slate600,
                    ),
                    children: [
                      const TextSpan(text: 'You spelled '),
                      TextSpan(
                        text: '$count',
                        style: PopSpellTheme.monoNum(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: PopSpellTheme.slate900,
                        ),
                      ),
                      TextSpan(
                        text:
                            ' ${count == 1 ? 'word' : 'words'} and earned ',
                      ),
                      TextSpan(
                        text: '+$score',
                        style: PopSpellTheme.monoNum(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: PopSpellTheme.slate900,
                        ),
                      ),
                      const TextSpan(text: ' pts.'),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    style: PopSpellTheme.body(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: PopSpellTheme.amber700,
                    ),
                    children: [
                      TextSpan(text: '${kLevelConfigs[level]!.title} Total: '),
                      TextSpan(
                        text:
                            '${PopSpellTheme.formatNumber(levelTotalPoints)} pts',
                        style: PopSpellTheme.monoNum(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: PopSpellTheme.amber700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _ModalButton(
                  onTap: onTryAgain,
                  height: 48,
                  backgroundColor: PopSpellTheme.sky600,
                  foregroundColor: Colors.white,
                  icon: Icons.refresh_rounded,
                  label: 'Play Again',
                  isDisplay: true,
                ),
                const SizedBox(height: 10),
                _ModalButton(
                  onTap: onHome,
                  height: 44,
                  backgroundColor: PopSpellTheme.slate100,
                  foregroundColor: PopSpellTheme.slate700,
                  icon: Icons.home_rounded,
                  label: 'Level Menu',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SoundOffPromptModal extends StatelessWidget {
  final VoidCallback onEnableAndStart;
  final VoidCallback onPlayWithoutSound;

  const SoundOffPromptModal({
    super.key,
    required this.onEnableAndStart,
    required this.onPlayWithoutSound,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: PopSpellTheme.slate900.withValues(alpha: 0.55),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330F172A),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: PopSpellTheme.amber100,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.volume_up_rounded,
                    size: 28,
                    color: PopSpellTheme.amber600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Turn On Sound First!',
                  style: PopSpellTheme.display(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: PopSpellTheme.slate900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sound is currently muted. Turn up your phone volume and enable sound so you can hear each word clearly.',
                  textAlign: TextAlign.center,
                  style: PopSpellTheme.body(
                    fontSize: 14,
                    color: PopSpellTheme.slate600,
                  ),
                ),
                const SizedBox(height: 20),
                _ModalButton(
                  onTap: onEnableAndStart,
                  height: 48,
                  backgroundColor: PopSpellTheme.sky600,
                  foregroundColor: Colors.white,
                  label: 'Turn On Sound & Start',
                  isDisplay: true,
                  fontSize: 16,
                ),
                const SizedBox(height: 10),
                _ModalButton(
                  onTap: onPlayWithoutSound,
                  height: 44,
                  backgroundColor: PopSpellTheme.slate100,
                  foregroundColor: PopSpellTheme.slate700,
                  label: 'Play Without Sound',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ResetProgressConfirmModal extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onConfirmReset;

  const ResetProgressConfirmModal({
    super.key,
    required this.onCancel,
    required this.onConfirmReset,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: PopSpellTheme.slate900.withValues(alpha: 0.50),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2E0F172A),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Reset All Progress?',
                  style: PopSpellTheme.display(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: PopSpellTheme.slate900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'This clears saved scores, stars, and points across all three levels.',
                  textAlign: TextAlign.center,
                  style: PopSpellTheme.body(
                    fontSize: 14,
                    color: PopSpellTheme.slate600,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _ModalButton(
                        onTap: onCancel,
                        height: 44,
                        backgroundColor: PopSpellTheme.slate100,
                        foregroundColor: PopSpellTheme.slate800,
                        label: 'Cancel',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ModalButton(
                        onTap: onConfirmReset,
                        height: 44,
                        backgroundColor: PopSpellTheme.rose600,
                        foregroundColor: Colors.white,
                        label: 'Reset',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModalButton extends StatelessWidget {
  final VoidCallback onTap;
  final double height;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;
  final IconData? trailingIcon;
  final String label;
  final bool isDisplay;
  final double? fontSize;

  const _ModalButton({
    required this.onTap,
    required this.height,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
    this.trailingIcon,
    required this.label,
    this.isDisplay = false,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: isDisplay ? 22 : 18, color: foregroundColor),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: isDisplay
                    ? PopSpellTheme.display(
                        fontSize: fontSize ?? 18,
                        fontWeight: FontWeight.w700,
                        color: foregroundColor,
                      )
                    : PopSpellTheme.body(
                        fontSize: fontSize ?? 14,
                        fontWeight: FontWeight.w600,
                        color: foregroundColor,
                      ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                Icon(
                  trailingIcon,
                  size: isDisplay ? 20 : 18,
                  color: foregroundColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
