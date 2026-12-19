import 'package:flutter/material.dart';
import '../models/parapop_models.dart';

/// Bottom Word Spelling & Voice Dock — 1:1 visual & timing match with ParaPop! Web:
/// - Individual letter tiles that pop up snappily (75ms) 100% IN PARALLEL as Arjun spells each letter.
/// - Smooth 3.0s countdown progress bar on Intermediate & Expert levels, then "Remember & Pop!" mode.
/// - Instant-replay "Spell" and "Say Word" buttons safe for rapid 3-4x consecutive presses.
class WordPromptDock extends StatelessWidget {
  final String word;
  final String category;
  final ParaPopLevel level;
  final double? wordTimeLeft;
  final int? activeLetterIdx;
  final bool isSpeaking;
  final VoidCallback onRepeatSpell;
  final VoidCallback onRepeatWordOnly;

  const WordPromptDock({
    super.key,
    required this.word,
    required this.category,
    required this.level,
    required this.wordTimeLeft,
    required this.activeLetterIdx,
    required this.isSpeaking,
    required this.onRepeatSpell,
    required this.onRepeatWordOnly,
  });

  @override
  Widget build(BuildContext context) {
    final isTimedFlash = level == ParaPopLevel.intermediate || level == ParaPopLevel.expert;
    final showWordText = level == ParaPopLevel.beginner ||
        (isTimedFlash && wordTimeLeft != null && wordTimeLeft! > 0);
    final letters = word.toUpperCase().split('');
    final progress = (isTimedFlash && wordTimeLeft != null)
        ? (wordTimeLeft! / 3.0).clamp(0.0, 1.0)
        : 1.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(246),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFBAE6FD), width: 3.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0369A1).withAlpha(84),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isTimedFlash && showWordText)
                  Container(
                    height: 6,
                    width: double.infinity,
                    color: level == ParaPopLevel.expert
                        ? const Color(0xFFFFE4E6)
                        : const Color(0xFFFEF3C7),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: level == ParaPopLevel.expert
                                ? const [Color(0xFFF43F5E), Color(0xFFEC4899)]
                                : const [Color(0xFFFBBF24), Color(0xFFF97316)],
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (showWordText) ...[
                        Builder(
                          builder: (context) {
                            final count = letters.length;
                            final tileW = count > 10
                                ? 26.0
                                : count > 8
                                    ? 31.0
                                    : count > 6
                                        ? 36.0
                                        : 44.0;
                            final tileH = count > 9 ? 38.0 : 46.0;
                            final fontSize = count > 10
                                ? 17.0
                                : count > 8
                                    ? 20.0
                                    : 24.0;
                            return Wrap(
                              alignment: WrapAlignment.center,
                              spacing: count > 8 ? 4 : 7,
                              runSpacing: 6,
                              children: List.generate(count, (idx) {
                                final isLit = activeLetterIdx == idx;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 75),
                                  curve: Curves.easeOutBack,
                                  width: tileW,
                                  height: tileH,
                                  transform: isLit
                                      ? (Matrix4.translationValues(0.0, -6.0, 0.0)
                                        ..multiply(Matrix4.diagonal3Values(1.18, 1.18, 1.0)))
                                      : Matrix4.identity(),
                                  transformAlignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isLit
                                        ? const Color(0xFFFBBF24)
                                        : const Color(0xFFF0F9FF),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isLit
                                          ? const Color(0xFFD97706)
                                          : const Color(0xFFBAE6FD),
                                      width: isLit ? 2.6 : 2.0,
                                    ),
                                    boxShadow: isLit
                                        ? [
                                            BoxShadow(
                                              color: const Color(0xFFF59E0B).withAlpha(140),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    letters[idx],
                                    style: TextStyle(
                                      fontSize: fontSize,
                                      fontWeight: FontWeight.w900,
                                      color: const Color(0xFF0F172A),
                                      height: 1.0,
                                    ),
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                        const SizedBox(height: 5),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              category,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            if (isTimedFlash && wordTimeLeft != null) ...[
                              const Text(
                                ' · ',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              Text(
                                'Hiding in ${wordTimeLeft!.toStringAsFixed(1)}s',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  color: level == ParaPopLevel.expert
                                      ? const Color(0xFFE11D48)
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ] else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFF43F5E), Color(0xFFF59E0B)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Icon(Icons.hearing_rounded, color: Colors.white, size: 22),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'Remember & Pop!',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    if (isSpeaking) ...[
                                      const SizedBox(width: 6),
                                      const _MiniSoundBars(),
                                    ],
                                  ],
                                ),
                                Text(
                                  '$category · Tap the matching parachute!',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: onRepeatSpell,
                              icon: const Icon(Icons.volume_up_rounded, size: 19),
                              label: const Text(
                                'Spell',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0284C7),
                                foregroundColor: Colors.white,
                                elevation: 3,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: onRepeatWordOnly,
                              icon: const Icon(Icons.auto_awesome_rounded, size: 17, color: Color(0xFFD97706)),
                              label: const Text(
                                'Say Word',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFEF3C7),
                                foregroundColor: const Color(0xFF78350F),
                                elevation: 0,
                                side: const BorderSide(color: Color(0xFFFCD34D), width: 2),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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

class _MiniSoundBars extends StatefulWidget {
  const _MiniSoundBars();

  @override
  State<_MiniSoundBars> createState() => _MiniSoundBarsState();
}

class _MiniSoundBarsState extends State<_MiniSoundBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final v = _ctrl.value;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _bar(7 + v * 9, const Color(0xFFF43F5E)),
            const SizedBox(width: 2),
            _bar(15 - v * 8, const Color(0xFFF59E0B)),
            const SizedBox(width: 2),
            _bar(8 + v * 7, const Color(0xFF0EA5E9)),
          ],
        );
      },
    );
  }

  Widget _bar(double h, Color color) => Container(
        width: 3.5,
        height: h,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      );
}
