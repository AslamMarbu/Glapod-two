import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../engine/balloon_simulation.dart';
import '../models/balloon_entity.dart';
import '../models/level_config.dart';
import '../models/word_item.dart';
import '../services/sound_engine.dart';
import '../theme/pop_spell_theme.dart';

/// 60fps Ticker-driven falling letter balloons playfield using CustomPainter.
/// Faithfully replicates every rendering, physics, particle, and hit-test detail
/// from BalloonCanvas.tsx (no red hint rings on balloons).
class BalloonCanvas extends StatefulWidget {
  final WordItem wordItem;
  final int wordInstanceKey;
  final int targetIndex;
  final LevelConfig config;
  final bool paused;
  final AutoPopEvent? autoPopEvent;
  final PopSpellSoundEngine soundEngine;
  final void Function(String letter, int index) onCorrectLetter;
  final void Function(String tappedLetter) onWrongTap;
  final void Function(String missedLetter) onTargetMissed;

  const BalloonCanvas({
    super.key,
    required this.wordItem,
    required this.wordInstanceKey,
    required this.targetIndex,
    required this.config,
    required this.paused,
    this.autoPopEvent,
    required this.soundEngine,
    required this.onCorrectLetter,
    required this.onWrongTap,
    required this.onTargetMissed,
  });

  @override
  State<BalloonCanvas> createState() => _BalloonCanvasState();
}

