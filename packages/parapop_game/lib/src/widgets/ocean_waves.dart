import 'dart:math';
import 'package:flutter/material.dart';

class OceanSplashEvent {
  final String id;
  final double xFraction;
  final String emoji;
  final bool isMissedTarget;

  const OceanSplashEvent({
    required this.id,
    required this.xFraction,
    required this.emoji,
    required this.isMissedTarget,
  });
}

enum ParaPopSkyZone { sunny, sunset, starry }

class OceanWavesWidget extends StatefulWidget {
  final List<OceanSplashEvent> splashes;
  final ParaPopSkyZone skyZone;

  const OceanWavesWidget({
    super.key,
    required this.splashes,
    required this.skyZone,
  });

  @override
  State<OceanWavesWidget> createState() => _OceanWavesWidgetState();
}

class _OceanWavesWidgetState extends State<OceanWavesWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  ({Color back, Color front, Color deep, Color foam}) _palette(ParaPopSkyZone zone) {
    return switch (zone) {
      ParaPopSkyZone.sunny => (
          back: const Color(0xFF0EA5E9),
          front: const Color(0xFF0284C7),
          deep: const Color(0xFF0369A1),
          foam: const Color(0xFFBAE6FD),
        ),
      ParaPopSkyZone.sunset => (
          back: const Color(0xFF0284C7),
          front: const Color(0xFF0369A1),
          deep: const Color(0xFF1E3A8A),
          foam: const Color(0xFFFDE68A),
        ),
      ParaPopSkyZone.starry => (
          back: const Color(0xFF1D4ED8),
          front: const Color(0xFF1E3A8A),
          deep: const Color(0xFF0F172A),
          foam: const Color(0xFF7DD3FC),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = _palette(widget.skyZone);
    return IgnorePointer(
      child: SizedBox(
        height: 86,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedBuilder(
                  animation: _waveCtrl,
                  builder: (_, __) => CustomPaint(
                    size: Size(width, 86),
                    painter: _OceanWavesPainter(
                      phase: _waveCtrl.value * pi * 2,
                      backColor: colors.back,
                      frontColor: colors.front,
                      deepColor: colors.deep,
                      foamColor: colors.foam,
                    ),
                  ),
                ),
                for (final splash in widget.splashes)
                  Positioned(
                    left: (splash.xFraction * width - 34).clamp(6.0, max(6.0, width - 74)),
                    top: -22,
                    child: _SplashBurstWidget(
                      key: ValueKey(splash.id),
                      splash: splash,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OceanWavesPainter extends CustomPainter {
  final double phase;
  final Color backColor;
  final Color frontColor;
  final Color deepColor;
  final Color foamColor;

  const _OceanWavesPainter({
    required this.phase,
    required this.backColor,
    required this.frontColor,
    required this.deepColor,
    required this.foamColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Back gentle wave crest
    final backPath = Path()..moveTo(0, h);
    for (double x = 0; x <= w; x += 8) {
      final y = 18 + sin((x / w) * pi * 4 - phase) * 6.5;
      backPath.lineTo(x, y);
    }
    backPath
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(backPath, Paint()..color = backColor.withAlpha(215));

    // Front wave crest + deep gradient ocean body
    final frontPath = Path()..moveTo(0, h);
    final foamPath = Path();
    for (double x = 0; x <= w; x += 8) {
      final y = 30 + sin((x / w) * pi * 5 + phase * 1.35) * 7.0;
      frontPath.lineTo(x, y);
      if (x == 0) {
        foamPath.moveTo(x, y);
      } else {
        foamPath.lineTo(x, y);
      }
    }
    frontPath
      ..lineTo(w, h)
      ..close();

    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [frontColor, deepColor],
      ).createShader(Rect.fromLTWH(0, 22, w, h - 22));
    canvas.drawPath(frontPath, bodyPaint);

    // Bright sea-foam crest highlight
    canvas.drawPath(
      foamPath,
      Paint()
        ..color = foamColor.withAlpha(185)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    // Subtle underwater shimmer bars
    final shimmerPaint = Paint()..color = Colors.white.withAlpha(46);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.12, 50, 74, 5), const Radius.circular(4)),
      shimmerPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.62, 62, 92, 5), const Radius.circular(4)),
      shimmerPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.34, 72, 58, 4), const Radius.circular(4)),
      shimmerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _OceanWavesPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.frontColor != frontColor ||
      oldDelegate.deepColor != deepColor;
}

class _SplashBurstWidget extends StatefulWidget {
  final OceanSplashEvent splash;

  const _SplashBurstWidget({super.key, required this.splash});

  @override
  State<_SplashBurstWidget> createState() => _SplashBurstWidgetState();
}

class _SplashBurstWidgetState extends State<_SplashBurstWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 640),
    )..forward();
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
        final t = _ctrl.value;
        final op = (1.0 - t).clamp(0.0, 1.0);
        final rise = sin(t * pi) * 26.0;
        final spread = Curves.easeOut.transform(t) * 24.0;
        return SizedBox(
          width: 68,
          height: 56,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 24 - rise,
                left: 14 - spread,
                child: Opacity(
                  opacity: op,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Color(0xFFBAE6FD),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 18 - rise * 1.2,
                child: Opacity(
                  opacity: op,
                  child: Text(
                    widget.splash.isMissedTarget ? '💦' : '💧',
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              Positioned(
                top: 24 - rise,
                right: 14 - spread,
                child: Opacity(
                  opacity: op,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE0F2FE),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
