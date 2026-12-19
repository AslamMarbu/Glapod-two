import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/pop_spell_theme.dart';

/// Illustrated sunny sky & meadow backdrop.
/// Uses `assets/images/balloon_sky_backdrop.jpg` when available, with a seamless
/// native CustomPainter sunny-sky + fluffy-clouds + green-hills fallback so it
/// always renders cleanly even before assets are declared in a host app.
class SkyBackdrop extends StatelessWidget {
  final double imageOpacity;
  final List<Color> overlayColors;
  final List<double>? overlayStops;

  const SkyBackdrop({
    super.key,
    this.imageOpacity = 1.0,
    this.overlayColors = const [
      Color(0x73F0F9FF),
      Color(0x26F0F9FF),
      Color(0x330F172A),
    ],
    this.overlayStops = const [0.0, 0.5, 1.0],
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Native sky-and-meadow fallback behind / when asset is absent
        const CustomPaint(painter: _FallbackSkyPainter()),
        Opacity(
          opacity: imageOpacity,
          child: Image.asset(
            'assets/images/balloon_sky_backdrop.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: overlayColors,
              stops: overlayStops,
            ),
          ),
        ),
      ],
    );
  }
}

class _FallbackSkyPainter extends CustomPainter {
  const _FallbackSkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          PopSpellTheme.sky300,
          PopSpellTheme.sky100,
          PopSpellTheme.emerald100,
        ],
        stops: [0.0, 0.62, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, skyPaint);

    // Soft clouds
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.65);
    _drawCloud(canvas, Offset(size.width * 0.20, size.height * 0.16), 34, cloudPaint);
    _drawCloud(canvas, Offset(size.width * 0.78, size.height * 0.22), 40, cloudPaint);
    _drawCloud(canvas, Offset(size.width * 0.52, size.height * 0.10), 26, cloudPaint);

    // Gentle rolling meadow hills at the bottom
    final hillBack = Paint()..color = const Color(0xFF86EFAC).withValues(alpha: 0.55);
    final backPath = Path()
      ..moveTo(0, size.height * 0.84)
      ..quadraticBezierTo(
        size.width * 0.30,
        size.height * 0.76,
        size.width * 0.65,
        size.height * 0.83,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.87,
        size.width,
        size.height * 0.81,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(backPath, hillBack);

    final hillFront = Paint()..color = const Color(0xFF4ADE80).withValues(alpha: 0.45);
    final frontPath = Path()
      ..moveTo(0, size.height * 0.90)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.84,
        size.width,
        size.height * 0.91,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(frontPath, hillFront);
  }

  void _drawCloud(Canvas canvas, Offset center, double r, Paint paint) {
    canvas.drawCircle(center, r * 0.72, paint);
    canvas.drawCircle(center.translate(-r * 0.65, r * 0.16), r * 0.54, paint);
    canvas.drawCircle(center.translate(r * 0.68, r * 0.18), r * 0.52, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(0, r * 0.32),
          width: r * 2.1,
          height: r * 0.72,
        ),
        Radius.circular(r * 0.36),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Subtle ambient bobbing 'A' and 'B' balloons floating on the Title Screen.
class AmbientFloatingBalloons extends StatefulWidget {
  const AmbientFloatingBalloons({super.key});

  @override
  State<AmbientFloatingBalloons> createState() =>
      _AmbientFloatingBalloonsState();
}

class _AmbientFloatingBalloonsState extends State<AmbientFloatingBalloons>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: 0.85,
        child: Padding(
          padding: const EdgeInsets.only(top: 24, left: 24, right: 24),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final double phaseA = _controller.value * math.pi * 2.0;
              final double phaseB =
                  ((_controller.value + 0.26) % 1.0) * math.pi * 2.0;

              final double dyA = -5.0 + math.sin(phaseA) * 5.0;
              final double rotA = math.sin(phaseA) * 0.035;

              final double dyB = -5.0 + math.sin(phaseB) * 5.0;
              final double rotB = math.sin(phaseB) * 0.035;

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Transform.translate(
                    offset: Offset(0, dyA),
                    child: Transform.rotate(
                      angle: rotA,
                      child: const _DecorativeBalloon(
                        width: 46,
                        height: 62,
                        letter: 'A',
                        fillColor: Color(0xFFFF5A5F),
                        knotColor: Color(0xFFD9383E),
                        stringCurveRight: false,
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(0, dyB),
                    child: Transform.rotate(
                      angle: rotB,
                      child: const _DecorativeBalloon(
                        width: 42,
                        height: 58,
                        letter: 'B',
                        fillColor: Color(0xFFF59E0B),
                        knotColor: Color(0xFFD97706),
                        stringCurveRight: true,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DecorativeBalloon extends StatelessWidget {
  final double width;
  final double height;
  final String letter;
  final Color fillColor;
  final Color knotColor;
  final bool stringCurveRight;

  const _DecorativeBalloon({
    required this.width,
    required this.height,
    required this.letter,
    required this.fillColor,
    required this.knotColor,
    required this.stringCurveRight,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _DecorativeBalloonPainter(
          letter: letter,
          fillColor: fillColor,
          knotColor: knotColor,
          stringCurveRight: stringCurveRight,
        ),
      ),
    );
  }
}

class _DecorativeBalloonPainter extends CustomPainter {
  final String letter;
  final Color fillColor;
  final Color knotColor;
  final bool stringCurveRight;

  const _DecorativeBalloonPainter({
    required this.letter,
    required this.fillColor,
    required this.knotColor,
    required this.stringCurveRight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double sx = size.width / 46.0;
    final double sy = size.height / 62.0;
    canvas.save();
    canvas.scale(sx, sy);

    // String
    final stringPaint = Paint()
      ..color = const Color(0xFF475569)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final stringPath = Path()
      ..moveTo(23, 44)
      ..quadraticBezierTo(
        stringCurveRight ? 26 : 20,
        53,
        stringCurveRight ? 21 : 25,
        61,
      );
    canvas.drawPath(stringPath, stringPaint);

    // Knot
    final knotPath = Path()
      ..moveTo(20, 45)
      ..lineTo(26, 45)
      ..lineTo(23, 41)
      ..close();
    canvas.drawPath(knotPath, Paint()..color = knotColor);

    // Body
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(23, 22), width: 38, height: 44),
      Paint()..color = fillColor,
    );

    // Glossy highlight
    canvas.save();
    canvas.translate(16, 14);
    canvas.rotate(-22 * math.pi / 180);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 8, height: 14),
      Paint()..color = Colors.white.withValues(alpha: 0.42),
    );
    canvas.restore();

    // Letter
    final tp = TextPainter(
      text: TextSpan(
        text: letter,
        style: PopSpellTheme.display(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(23 - tp.width / 2, 22 - tp.height / 2 + 1));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DecorativeBalloonPainter oldDelegate) => false;
}
