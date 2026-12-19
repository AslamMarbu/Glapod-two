import 'package:flutter/material.dart';
import '../models/curriculum_models.dart';
import '../services/audio_service.dart';
import '../theme/edmaster_theme.dart';

class RomanNumeralsChartScreen extends StatefulWidget {
  final List<NumberCurriculum> numbers;
  final EdMasterAudioService audio;

  const RomanNumeralsChartScreen({
    super.key,
    required this.numbers,
    required this.audio,
  });

  @override
  State<RomanNumeralsChartScreen> createState() =>
      _RomanNumeralsChartScreenState();
}

class _RomanNumeralsChartScreenState extends State<RomanNumeralsChartScreen> {
  int _rangeIdx = 0;
  int _selectedNum = 1;

  static const _ranges = [
    ('1–20', 1, 20, Color(0xFFF43F5E), Color(0xFFBE123C)),
    ('21–40', 21, 40, Color(0xFFF59E0B), Color(0xFFB45309)),
    ('41–60', 41, 60, Color(0xFF10B981), Color(0xFF047857)),
    ('61–80', 61, 80, Color(0xFF0EA5E9), Color(0xFF0369A1)),
    ('81–100', 81, 100, Color(0xFF8B5CF6), Color(0xFF6D28D9)),
  ];

  static const _keySymbols = [
    ('I', 1, 'One', Color(0xFFF43F5E), Color(0xFFBE123C)),
    ('V', 5, 'Five', Color(0xFFF59E0B), Color(0xFFB45309)),
    ('X', 10, 'Ten', Color(0xFF10B981), Color(0xFF047857)),
    ('L', 50, 'Fifty', Color(0xFF0EA5E9), Color(0xFF0369A1)),
    ('C', 100, 'One Hundred', Color(0xFF8B5CF6), Color(0xFF6D28D9)),
  ];

  void _hear(int num, String word) {
    widget.audio.playTap();
    setState(() => _selectedNum = num);
    widget.audio.speakNumber(num, word);
  }

  @override
  Widget build(BuildContext context) {
    final activeRange = _ranges[_rangeIdx];
    final items = widget.numbers.sublist(activeRange.$2 - 1, activeRange.$3);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        ToyCard(
          borderColor: const Color(0xFFF59E0B),
          backgroundColor: const Color(0xFFFFFBEB),
          borderRadius: 24,
          padding: const EdgeInsets.all(16),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded,
                      color: Color(0xFFF59E0B), size: 24),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Roman Numerals Chart (I – C)',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Text(
                'Tap any colorful 3D card to read and hear numbers 1 to 100!',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // 5 Chunky 3D Key Roman Symbols
        Row(
          children: _keySymbols.map((sym) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: ToyButton(
                  color: sym.$4,
                  lipColor: sym.$5,
                  borderRadius: 16,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  onTap: () => _hear(sym.$2, sym.$3),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        sym.$1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '= ${sym.$2}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        // Rainbow 3D 20-Number Range Tabs
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(_ranges.length, (idx) {
              final r = _ranges[idx];
              final active = idx == _rangeIdx;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ToyButton(
                  color: active ? r.$4 : Colors.white,
                  lipColor: active ? r.$5 : const Color(0xFFCBD5E1),
                  borderColor: active ? null : const Color(0xFFCBD5E1),
                  borderRadius: 14,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  onTap: () {
                    widget.audio.playTap();
                    setState(() => _rangeIdx = idx);
                  },
                  child: Text(
                    r.$1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: active ? Colors.white : const Color(0xFF334155),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 720
                ? 4
                : constraints.maxWidth >= 500
                    ? 3
                    : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.18,
              ),
              itemCount: items.length,
              itemBuilder: (context, idx) {
                final item = items[idx];
                final isSelected = item.num == _selectedNum;
                final fontSize = item.roman.length <= 3
                    ? 34.0
                    : item.roman.length <= 5
                        ? 27.0
                        : 21.0;

                return GestureDetector(
                  onTap: () => _hear(item.num, item.displayWord),
                  child: AnimatedScale(
                    scale: isSelected ? 1.03 : 1.0,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutBack,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            isSelected
                                ? const Color(0xFFFEF3C7)
                                : item.color.withAlpha(32),
                            Colors.white,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFFF59E0B)
                              : item.color,
                          width: isSelected ? 3.2 : 2.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected
                                ? const Color(0xFFD97706)
                                : item.color.withAlpha(110),
                            offset: const Offset(0, 4),
                            blurRadius: 0,
                          ),
                          BoxShadow(
                            color: item.color.withAlpha(isSelected ? 55 : 22),
                            offset: const Offset(0, 8),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: item.color,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  '${item.num}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFF59E0B)
                                      : item.color.withAlpha(30),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.volume_up_rounded,
                                  size: 16,
                                  color: isSelected
                                      ? Colors.white
                                      : item.color,
                                ),
                              ),
                            ],
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.roman,
                              style: TextStyle(
                                fontSize: fontSize,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Text(
                            item.word,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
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