class _BalloonCanvasState extends State<BalloonCanvas>
    with SingleTickerProviderStateMixin {
  final BalloonSimulation _sim = BalloonSimulation();
  final ValueNotifier<int> _repaintNotifier = ValueNotifier<int>(0);
  late final Ticker _ticker;
  Duration? _lastTickElapsed;

  @override
  void initState() {
    super.initState();
    _sim.ensureWordSeeded(
      widget.wordInstanceKey,
      widget.wordItem.word,
      widget.config,
    );
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant BalloonCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.wordInstanceKey != widget.wordInstanceKey) {
      _sim.ensureWordSeeded(
        widget.wordInstanceKey,
        widget.wordItem.word,
        widget.config,
      );
    }

    if (oldWidget.targetIndex != widget.targetIndex ||
        oldWidget.wordInstanceKey != widget.wordInstanceKey) {
      _sim.ensureNeededLetterVisible(
        widget.wordItem.word,
        widget.targetIndex,
        widget.config,
      );
    }

    if (widget.autoPopEvent != null &&
        widget.autoPopEvent?.key != oldWidget.autoPopEvent?.key) {
      _sim.handleAutoPopEvent(widget.autoPopEvent);
    }
  }

  void _onTick(Duration elapsed) {
    final prev = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    final double rawDt =
        prev == null ? 0.016 : (elapsed - prev).inMicroseconds / 1000000.0;

    _sim.step(
      rawDt: rawDt,
      currentWord: widget.wordItem,
      targetIndex: widget.targetIndex,
      cfg: widget.config,
      paused: widget.paused,
      soundEngine: widget.soundEngine,
      onTargetMissed: widget.onTargetMissed,
    );
    _repaintNotifier.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaintNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        _sim.updateViewport(size);
        _sim.ensureWordSeeded(
          widget.wordInstanceKey,
          widget.wordItem.word,
          widget.config,
        );

        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            _sim.handleTap(
              localPosition: event.localPosition,
              currentWord: widget.wordItem,
              targetIndex: widget.targetIndex,
              cfg: widget.config,
              paused: widget.paused,
              soundEngine: widget.soundEngine,
              onCorrectLetter: widget.onCorrectLetter,
              onWrongTap: widget.onWrongTap,
            );
            _repaintNotifier.value++;
          },
          child: ClipRect(
            child: CustomPaint(
              size: size,
              painter: _BalloonPlayfieldPainter(
                sim: _sim,
                repaint: _repaintNotifier,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BalloonPlayfieldPainter extends CustomPainter {
  final BalloonSimulation sim;

  _BalloonPlayfieldPainter({
    required this.sim,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Subtle red dashed danger line near bottom
    final double dangerY = h - 18.0;
    final dashPaint = Paint()
      ..color = const Color(0x38EF4444)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    double xCursor = 18.0;
    while (xCursor < w - 18.0) {
      final double nextEnd = math.min(xCursor + 7.0, w - 18.0);
      canvas.drawLine(Offset(xCursor, dangerY), Offset(nextEnd, dangerY), dashPaint);
      xCursor += 14.0;
    }

    // 2. Draw falling balloons
    for (final b in sim.balloons) {
      canvas.save();
      canvas.translate(b.x, b.y);
      canvas.scale(b.spawnScale, b.spawnScale);

      // Hanging curly string
      final double stringSway = math.sin(sim.elapsed * 3.2 + b.phase) * 5.0;
      final stringPath = Path()
        ..moveTo(0, b.ry + 4)
        ..quadraticBezierTo(
          stringSway,
          b.ry + 18,
          -stringSway * 0.6,
          b.ry + 32,
        );
      canvas.drawPath(
        stringPath,
        Paint()
          ..color = const Color(0x8C475569)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );

      // Tied balloon knot
      final knotPath = Path()
        ..moveTo(-4.5, b.ry + 5)
        ..lineTo(4.5, b.ry + 5)
        ..lineTo(0, b.ry - 1)
        ..close();
      canvas.drawPath(knotPath, Paint()..color = b.palette.shadow);

      // Soft drop shadow beneath oval body
      final ovalRect = Rect.fromCenter(
        center: Offset.zero,
        width: b.rx * 2.0,
        height: b.ry * 2.0,
      );
      canvas.drawOval(
        ovalRect.shift(const Offset(0, 5)),
        Paint()
          ..color = const Color(0x290F172A)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );

      // Plump radial-gradient oval balloon body
      final gradientPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.34),
          radius: 1.05,
          colors: [
            b.palette.highlight,
            b.palette.fill,
            b.palette.shadow,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(ovalRect);
      canvas.drawOval(ovalRect, gradientPaint);

      // Brief white outline flash on wrong tap
      if (b.wrongFlash > 0) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: (b.rx + 2) * 2.0,
            height: (b.ry + 2) * 2.0,
          ),
          Paint()
            ..color = Colors.white.withValues(alpha: b.wrongFlash.clamp(0.0, 1.0))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0,
        );
      }

      // Glossy rotated crescent highlight
      canvas.save();
      canvas.rotate(-0.45);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-b.rx * 0.42, -b.ry * 0.36),
          width: b.rx * 0.32,
          height: b.ry * 0.56,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.42),
      );
      canvas.restore();

      // Bold uppercase stroked letter
      final double fontSize = (b.rx * 1.08).roundToDouble();
      final strokePainter = TextPainter(
        text: TextSpan(
          text: b.letter,
          style: PopSpellTheme.display(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
          ).copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4.5
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0x570F172A),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      strokePainter.paint(
        canvas,
        Offset(-strokePainter.width / 2, -strokePainter.height / 2 + 1.5),
      );

      final fillPainter = TextPainter(
        text: TextSpan(
          text: b.letter,
          style: PopSpellTheme.display(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      fillPainter.paint(
        canvas,
        Offset(-fillPainter.width / 2, -fillPainter.height / 2 + 1.5),
      );

      canvas.restore();
    }

    // 3. Draw pop burst confetti particles (shard, dot, star)
    for (final p in sim.particles) {
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.alpha.clamp(0.0, 1.0));

      switch (p.shape) {
        case ParticleShape.dot:
          canvas.drawCircle(Offset.zero, p.size * 0.65, paint);
          break;
        case ParticleShape.star:
          final starPath = Path();
          for (int i = 0; i < 5; i++) {
            final double angle = (i * math.pi * 2.0) / 5.0 - math.pi / 2.0;
            final double innerAngle = angle + math.pi / 5.0;
            final double ox = math.cos(angle) * p.size;
            final double oy = math.sin(angle) * p.size;
            final double ix = math.cos(innerAngle) * p.size * 0.45;
            final double iy = math.sin(innerAngle) * p.size * 0.45;
            if (i == 0) {
              starPath.moveTo(ox, oy);
            } else {
              starPath.lineTo(ox, oy);
            }
            starPath.lineTo(ix, iy);
          }
          starPath.close();
          canvas.drawPath(starPath, paint);
          break;
        case ParticleShape.shard:
          final shardPath = Path()
            ..moveTo(-p.size, -p.size * 0.6)
            ..lineTo(p.size, 0)
            ..lineTo(-p.size * 0.4, p.size)
            ..close();
          canvas.drawPath(shardPath, paint);
          break;
      }
      canvas.restore();
    }

    // 4. Draw rising floating score popups
    for (final ft in sim.floatingTexts) {
      final double alpha = ft.alpha.clamp(0.0, 1.0);
      final strokeTp = TextPainter(
        text: TextSpan(
          text: ft.text,
          style: PopSpellTheme.display(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ).copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.5
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0x800F172A).withValues(alpha: 0.5 * alpha),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      strokeTp.paint(canvas, Offset(ft.x - strokeTp.width / 2, ft.y - strokeTp.height / 2));

      final fillTp = TextPainter(
        text: TextSpan(
          text: ft.text,
          style: PopSpellTheme.display(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: ft.color.withValues(alpha: alpha),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      fillTp.paint(canvas, Offset(ft.x - fillTp.width / 2, ft.y - fillTp.height / 2));
    }

    // 5. Miss red flash overlay
    if (sim.missFlashAlpha > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()
          ..color = const Color(0xFFEF4444)
              .withValues(alpha: (sim.missFlashAlpha * 0.35).clamp(0.0, 1.0)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BalloonPlayfieldPainter oldDelegate) => false;
}
