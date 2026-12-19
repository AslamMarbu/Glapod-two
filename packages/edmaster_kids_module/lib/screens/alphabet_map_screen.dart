import 'package:flutter/material.dart';
import '../models/curriculum_models.dart';
import '../services/audio_service.dart';
import '../services/points_engine.dart';
import '../theme/edmaster_theme.dart';
import '../widgets/word_artwork.dart';

class AlphabetMapScreen extends StatefulWidget {
  final List<LetterCurriculum> alphabet;
  final EdMasterProgressStore store;
  final EdMasterAudioService audio;
  final void Function(int letterIndex) onSelectLetter;

  const AlphabetMapScreen({
    super.key,
    required this.alphabet,
    required this.store,
    required this.audio,
    required this.onSelectLetter,
  });

  @override
  State<AlphabetMapScreen> createState() => _AlphabetMapScreenState();
}

class _AlphabetMapScreenState extends State<AlphabetMapScreen> {
  String? _lockedNotice;

  static const _themes = [
    (Color(0xFFFFF1F2), Color(0xFFFDA4AF), Color(0xFFFB7185)),
    (Color(0xFFF0F9FF), Color(0xFF7DD3FC), Color(0xFF38BDF8)),
    (Color(0xFFECFDF5), Color(0xFF6EE7B7), Color(0xFF34D399)),
    (Color(0xFFFFFBEB), Color(0xFFFCD34D), Color(0xFFFBBF24)),
    (Color(0xFFF5F3FF), Color(0xFFC4B5FD), Color(0xFFA78BFA)),
    (Color(0xFFFFF7ED), Color(0xFFFDBA74), Color(0xFFFB923C)),
  ];

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final recIdx = widget.alphabet
        .indexWhere((l) => l.letter == store.resumeLetter)
        .clamp(0, widget.alphabet.length - 1);
    final masteredCount = store.letters.values
        .where((l) => l.upperCompleted && l.lowerCompleted)
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pick a Letter',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    '${store.totalLetterPoints} pts · $masteredCount of 26 completed · ${store.totalLetterStars} ★',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            ToyButton(
              color: const Color(0xFF10B981),
              lipColor: const Color(0xFF047857),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              onTap: () {
                widget.audio.playTap();
                widget.onSelectLetter(recIdx);
              },
              child: Text(
                'Continue ${store.resumeLetter}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        if (_lockedNotice != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF59E0B), width: 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _lockedNotice!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF78350F),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _lockedNotice = null),
                  child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 760
                ? 6
                : constraints.maxWidth >= 520
                    ? 4
                    : 3;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.88,
              ),
              itemCount: widget.alphabet.length,
              itemBuilder: (context, idx) {
                final item = widget.alphabet[idx];
                final lp = store.letters[item.letter]!;
                final mastered = lp.upperCompleted && lp.lowerCompleted;
                final isNext = item.letter == store.resumeLetter;
                final theme = _themes[idx % _themes.length];
                final displayStars = lp.upperCompleted && lp.lowerCompleted
                    ? ((lp.upperStars + lp.lowerStars) / 2).round()
                    : (lp.upperStars > lp.lowerStars ? lp.upperStars : lp.lowerStars);

                return ToyButton(
                  color: !lp.unlocked
                      ? const Color(0xBBFFFFFF)
                      : isNext
                          ? Colors.white
                          : theme.$1,
                  lipColor: !lp.unlocked
                      ? const Color(0xFFCBD5E1)
                      : isNext
                          ? const Color(0xFFD97706)
                          : theme.$3,
                  borderColor: !lp.unlocked
                      ? const Color(0xFFE2E8F0)
                      : isNext
                          ? const Color(0xFFF59E0B)
                          : theme.$2,
                  borderRadius: 24,
                  padding: const EdgeInsets.all(10),
                  onTap: () {
                    if (lp.unlocked) {
                      widget.audio.playTap();
                      widget.onSelectLetter(idx);
                    } else {
                      final prev = widget.alphabet[(idx - 1).clamp(0, 25)].letter;
                      widget.audio.playOffTrack();
                      setState(() {
                        _lockedNotice =
                            'Complete letter $prev (Capital, 5 Words, and Small ${prev.toLowerCase()}) to unlock ${item.letter}!';
                      });
                    }
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${idx + 1}'.padLeft(2, '0'),
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          if (!lp.unlocked)
                            const Icon(Icons.lock_rounded, size: 15, color: Color(0xFF94A3B8))
                          else if (mastered)
                            const Icon(Icons.check_circle_rounded, size: 17, color: Color(0xFF059669))
                          else if (isNext)
                            const Text(
                              'NEXT',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFD97706),
                              ),
                            )
                          else if (item.words.isNotEmpty)
                            WordArtworkWidget(
                              word: item.words.first.word,
                              emoji: item.words.first.emoji,
                              size: 18,
                            ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            item.letter,
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              height: 1.0,
                              color: lp.unlocked ? item.color : const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            item.lower,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                              color: lp.unlocked
                                  ? const Color(0xFF334155)
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                      if (lp.unlocked)
                        Column(
                          children: [
                            MiniStarsRow(stars: displayStars, size: 13),
                            const SizedBox(height: 2),
                            Text(
                              '${lp.totalPoints}/100 pts',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: lp.totalPoints < 0
                                    ? const Color(0xFFE11D48)
                                    : lp.totalPoints >= 100
                                        ? const Color(0xFF047857)
                                        : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        )
                      else
                        const Text(
                          'Locked',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
