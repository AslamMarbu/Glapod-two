import 'package:flutter/material.dart';
import '../data/levels_data.dart';
import '../data/word_bank.dart';
import '../models/difficulty_level.dart';
import '../models/player_progress.dart';
import '../services/sound_engine.dart';
import '../theme/pop_spell_theme.dart';
import '../widgets/game_modals.dart';
import '../widgets/pop_spell_logo.dart';
import '../widgets/sky_backdrop.dart';

class TitleScreen extends StatefulWidget {
  final DifficultyLevel selectedLevel;
  final void Function(DifficultyLevel level) onSelectLevel;
  final void Function(DifficultyLevel level, {bool resetCycleFirst}) onStartGame;
  final VoidCallback onResetAllProgress;
  final VoidCallback onOpenHistory;
  final VoidCallback? onExit;
  final PlayerProgress progress;
  final bool muted;
  final VoidCallback onToggleMute;
  final PopSpellSoundEngine soundEngine;

  const TitleScreen({
    super.key,
    required this.selectedLevel,
    required this.onSelectLevel,
    required this.onStartGame,
    required this.onResetAllProgress,
    required this.onOpenHistory,
    this.onExit,
    required this.progress,
    required this.muted,
    required this.onToggleMute,
    required this.soundEngine,
  });

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> {
  bool _confirmReset = false;
  DifficultyLevel? _soundPromptLevel;
  bool _testedVolume = false;

  void _handleLaunchAttempt(
    DifficultyLevel level, {
    bool resetCycleFirst = false,
  }) {
    if (widget.muted) {
      setState(() => _soundPromptLevel = level);
      return;
    }
    widget.onStartGame(level, resetCycleFirst: resetCycleFirst);
  }

  @override
  Widget build(BuildContext context) {
    final selectedConfig = kLevelConfigs[widget.selectedLevel]!;
    final selectedProg = widget.progress.forLevel(widget.selectedLevel);
    final totalInSelected =
        PopSpellWordBank.forLevel(widget.selectedLevel).length;
    final remainingInSelected =
        totalInSelected - selectedProg.usedWords.length;
    final cumulativePoints = widget.progress.cumulativePoints;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Illustrated Sky & Meadow Backdrop
        const SkyBackdrop(),

        // Ambient Floating Balloons
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AmbientFloatingBalloons(),
        ),

        // Main Interactive Content
        Column(
          children: [
            // Top Action Row (Optional Back + History + Reset + Mute)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.onExit != null) ...[
                        _TopPillButton(
                          onTap: widget.onExit!,
                          icon: Icons.arrow_back_rounded,
                          iconColor: PopSpellTheme.slate800,
                          label: 'Back',
                        ),
                        const SizedBox(width: 8),
                      ],
                      _TopPillButton(
                        onTap: widget.onOpenHistory,
                        icon: Icons.history_rounded,
                        iconColor: PopSpellTheme.sky600,
                        label: 'History',
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _TopIconButton(
                        onTap: () => setState(() => _confirmReset = true),
                        tooltip: 'Reset progress',
                        icon: Icons.replay_rounded,
                        iconColor: PopSpellTheme.slate700,
                      ),
                      const SizedBox(width: 8),
                      _TopIconButton(
                        onTap: widget.onToggleMute,
                        tooltip: widget.muted ? 'Unmute sound' : 'Mute sound',
                        icon: widget.muted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        iconColor: widget.muted
                            ? PopSpellTheme.rose600
                            : PopSpellTheme.sky700,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Title Lockup & Cumulative Points
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Column(
                children: [
                  const PopSpellLogo(fontSize: 44),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.82),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Pop falling letter balloons in order to spell!',
                          style: PopSpellTheme.body(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: PopSpellTheme.slate800,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: widget.onOpenHistory,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: PopSpellTheme.amber50.withValues(alpha: 0.96),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: PopSpellTheme.amber300),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x100F172A),
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.emoji_events_rounded,
                                size: 15,
                                color: PopSpellTheme.amber500,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${PopSpellTheme.formatNumber(cumulativePoints)} pts',
                                style: PopSpellTheme.monoNum(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: PopSpellTheme.amber900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Level Selection Cards
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: kLevelOrder.map((levelId) {
                        final cfg = kLevelConfigs[levelId]!;
                        final prog = widget.progress.forLevel(levelId);
                        final bool isSelected = widget.selectedLevel == levelId;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _LevelCard(
                            title: cfg.title,
                            accentColor: cfg.accentColor,
                            speedLabel: cfg.speedLabel,
                            hintModeLabel: cfg.hintModeLabel,
                            pointsPerLetter: cfg.pointsPerLetter,
                            wordBonusPoints: cfg.wordBonusPoints,
                            lastStars: prog.lastStars,
                            totalPoints: prog.totalPoints,
                            bestScore: prog.bestScore,
                            selected: isSelected,
                            onTap: () => widget.onSelectLevel(levelId),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),

            // Volume Check Banner & Start CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 448),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.muted)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: PopSpellTheme.amber100,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: PopSpellTheme.amber400,
                            width: 2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x140F172A),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.volume_off_rounded,
                              size: 18,
                              color: PopSpellTheme.rose600,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sound is OFF! Turn on sound & phone volume before playing.',
                                style: PopSpellTheme.body(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: PopSpellTheme.amber950,
                                  height: 1.25,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () {
                                widget.onToggleMute();
                                widget.soundEngine.playTestSound('READY');
                                setState(() => _testedVolume = true);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: PopSpellTheme.amber600,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Turn On',
                                  style: PopSpellTheme.body(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: PopSpellTheme.amber50.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: PopSpellTheme.amber300),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x140F172A),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.notifications_active_rounded,
                              size: 18,
                              color: PopSpellTheme.amber600,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _testedVolume
                                    ? 'Make sure you heard the voice & chime — keep phone volume ON.'
                                    : 'Keep phone volume ON before starting to hear words!',
                                style: PopSpellTheme.body(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: PopSpellTheme.amber950,
                                  height: 1.25,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () {
                                widget.soundEngine.playTestSound('READY');
                                setState(() => _testedVolume = true);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: _testedVolume
                                      ? PopSpellTheme.emerald600
                                      : PopSpellTheme.sky600,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_testedVolume) ...[
                                      const Icon(
                                        Icons.check_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    Text(
                                      _testedVolume ? 'Test Again' : 'Test Sound',
                                      style: PopSpellTheme.body(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 8),

                    // Primary Start / Replay CTA Button
                    Material(
                      color: remainingInSelected <= 0
                          ? PopSpellTheme.emerald600
                          : PopSpellTheme.sky600,
                      borderRadius: BorderRadius.circular(16),
                      elevation: 4,
                      shadowColor: const Color(0x330F172A),
                      child: InkWell(
                        onTap: () => _handleLaunchAttempt(
                          widget.selectedLevel,
                          resetCycleFirst: remainingInSelected <= 0,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                remainingInSelected <= 0
                                    ? Icons.replay_rounded
                                    : Icons.play_arrow_rounded,
                                size: remainingInSelected <= 0 ? 22 : 26,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                remainingInSelected <= 0
                                    ? 'Replay ${selectedConfig.title} (Fresh Words)'
                                    : 'Start ${selectedConfig.title}',
                                style: PopSpellTheme.display(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // Sound Off Alert Modal
        if (_soundPromptLevel != null)
          SoundOffPromptModal(
            onEnableAndStart: () {
              final lvl = _soundPromptLevel!;
              setState(() => _soundPromptLevel = null);
              if (widget.muted) {
                widget.onToggleMute();
              }
              final exhausted = widget.progress.forLevel(lvl).usedWords.length >=
                  PopSpellWordBank.forLevel(lvl).length;
              widget.onStartGame(lvl, resetCycleFirst: exhausted);
            },
            onPlayWithoutSound: () {
              final lvl = _soundPromptLevel!;
              setState(() => _soundPromptLevel = null);
              final exhausted = widget.progress.forLevel(lvl).usedWords.length >=
                  PopSpellWordBank.forLevel(lvl).length;
              widget.onStartGame(lvl, resetCycleFirst: exhausted);
            },
          ),

        // Reset Progress Confirmation Modal
        if (_confirmReset)
          ResetProgressConfirmModal(
            onCancel: () => setState(() => _confirmReset = false),
            onConfirmReset: () {
              widget.onResetAllProgress();
              setState(() => _confirmReset = false);
            },
          ),
      ],
    );
  }
}

class _TopPillButton extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  final Color iconColor;
  final String label;

  const _TopPillButton({
    required this.onTap,
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.90),
      borderRadius: BorderRadius.circular(16),
      elevation: 1,
      shadowColor: const Color(0x220F172A),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: iconColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: PopSpellTheme.body(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: PopSpellTheme.slate800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final String tooltip;
  final IconData icon;
  final Color iconColor;

  const _TopIconButton({
    required this.onTap,
    required this.tooltip,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        elevation: 1,
        shadowColor: const Color(0x220F172A),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 20, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  final String title;
  final Color accentColor;
  final String speedLabel;
  final String hintModeLabel;
  final int pointsPerLetter;
  final int wordBonusPoints;
  final int lastStars;
  final int totalPoints;
  final int bestScore;
  final bool selected;
  final VoidCallback onTap;

  const _LevelCard({
    required this.title,
    required this.accentColor,
    required this.speedLabel,
    required this.hintModeLabel,
    required this.pointsPerLetter,
    required this.wordBonusPoints,
    required this.lastStars,
    required this.totalPoints,
    required this.bestScore,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: selected ? Colors.white : Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? PopSpellTheme.sky500 : Colors.transparent,
          width: selected ? 3.0 : 1.0,
        ),
        boxShadow: selected
            ? const [
                BoxShadow(
                  color: Color(0x220F172A),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x120F172A),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row: Accent Dot + Title | 5 Stars + Total Points
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              title,
                              overflow: TextOverflow.ellipsis,
                              style: PopSpellTheme.display(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: PopSpellTheme.slate900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(5, (idx) {
                            final earned = (idx + 1) <= lastStars;
                            return Icon(
                              earned
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 15,
                              color: earned
                                  ? PopSpellTheme.amber400
                                  : PopSpellTheme.slate300,
                            );
                          }),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: PopSpellTheme.amber50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: PopSpellTheme.amber200),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.emoji_events_rounded,
                                size: 13,
                                color: PopSpellTheme.amber500,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${PopSpellTheme.formatNumber(totalPoints)} pts',
                                style: PopSpellTheme.monoNum(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: PopSpellTheme.amber900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                // Gameplay Summary Line
                Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: Text(
                    '$speedLabel · $hintModeLabel',
                    style: PopSpellTheme.body(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: PopSpellTheme.slate600,
                    ),
                  ),
                ),

                const SizedBox(height: 6),

                // Per-Level Point System Line
                Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          '+$pointsPerLetter pts/letter · +$wordBonusPoints word bonus',
                          style: PopSpellTheme.body(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: PopSpellTheme.slate500,
                          ),
                        ),
                      ),
                      if (bestScore > 0) ...[
                        const SizedBox(width: 8),
                        Text(
                          'Best round: $bestScore',
                          style: PopSpellTheme.monoNum(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: PopSpellTheme.slate700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
