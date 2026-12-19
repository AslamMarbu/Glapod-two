import 'package:flutter/material.dart';
import '../theme/pop_spell_theme.dart';

/// Playful multicolored stroked "PopSpell" display title lockup matching
/// the exact SVG logo from TitleScreen.tsx.
class PopSpellLogo extends StatelessWidget {
  final double fontSize;

  const PopSpellLogo({
    super.key,
    this.fontSize = 44,
  });

  static const List<(String, Color, double)> _letters = [
    ('P', Color(0xFFFF5A5F), 0.0),
    ('o', Color(0xFFF59E0B), 2.5),
    ('p', Color(0xFF22C55E), -1.0),
    ('S', Color(0xFF1E293B), 1.5),
    ('p', Color(0xFF3B82F6), 0.0),
    ('e', Color(0xFFA855F7), 2.5),
    ('l', Color(0xFFF97316), 0.0),
    ('l', Color(0xFFFF5A5F), 0.0),
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'PopSpell',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: _letters.map((entry) {
          final (char, color, dy) = entry;
          return Transform.translate(
            offset: Offset(0, dy),
            child: Stack(
              children: [
                // Subtle drop shadow
                Transform.translate(
                  offset: const Offset(0, 3),
                  child: Text(
                    char,
                    style: PopSpellTheme.display(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                    ).copyWith(
                      foreground: Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = 6.5
                        ..strokeJoin = StrokeJoin.round
                        ..color = const Color(0x380F172A),
                    ),
                  ),
                ),
                // Crisp white outer stroke
                Text(
                  char,
                  style: PopSpellTheme.display(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                    height: 1.05,
                  ).copyWith(
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = 5.5
                      ..strokeJoin = StrokeJoin.round
                      ..color = Colors.white,
                  ),
                ),
                // Vibrant letter fill
                Text(
                  char,
                  style: PopSpellTheme.display(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                    color: color,
                    height: 1.05,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
