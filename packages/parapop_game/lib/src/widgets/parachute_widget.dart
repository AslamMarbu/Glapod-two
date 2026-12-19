import 'dart:math';
import 'package:flutter/material.dart';
import '../models/parapop_models.dart';
import 'object_artwork.dart';

class ParachuteWidget extends StatelessWidget {
  final WordItem item;
  final ParachutePalette palette;
  final double swayAngle;
  final bool isHinted;
  final bool isShaking;
  final bool isPopped;
  final VoidCallback onTap;

  const ParachuteWidget({
    super.key,
    required this.item,
    required this.palette,
    required this.swayAngle,
    required this.isHinted,
    required this.isShaking,
    this.isPopped = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isPopped || isShaking ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: isShaking ? 0.0 : 1.0,
        child: Transform.rotate(
          angle: swayAngle + (isShaking ? 0.22 : 0),
          alignment: const Alignment(0, -0.7),
          child: SizedBox(
            width: 124,
            height: 174,
            child: Stack(
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none,
              children: [
                if (isHinted && !isPopped)
                  Positioned(
                    top: 56,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFDE047).withAlpha(125),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withAlpha(185),
                            blurRadius: 24,
                            spreadRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                AnimatedScale(
                  duration: const Duration(milliseconds: 200),
                  scale: isPopped ? 1.32 : 1.0,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: isPopped ? 0.0 : 1.0,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CustomPaint(
                          size: const Size(124, 78),
                          painter: _CanopyPainter(palette: palette),
                        ),
                        Transform.translate(
                          offset: const Offset(0, -10),
                          child: Container(
                            width: 104,
                            height: 104,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color.lerp(Colors.white, palette.stripeB, 0.13) ?? Colors.white,
                              border: Border.all(
                                color: isHinted
                                    ? const Color(0xFFF59E0B)
                                    : palette.ringBorder,
                                width: isHinted ? 5.4 : 4.8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0F172A).withAlpha(74),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                // Specular glass bubble highlights (top-left oval + bottom-right dot)
                                Positioned(
                                  top: 8,
                                  left: 14,
                                  child: Transform.rotate(
                                    angle: -0.49,
                                    child: Container(
                                      width: 26,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withAlpha(205),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 10,
                                  right: 14,
                                  child: Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withAlpha(155),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                ObjectArtwork(item: item, size: 78),
                                if (isHinted)
                                  const Positioned(
                                    top: -10,
                                    right: -10,
                                    child: Text('⭐', style: TextStyle(fontSize: 28)),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Popped celebration burst ring + POP! badge
                if (isPopped)
                  Positioned(
                    top: 46,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'POP!',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFDE047),
                            shadows: [
                              Shadow(color: Color(0xFF0F172A), offset: Offset(0, 2), blurRadius: 5),
                            ],
                          ),
                        ),
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFFDE047), width: 6),
                          ),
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

/// Exact vector port of ParaPop! Web's scalloped striped canopy (viewBox 112x72).
class _CanopyPainter extends CustomPainter {
  final ParachutePalette palette;

  const _CanopyPainter({required this.palette});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 112.0;
    final sy = size.height / 72.0;
    Offset pt(double x, double y) => Offset(x * sx, y * sy);

    // 1. 4 crisp warm-white suspension cords connecting canopy to bubble
    final ropeShadow = Paint()
      ..color = const Color(0xFF0F172A).withAlpha(55)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    final ropePaint = Paint()
      ..color = const Color(0xFFFFFBEB)
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round;

    final cords = [
      (pt(12, 42), pt(43, 71)),
      (pt(34, 44), pt(49, 71)),
      (pt(78, 44), pt(63, 71)),
      (pt(100, 42), pt(69, 71)),
    ];
    for (final c in cords) {
      canvas.drawLine(c.$1, c.$2, ropeShadow);
      canvas.drawLine(c.$1, c.$2, ropePaint);
    }

    // 2. Outer scalloped dome (stripeA)
    final outer = Path()
      ..moveTo(8 * sx, 43 * sy)
      ..cubicTo(8 * sx, 14 * sy, 104 * sx, 14 * sy, 104 * sx, 43 * sy)
      ..quadraticBezierTo(92 * sx, 37 * sy, 80 * sx, 43 * sy)
      ..quadraticBezierTo(68 * sx, 37 * sy, 56 * sx, 43 * sy)
      ..quadraticBezierTo(44 * sx, 37 * sy, 32 * sx, 43 * sy)
      ..quadraticBezierTo(20 * sx, 37 * sy, 8 * sx, 43 * sy)
      ..close();

    canvas.drawShadow(outer, const Color(0xFF0F172A).withAlpha(90), 5.0, false);
    canvas.drawPath(outer, Paint()..color = palette.stripeA);
    canvas.drawPath(
      outer,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round,
    );

    // 3. Middle scalloped stripe (stripeB)
    final mid = Path()
      ..moveTo(32 * sx, 42 * sy)
      ..cubicTo(34 * sx, 19 * sy, 78 * sx, 19 * sy, 80 * sx, 42 * sy)
      ..quadraticBezierTo(68 * sx, 36 * sy, 56 * sx, 42 * sy)
      ..quadraticBezierTo(44 * sx, 36 * sy, 32 * sx, 42 * sy)
      ..close();

    canvas.drawPath(mid, Paint()..color = palette.stripeB);
    canvas.drawPath(
      mid,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );

    // 4. Center scalloped stripe (stripeC)
    final center = Path()
      ..moveTo(46 * sx, 41 * sy)
      ..cubicTo(47 * sx, 21 * sy, 65 * sx, 21 * sy, 66 * sx, 41 * sy)
      ..quadraticBezierTo(56 * sx, 37 * sy, 46 * sx, 41 * sy)
      ..close();

    canvas.drawPath(center, Paint()..color = palette.stripeC);
    canvas.drawPath(
      center,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );

    // 5. Glossy sunlight reflection curve
    final gloss = Path()
      ..moveTo(25 * sx, 27 * sy)
      ..cubicTo(34 * sx, 18 * sy, 48 * sx, 16 * sy, 62 * sx, 17 * sy);
    canvas.drawPath(
      gloss,
      Paint()
        ..color = Colors.white.withAlpha(145)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    // 6. Top button cap
    final capCenter = pt(56, 14);
    final capRadius = 4.0 * sx;
    canvas.drawCircle(capCenter, capRadius, Paint()..color = palette.stripeB);
    canvas.drawCircle(
      capCenter,
      capRadius,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _CanopyPainter oldDelegate) =>
      oldDelegate.palette != palette;
}
