import 'package:flutter/material.dart';
import '../models/curriculum_models.dart';
import '../services/audio_service.dart';
import '../services/points_engine.dart';
import '../theme/edmaster_theme.dart';

class NumbersMapScreen extends StatefulWidget {
  final List<NumberCurriculum> numbers;
  final EdMasterProgressStore store;
  final EdMasterAudioService audio;
  final void Function(int numberIndex) onSelectNumber;

  const NumbersMapScreen({
    super.key,
    required this.numbers,
    required this.store,
    required this.audio,
    required this.onSelectNumber,
  });

  @override
  State<NumbersMapScreen> createState() => _NumbersMapScreenState();
}

class _NumbersMapScreenState extends State<NumbersMapScreen> {
  static const _ranges = [
    ('1–20', 1, 20, Color(0xFFF43F5E), Color(0xFFBE123C)),
    ('21–40', 21, 40, Color(0xFFF59E0B), Color(0xFFB45309)),
    ('41–60', 41, 60, Color(0xFF10B981), Color(0xFF047857)),
    ('61–80', 61, 80, Color(0xFF0EA5E9), Color(0xFF0369A1)),
    ('81–100', 81, 100, Color(0xFF8B5CF6), Color(0xFF6D28D9)),
  ];

  late int _rangeIdx;
  String? _lockedNotice;

  @override
  void initState() {
    super.initState();
    _rangeIdx = ((widget.store.resumeNumber - 1) ~/ 20).clamp(0, _ranges.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final active = _ranges[_rangeIdx];
    final items = widget.numbers.sublist(active.$2 - 1, active.$3);
    final completedCount = store.numbers.values.where((n) => n.completed).length;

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
                    'Numbers 1 to 100',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    '${store.totalNumberPoints} / 5000 pts · $completedCount of 100 done · ${store.totalNumberStars} ★',
                    style: const TextStyle(
                      fontSize: 12.5,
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              onTap: () {
                widget.audio.playTap();
                widget.onSelectNumber((store.resumeNumber - 1).clamp(0, 99));
              },
              child: Text(
                'Continue #${store.resumeNumber}',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Rainbow 20-Number Range Tabs
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFBAE6FD), width: 2),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_ranges.length, (i) {
                final r = _ranges[i];
                final isSelected = i == _rangeIdx;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ToyButton(
                    color: isSelected ? r.$4 : const Color(0xFFF8FAFC),
                    lipColor: isSelected ? r.$5 : const Color(0xFFCBD5E1),
                    borderRadius: 13,
                    lipDepth: isSelected ? 3.5 : 2,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    onTap: () {
                      widget.audio.playTap();
                      setState(() => _rangeIdx = i);
                    },
                    child: Text(
                      r.$1,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: isSelected ? Colors.white : const Color(0xFF475569),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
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
            final cols = constraints.maxWidth >= 700
                ? 5
                : constraints.maxWidth >= 480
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
              itemCount: items.length,
              itemBuilder: (context, idx) {
                final item = items[idx];
                final np = store.numbers[item.num]!;
                final isNext = item.num == store.resumeNumber;

                return ToyButton(
                  color: !np.unlocked
                      ? const Color(0xBBFFFFFF)
                      : isNext
                          ? const Color(0xFFFFFBEB)
                          : Color.alphaBlend(item.color.withAlpha(22), Colors.white),
                  lipColor: !np.unlocked
                      ? const Color(0xFFCBD5E1)
                      : isNext
                          ? const Color(0xFFD97706)
                          : item.color,
                  borderColor: !np.unlocked
                      ? const Color(0xFFE2E8F0)
                      : isNext
                          ? const Color(0xFFF59E0B)
                          : item.color.withAlpha(140),
                  borderRadius: 24,
                  padding: const EdgeInsets.all(10),
                  onTap: () {
                    if (np.unlocked) {
                      widget.audio.playTap();
                      widget.onSelectNumber(item.num - 1);
                    } else {
                      widget.audio.playOffTrack();
                      setState(() {
                        _lockedNotice =
                            'Finish Number ${item.num - 1} to unlock Number ${item.num}!';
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
                            '#${item.num}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          if (!np.unlocked)
                            const Icon(Icons.lock_rounded, size: 15, color: Color(0xFF94A3B8))
                          else if (np.completed)
                            const Icon(Icons.check_circle_rounded, size: 17, color: Color(0xFF059669))
                          else if (isNext)
                            const Text(
                              'PLAY',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFD97706),
                              ),
                            ),
                        ],
                      ),
                      Column(
                        children: [
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              height: 1.0,
                              color: np.unlocked ? item.color : const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.word,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                      if (np.unlocked)
                        Column(
                          children: [
                            MiniStarsRow(stars: np.stars, size: 13),
                            const SizedBox(height: 2),
                            Text(
                              '${np.points}/50 pts',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: np.points < 0
                                    ? const Color(0xFFE11D48)
                                    : np.points >= 50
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
