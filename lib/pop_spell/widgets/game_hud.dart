import 'package:flutter/material.dart';
import '../models/difficulty_level.dart';
import '../models/word_item.dart';
import '../theme/pop_spell_theme.dart';

/// Compact top HUD bar (Pause, 3 Hearts, Word Counter + Score, Mute Toggle).
class GameTopHud extends StatelessWidget {
  final int hearts;
  final int maxHearts;
  final int currentWordNumber;
  final int totalWords;
  final int score;
  final bool muted;
  final VoidCallback onPause;
  final VoidCallback onToggleMute;

  const GameTopHud({
    super.key,
    required this.hearts,
    required this.maxHearts,
    required this.currentWordNumber,
    required this.totalWords,
    required this.score,
    required this.muted,
    required this.onPause,
    required this.onToggleMute,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              _HudIconButton(
                onTap: onPause,
                tooltip: 'Pause game',
                child: const Icon(
                  Icons.pause_rounded,
                  size: 22,
                  color: PopSpellTheme.slate800,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140F172A),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(maxHearts, (i) {
                    final bool active = i < hearts;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: AnimatedScale(
                        scale: active ? 1.0 : 0.9,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          active
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 20,
                          color: active
                              ? PopSpellTheme.rose500
                              : PopSpellTheme.slate300,
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.90),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x140F172A),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$currentWordNumber/$totalWords',
                  style: PopSpellTheme.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: PopSpellTheme.slate600,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '·',
                    style: PopSpellTheme.body(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: PopSpellTheme.slate300,
                    ),
                  ),
                ),
                Text(
                  '$score',
                  style: PopSpellTheme.monoNum(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: PopSpellTheme.slate900,
                  ),
                ),
              ],
            ),
          ),
          _HudIconButton(
            onTap: onToggleMute,
            tooltip: muted ? 'Unmute sound' : 'Mute sound',
            child: Icon(
              muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              size: 22,
              color: muted ? PopSpellTheme.rose600 : PopSpellTheme.sky700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HudIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final String tooltip;
  final Widget child;

  const _HudIconButton({
    required this.onTap,
    required this.tooltip,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(16),
        elevation: 1,
        shadowColor: const Color(0x240F172A),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

/// Colorful level-themed Picture Clue, Hint, and Hear Voice Replay Banner.
class PictureClueCard extends StatelessWidget {
  final DifficultyLevel level;
  final WordItem wordItem;
  final VoidCallback onHearWord;

  const PictureClueCard({
    super.key,
    required this.level,
    required this.wordItem,
    required this.onHearWord,
  });

  @override
  Widget build(BuildContext context) {
    final List<Color> gradientColors;
    final Color borderColor;

    switch (level) {
      case DifficultyLevel.beginner:
        gradientColors = const [
          PopSpellTheme.emerald100,
          PopSpellTheme.amber50,
          PopSpellTheme.sky100,
        ];
        borderColor = PopSpellTheme.emerald400;
        break;
      case DifficultyLevel.intermediate:
        gradientColors = const [
          PopSpellTheme.amber100,
          PopSpellTheme.orange50,
          PopSpellTheme.rose100,
        ];
        borderColor = PopSpellTheme.orange400;
        break;
      case DifficultyLevel.advanced:
        gradientColors = const [
          PopSpellTheme.violet100,
          PopSpellTheme.fuchsia50,
          PopSpellTheme.sky100,
        ];
        borderColor = PopSpellTheme.violet400;
        break;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: gradientColors,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A0F172A),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    wordItem.emoji,
                    style: const TextStyle(fontSize: 28, height: 1.0),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              PopSpellTheme.amber500,
                              PopSpellTheme.orange500,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.lightbulb_rounded,
                              size: 11,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'HINT',
                              style: PopSpellTheme.body(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ).copyWith(letterSpacing: 0.7),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        wordItem.hint,
                        style: PopSpellTheme.body(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: PopSpellTheme.slate900,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          PopSpellTheme.sky500,
                          PopSpellTheme.indigo600,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x220F172A),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: InkWell(
                      onTap: onHearWord,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.record_voice_over_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Hear',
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

/// In-game Volume / Muted Sound Alert Banner.
class GameplayVolumeBanner extends StatelessWidget {
  final bool muted;
  final bool showVolumeTip;
  final VoidCallback onTurnOnSound;
  final VoidCallback onTestSound;
  final VoidCallback onDismissTip;

  const GameplayVolumeBanner({
    super.key,
    required this.muted,
    required this.showVolumeTip,
    required this.onTurnOnSound,
    required this.onTestSound,
    required this.onDismissTip,
  });

  @override
  Widget build(BuildContext context) {
    if (!muted && !showVolumeTip) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 384),
          child: muted
              ? Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: PopSpellTheme.amber100,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: PopSpellTheme.amber300),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Sound is off — turn on to hear words & pops',
                          style: PopSpellTheme.body(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: PopSpellTheme.amber950,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: onTurnOnSound,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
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
              : Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: PopSpellTheme.sky50.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: PopSpellTheme.sky200),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Keep your phone volume ON to hear words!',
                          style: PopSpellTheme.body(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: PopSpellTheme.sky950,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: onTestSound,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: PopSpellTheme.sky600,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Test',
                            style: PopSpellTheme.body(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: onDismissTip,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'OK',
                            style: PopSpellTheme.body(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: PopSpellTheme.slate700,
                            ),
                          ),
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
