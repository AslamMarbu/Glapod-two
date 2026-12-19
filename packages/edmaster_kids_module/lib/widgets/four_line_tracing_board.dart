import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/curriculum_models.dart';
import '../theme/edmaster_theme.dart';

class TracingResult {
  final int accuracy;
  final int stars;
  final bool crossedLine;
  final List<List<Offset>> drawnStrokes;
  final Color crayon;

  const TracingResult({
    required this.accuracy,
    required this.stars,
    required this.crossedLine,
    this.drawnStrokes = const [],
    this.crayon = const Color(0xFF0284C7),
  });
}

class _DrawnStroke {
  final List<Offset> points;
  final Color color;
  const _DrawnStroke(this.points, this.color);
}

class FourLineTracingBoard extends StatefulWidget {
  final String label;
  final List<StrokeSpec> strokes;
  final Color accentColor;
  final bool isLowercase;
  final bool isMathGrid;
  final VoidCallback? onHearTap;
  final VoidCallback? onDemoTap;
  final VoidCallback? onStrokeComplete;
  final VoidCallback? onOffTrack;
  final void Function(TracingResult result) onCompleted;

  const FourLineTracingBoard({
    super.key,
    required this.label,
    required this.strokes,
    required this.accentColor,
    this.isLowercase = false,
    this.isMathGrid = false,
    this.onHearTap,
    this.onDemoTap,
    this.onStrokeComplete,
    this.onOffTrack,
    required this.onCompleted,
  });

  @override
  State<FourLineTracingBoard> createState() => _FourLineTracingBoardState();
}

class _FourLineTracingBoardState extends State<FourLineTracingBoard>
    with TickerProviderStateMixin {
  static const List<Color> _crayons = [
    Color(0xFFF43F5E),
    Color(0xFF2563EB),
    Color(0xFF10B981),
    Color(0xFFF97316),
    Color(0xFF8B5CF6),
  ];

  late final AnimationController _arrowCtrl;
  late final AnimationController _demoCtrl;
  late Color _crayon;
  int _activeStroke = 0;
  final List<_DrawnStroke> _completed = [];
  List<Offset> _live = [];
  bool _isDrawing = false;
  bool _isDemoPlaying = false;
  int _activePointer = -1;
  String? _retryMessage;
  Offset? _sparklePos;
  Timer? _sparkleTimer;

  @override
  void initState() {
    super.initState();
    _crayon = widget.accentColor;
    _arrowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1750),
    )..repeat();
    _demoCtrl = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: math.max(1100, widget.strokes.length * 850),
      ),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _isDemoPlaying = false);
        }
      });
  }

  @override
  void didUpdateWidget(covariant FourLineTracingBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.label != widget.label ||
        oldWidget.isLowercase != widget.isLowercase) {
      _demoCtrl.stop();
      _demoCtrl.duration = Duration(
        milliseconds: math.max(1100, widget.strokes.length * 850),
      );
      _resetBoard();
      _crayon = widget.accentColor;
    }
  }

  void _resetBoard() {
    _sparkleTimer?.cancel();
    setState(() {
      _activeStroke = 0;
      _completed.clear();
      _live = [];
      _isDrawing = false;
      _isDemoPlaying = false;
      _activePointer = -1;
      _retryMessage = null;
      _sparklePos = null;
    });
  }

  void _playDemo() {
    if (widget.isLowercase || widget.strokes.isEmpty) return;
    widget.onDemoTap?.call();
    setState(() {
      _isDemoPlaying = true;
      _retryMessage = null;
    });
    _demoCtrl.forward(from: 0.0);
  }

  @override
  void dispose() {
    _sparkleTimer?.cancel();
    _arrowCtrl.dispose();
    _demoCtrl.dispose();
    super.dispose();
  }

  Offset _toBoardCoords(Offset local, Size size) => Offset(
        ((local.dx / size.width) * 100.0).clamp(0.0, 100.0),
        ((local.dy / size.height) * 116.0).clamp(0.0, 116.0),
      );

  double _pathLength(List<Offset> pts) {
    double total = 0;
    for (int i = 1; i < pts.length; i++) {
      total += (pts[i] - pts[i - 1]).distance;
    }
    return total;
  }

  List<Offset> _resample(List<Offset> pts, {double step = 2.0}) {
    if (pts.length <= 1) return List<Offset>.from(pts);
    final out = <Offset>[pts.first];
    for (int i = 1; i < pts.length; i++) {
      final a = pts[i - 1];
      final b = pts[i];
      final dist = (b - a).distance;
      final steps = math.max(1, (dist / step).ceil());
      for (int k = 1; k <= steps; k++) {
        out.add(Offset.lerp(a, b, k / steps)!);
      }
    }
    return out;
  }

  double _pointToSegmentDist(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq == 0) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq)
        .clamp(0.0, 1.0);
    final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
    return (p - proj).distance;
  }

  double _pointToPolylineDist(Offset p, List<Offset> poly) {
    if (poly.isEmpty) return 999.0;
    if (poly.length == 1) return (p - poly.first).distance;
    double best = double.infinity;
    for (int i = 1; i < poly.length; i++) {
      final d = _pointToSegmentDist(p, poly[i - 1], poly[i]);
      if (d < best) best = d;
    }
    return best;
  }

  (double minY, double maxY) _strokeYBounds(List<Offset> target) {
    double minY = double.infinity;
    double maxY = double.negativeInfinity;
    for (final p in target) {
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    return (minY, maxY);
  }

  void _reject(String message) {
    widget.onOffTrack?.call();
    setState(() {
      _live = [];
      _isDrawing = false;
      _retryMessage = message;
    });
  }

  void _triggerSparkle(Offset pos) {
    _sparkleTimer?.cancel();
    setState(() => _sparklePos = pos);
    _sparkleTimer = Timer(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _sparklePos = null);
    });
  }

  void _finishStroke() {
    if (widget.strokes.isEmpty) {
      setState(() {
        _live = [];
        _isDrawing = false;
      });
      return;
    }

    final idx = math.min(_activeStroke, widget.strokes.length - 1);
    final targetPts = widget.strokes[idx].points
        .map((p) => Offset(p.x, p.y))
        .toList();
    final targetLen = _pathLength(targetPts);
    final isDotStroke = targetLen < 5.0;

    if (_live.isEmpty) {
      setState(() => _isDrawing = false);
      return;
    }
    if (!isDotStroke && (_live.length < 3 || _pathLength(_live) < 4.5)) {
      _reject('Trace along the full dotted path!');
      return;
    }

    // 1. Strict exact-position dot validation (for small i and j dots)
    if (isDotStroke) {
      final targetCenter = targetPts.fold<Offset>(
            Offset.zero,
            (sum, p) => sum + p,
          ) /
          targetPts.length.toDouble();
      final drawnCenter = _live.fold<Offset>(
            Offset.zero,
            (sum, p) => sum + p,
          ) /
          _live.length.toDouble();
      final dotDist = (drawnCenter - targetCenter).distance;
      final drawnLen = _pathLength(_live);

      if (dotDist > 5.0 || drawnLen > 14.0) {
        _reject('Put the dot right on the glowing spot!');
        return;
      }
    } else {
      // 2. Strict 4-line boundary, shape accuracy, coverage, and anti-scribble check
      final denseTarget = _resample(targetPts, step: 2.0);
      final denseDrawn = _resample(_live, step: 2.0);
      final drawnLen = _pathLength(_live);
      final (minY, maxY) = _strokeYBounds(targetPts);

      double maxLineCross = 0;
      double sumDist = 0;
      double maxDist = 0;
      for (final p in denseDrawn) {
        final d = _pointToPolylineDist(p, targetPts);
        sumDist += d;
        if (d > maxDist) maxDist = d;
        if (p.dy < minY - 3.4) {
          maxLineCross = math.max(maxLineCross, (minY - 3.4) - p.dy);
        }
        if (p.dy > maxY + 3.4) {
          maxLineCross = math.max(maxLineCross, p.dy - (maxY + 3.4));
        }
      }
      final avgDist = sumDist / denseDrawn.length;

      int covered = 0;
      for (final tp in denseTarget) {
        if (_pointToPolylineDist(tp, _live) <= 8.0) {
          covered++;
        }
      }
      final coverage = covered / denseTarget.length;

      if (maxLineCross > 0) {
        _reject('Stay inside the 4 lines! Try again.');
        return;
      }
      if (drawnLen > targetLen * 2.3) {
        _reject('Draw one neat stroke along the path!');
        return;
      }
      if (coverage < 0.74) {
        _reject('Finish tracing the whole dotted line!');
        return;
      }
      if (avgDist > 5.4 || maxDist > 12.0) {
        _reject('Follow the dotted shape carefully!');
        return;
      }
    }

    final committed = List<Offset>.from(_live);
    final sparkleAt = targetPts.last;
    setState(() {
      _completed.add(_DrawnStroke(committed, _crayon));
      _live = [];
      _isDrawing = false;
      _retryMessage = null;
    });
    _triggerSparkle(sparkleAt);
    widget.onStrokeComplete?.call();

    if (_activeStroke + 1 >= widget.strokes.length) {
      _evaluateAndComplete();
    } else {
      setState(() => _activeStroke++);
    }
  }

  void _evaluateAndComplete() {
    double totalAvgDist = 0;
    double totalCoverage = 0;
    int scoredStrokes = 0;

    for (int i = 0; i < widget.strokes.length && i < _completed.length; i++) {
      final targetPts = widget.strokes[i].points
          .map((p) => Offset(p.x, p.y))
          .toList();
      final drawn = _completed[i].points;
      final targetLen = _pathLength(targetPts);
      if (targetLen < 5.0) {
        final targetCenter = targetPts.fold<Offset>(
              Offset.zero,
              (sum, p) => sum + p,
            ) /
            targetPts.length.toDouble();
        final drawnCenter = drawn.fold<Offset>(
              Offset.zero,
              (sum, p) => sum + p,
            ) /
            drawn.length.toDouble();
        totalAvgDist += (drawnCenter - targetCenter).distance * 0.6;
        totalCoverage += 1.0;
        scoredStrokes++;
        continue;
      }

      final denseTarget = _resample(targetPts, step: 2.0);
      final denseDrawn = _resample(drawn, step: 2.0);
      double sumDist = 0;
      for (final p in denseDrawn) {
        sumDist += _pointToPolylineDist(p, targetPts);
      }
      totalAvgDist += sumDist / denseDrawn.length;

      int covered = 0;
      for (final tp in denseTarget) {
        if (_pointToPolylineDist(tp, drawn) <= 8.0) covered++;
      }
      totalCoverage += covered / denseTarget.length;
      scoredStrokes++;
    }

    if (scoredStrokes == 0) return;
    final avgDist = totalAvgDist / scoredStrokes;
    final coverage = totalCoverage / scoredStrokes;

    final distScore = (100 - math.max(0.0, avgDist - 1.5) * 9.5).clamp(0, 100);
    final accuracy = (distScore * 0.65 + coverage * 100 * 0.35).round().clamp(55, 100);

    final int stars = accuracy >= 88
        ? 5
        : accuracy >= 76
            ? 4
            : 3;

    widget.onCompleted(
      TracingResult(
        accuracy: accuracy,
        stars: stars,
        crossedLine: false,
        drawnStrokes: _completed.map((s) => List<Offset>.from(s.points)).toList(),
        crayon: _crayon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeIdx = math.min(_activeStroke, math.max(0, widget.strokes.length - 1));
    final canUndo = _completed.isNotEmpty;

    return Column(
      children: [
        // Main Framed 4-Line / Math-Grid Tracing Notebook with overlaid feedback badge
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 100 / 116,
              child: LayoutBuilder(
                builder: (context, box) {
                  final boardSize = Size(box.maxWidth, box.maxHeight);
                  return Container(
                    decoration: BoxDecoration(
                      color: widget.isMathGrid
                          ? const Color(0xFFF8FAFF)
                          : const Color(0xFFFFFDF7),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: widget.isMathGrid
                            ? const Color(0xFFC7D2FE)
                            : const Color(0xFFBAE6FD),
                        width: 4,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x220EA5E9),
                          offset: Offset(0, 7),
                          blurRadius: 0,
                        ),
                        BoxShadow(
                          color: Color(0x160F172A),
                          offset: Offset(0, 12),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Raw zero-slop Listener (NO GestureDetector onTapDown conflict!)
                          Listener(
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: (e) {
                              if (_activePointer != -1) return;
                              _activePointer = e.pointer;
                              if (_isDemoPlaying) {
                                _demoCtrl.stop();
                                _isDemoPlaying = false;
                              }
                              final pt = _toBoardCoords(e.localPosition, boardSize);
                              setState(() {
                                _isDrawing = true;
                                _retryMessage = null;
                                _live = [pt];
                              });
                            },
                            onPointerMove: (e) {
                              if (e.pointer != _activePointer || !_isDrawing) return;
                              final pt = _toBoardCoords(e.localPosition, boardSize);
                              if (_live.isEmpty || (pt - _live.last).distance >= 0.7) {
                                setState(() {
                                  _live = [..._live, pt];
                                });
                              }
                            },
                            onPointerUp: (e) {
                              if (e.pointer != _activePointer) return;
                              _activePointer = -1;
                              _finishStroke();
                            },
                            onPointerCancel: (e) {
                              if (e.pointer != _activePointer) return;
                              _activePointer = -1;
                              setState(() {
                                _live = [];
                                _isDrawing = false;
                              });
                            },
                            child: AnimatedBuilder(
                              animation: Listenable.merge([_arrowCtrl, _demoCtrl]),
                              builder: (_, __) => CustomPaint(
                                size: boardSize,
                                painter: _FourLineBoardPainter(
                                  strokes: widget.strokes,
                                  activeStroke: activeIdx,
                                  completed: _completed,
                                  live: _live,
                                  crayon: _crayon,
                                  isLowercase: widget.isLowercase,
                                  isMathGrid: widget.isMathGrid,
                                  isDrawing: _isDrawing,
                                  isDemoPlaying: _isDemoPlaying,
                                  demoT: _demoCtrl.value,
                                  arrowT: _arrowCtrl.value,
                                  sparklePos: _sparklePos,
                                ),
                              ),
                            ),
                          ),

                          // Overlaid Retry Nudge Pill at bottom of board (matches TracingCanvas.tsx)
                          if (_retryMessage != null)
                            Positioned(
                              left: 12,
                              right: 12,
                              bottom: 10,
                              child: IgnorePointer(
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: _retryMessage!.contains('4 lines')
                                          ? const Color(0xFFF43F5E)
                                          : const Color(0xFFFBBF24),
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x2A0F172A),
                                          blurRadius: 8,
                                          offset: Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      _retryMessage!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: _retryMessage!.contains('4 lines')
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Rainbow 3D Crayon Picker
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _crayons.map((c) {
            final selected = c == _crayon;
            return GestureDetector(
              onTap: () => setState(() => _crayon = c),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                margin: const EdgeInsets.symmetric(horizontal: 6),
                width: selected ? 38 : 32,
                height: selected ? 38 : 32,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: selected ? 3.5 : 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: c.withAlpha(selected ? 140 : 75),
                      blurRadius: selected ? 9 : 4,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: selected
                    ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
                    : null,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),

        // Full-Width 4-Button (Capital/Numbers: Hear | Arrow | Undo | Clear) or 3-Button (Small: Hear | Undo | Clear)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Row(
            children: [
              Expanded(
                child: ToyButton(
                  color: const Color(0xFFFBBF24),
                  lipColor: const Color(0xFFD97706),
                  borderRadius: 15,
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  onTap: widget.onHearTap ?? () {},
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.volume_up_rounded, size: 17, color: Color(0xFF0F172A)),
                      SizedBox(width: 4),
                      Text(
                        'Hear',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!widget.isLowercase) ...[
                const SizedBox(width: 7),
                Expanded(
                  child: ToyButton(
                    color: const Color(0xFF0EA5E9),
                    lipColor: const Color(0xFF0369A1),
                    borderRadius: 15,
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    onTap: _playDemo,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.visibility_rounded, size: 17, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Arrow',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 7),
              Expanded(
                child: ToyButton(
                  color: const Color(0xFF8B5CF6),
                  lipColor: const Color(0xFF6D28D9),
                  borderRadius: 15,
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  onTap: canUndo
                      ? () {
                          setState(() {
                            _completed.removeLast();
                            if (_activeStroke > 0) _activeStroke--;
                            _retryMessage = null;
                          });
                        }
                      : null,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.undo_rounded,
                        size: 17,
                        color: canUndo ? Colors.white : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Undo',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: canUndo ? Colors.white : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: ToyButton(
                  color: const Color(0xFFF43F5E),
                  lipColor: const Color(0xFFBE123C),
                  borderRadius: 15,
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  onTap: canUndo ? _resetBoard : null,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.refresh_rounded,
                        size: 17,
                        color: canUndo ? Colors.white : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Clear',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: canUndo ? Colors.white : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Miniature framed 4-line or math-grid thumbnail showing the child's actual handwritten strokes!
class HandwritingPreviewBox extends StatelessWidget {
  final List<List<Offset>> strokes;
  final Color crayon;
  final bool isMathGrid;
  final double size;

  const HandwritingPreviewBox({
    super.key,
    required this.strokes,
    required this.crayon,
    this.isMathGrid = false,
    this.size = 84,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size * 1.12,
      decoration: BoxDecoration(
        color: isMathGrid ? const Color(0xFFF8FAFF) : const Color(0xFFFFFDF7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFCD34D), width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x220F172A),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: CustomPaint(
          painter: _MiniPreviewPainter(
            strokes: strokes,
            crayon: crayon,
            isMathGrid: isMathGrid,
          ),
        ),
      ),
    );
  }
}

Path _buildSmoothPath(List<Offset> pts) {
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  if (pts.length == 2) {
    path.lineTo(pts[1].dx, pts[1].dy);
    return path;
  }
  for (int i = 1; i < pts.length - 1; i++) {
    final midX = (pts[i].dx + pts[i + 1].dx) / 2;
    final midY = (pts[i].dy + pts[i + 1].dy) / 2;
    path.quadraticBezierTo(pts[i].dx, pts[i].dy, midX, midY);
  }
  path.lineTo(pts.last.dx, pts.last.dy);
  return path;
}

class _MiniPreviewPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final Color crayon;
  final bool isMathGrid;

  _MiniPreviewPainter({
    required this.strokes,
    required this.crayon,
    required this.isMathGrid,
  });

  Offset _scale(double x, double y, Size s) =>
      Offset(x / 100.0 * s.width, y / 116.0 * s.height);

  @override
  void paint(Canvas canvas, Size size) {
    if (isMathGrid) {
      final gridPaint = Paint()
        ..color = const Color(0xFFDBEAFE)
        ..strokeWidth = 0.8;
      for (double gx = 20; gx < 100; gx += 20) {
        final x = gx / 100 * size.width;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
      for (double gy = 20; gy < 116; gy += 20) {
        final y = gy / 116 * size.height;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    } else {
      final red = Paint()
        ..color = const Color(0xFFFCA5A5)
        ..strokeWidth = 1.0;
      final blue = Paint()
        ..color = const Color(0xFF93C5FD)
        ..strokeWidth = 1.0;
      canvas.drawLine(_scale(4, 19, size), _scale(96, 19, size), red);
      canvas.drawLine(_scale(4, 45, size), _scale(96, 45, size), blue);
      canvas.drawLine(_scale(4, 71, size), _scale(96, 71, size), blue);
      canvas.drawLine(_scale(4, 97, size), _scale(96, 97, size), red);
    }

    final ink = Paint()
      ..color = crayon
      ..strokeWidth = size.width * 0.095
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final pts in strokes) {
      if (pts.isEmpty) continue;
      if (pts.length == 1) {
        canvas.drawCircle(
          _scale(pts.first.dx, pts.first.dy, size),
          size.width * 0.05,
          Paint()..color = crayon,
        );
        continue;
      }
      final scaled = pts.map((p) => _scale(p.dx, p.dy, size)).toList();
      canvas.drawPath(_buildSmoothPath(scaled), ink);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniPreviewPainter old) => true;
}

class _FourLineBoardPainter extends CustomPainter {
  final List<StrokeSpec> strokes;
  final int activeStroke;
  final List<_DrawnStroke> completed;
  final List<Offset> live;
  final Color crayon;
  final bool isLowercase;
  final bool isMathGrid;
  final bool isDrawing;
  final bool isDemoPlaying;
  final double demoT;
  final double arrowT;
  final Offset? sparklePos;

  _FourLineBoardPainter({
    required this.strokes,
    required this.activeStroke,
    required this.completed,
    required this.live,
    required this.crayon,
    required this.isLowercase,
    required this.isMathGrid,
    required this.isDrawing,
    required this.isDemoPlaying,
    required this.demoT,
    required this.arrowT,
    required this.sparklePos,
  });

  Offset _scale(double x, double y, Size s) =>
      Offset(x / 100.0 * s.width, y / 116.0 * s.height);

  void _drawDashedPolyline(
    Canvas canvas,
    List<Offset> pts,
    Paint paint, {
    double dashLen = 6.0,
    double gapLen = 6.0,
  }) {
    if (pts.length < 2) return;
    double carry = 0;
    bool drawing = true;
    for (int i = 1; i < pts.length; i++) {
      final a = pts[i - 1];
      final b = pts[i];
      final segLen = (b - a).distance;
      if (segLen <= 0.001) continue;
      double pos = 0;
      while (pos < segLen) {
        final limit = drawing ? dashLen : gapLen;
        final remain = limit - carry;
        final step = math.min(remain, segLen - pos);
        final p1 = Offset.lerp(a, b, pos / segLen)!;
        final p2 = Offset.lerp(a, b, (pos + step) / segLen)!;
        if (drawing) {
          canvas.drawLine(p1, p2, paint);
        }
        pos += step;
        carry += step;
        if (carry >= limit - 0.001) {
          carry = 0;
          drawing = !drawing;
        }
      }
    }
  }

  (Offset pos, double angle) _samplePolyline(List<Offset> pts, double t) {
    final clamped = t.clamp(0.0, 1.0);
    if (pts.length < 2) return (pts.first, 0.0);
    final segPos = clamped * (pts.length - 1);
    final segIdx = segPos.floor().clamp(0, pts.length - 2);
    final frac = segPos - segIdx;
    final a = pts[segIdx];
    final b = pts[segIdx + 1];
    return (Offset.lerp(a, b, frac)!, math.atan2(b.dy - a.dy, b.dx - a.dx));
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Background Copybook 4-Line or Math-Grid rules
    if (isMathGrid) {
      final gridPaint = Paint()
        ..color = const Color(0xFFDBEAFE)
        ..strokeWidth = 1;
      for (double gx = 10; gx < 100; gx += 10) {
        final x = gx / 100 * size.width;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
      for (double gy = 10; gy < 116; gy += 10) {
        final y = gy / 116 * size.height;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
      final guideRule = Paint()
        ..color = const Color(0xFF6366F1)
        ..strokeWidth = 1.6;
      canvas.drawLine(_scale(4, 19, size), _scale(96, 19, size), guideRule);
      canvas.drawLine(_scale(4, 97, size), _scale(96, 97, size), guideRule);
    } else {
      canvas.drawRect(
        Rect.fromLTRB(
          _scale(4, 45, size).dx,
          _scale(4, 45, size).dy,
          _scale(96, 71, size).dx,
          _scale(96, 71, size).dy,
        ),
        Paint()..color = const Color(0x1438BDF8),
      );
      final redRule = Paint()
        ..color = const Color(0xFFF87171)
        ..strokeWidth = 1.6;
      final blueRule = Paint()
        ..color = const Color(0xFF60A5FA)
        ..strokeWidth = 1.6;
      canvas.drawLine(_scale(4, 19, size), _scale(96, 19, size), redRule);
      canvas.drawLine(_scale(4, 45, size), _scale(96, 45, size), blueRule);
      canvas.drawLine(_scale(4, 71, size), _scale(96, 71, size), blueRule);
      canvas.drawLine(_scale(4, 97, size), _scale(96, 97, size), redRule);
    }

    // 2. Wide soft ghost corridor + crisp dashed center dotted path
    final ghostPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = size.width * (isLowercase ? 0.078 : 0.118)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final activeDashPaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final inactiveDashPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int sIdx = 0; sIdx < strokes.length; sIdx++) {
      final s = strokes[sIdx];
      if (s.points.isEmpty) continue;
      final scaled = s.points.map((p) => _scale(p.x, p.y, size)).toList();

      double rawLen = 0;
      for (int i = 1; i < s.points.length; i++) {
        rawLen += (Offset(s.points[i].x, s.points[i].y) -
                Offset(s.points[i - 1].x, s.points[i - 1].y))
            .distance;
      }

      if (rawLen < 5.0) {
        final c = scaled.first;
        final isActiveDot = sIdx == activeStroke;
        canvas.drawCircle(
          c,
          size.width * 0.044,
          Paint()..color = isActiveDot ? const Color(0xFFFEF08A) : const Color(0xFFE2E8F0),
        );
        canvas.drawCircle(
          c,
          size.width * 0.024,
          Paint()..color = isActiveDot ? const Color(0xFFF59E0B) : const Color(0xFF94A3B8),
        );
        if (isActiveDot) {
          final pulseR = size.width * (0.044 + 0.032 * arrowT);
          canvas.drawCircle(
            c,
            pulseR,
            Paint()
              ..color = const Color(0xFFF59E0B).withAlpha(((1.0 - arrowT) * 200).round())
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4,
          );
        }
        continue;
      }

      final path = Path()..moveTo(scaled.first.dx, scaled.first.dy);
      for (final pt in scaled.skip(1)) {
        path.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(path, ghostPaint);
      _drawDashedPolyline(
        canvas,
        scaled,
        sIdx == activeStroke ? activeDashPaint : inactiveDashPaint,
        dashLen: 5.5,
        gapLen: 6.5,
      );
    }

    // 3. Watch-the-Arrow Demo Mode (golden animated trace across all strokes!)
    if (isDemoPlaying && strokes.isNotEmpty) {
      final totalStrokes = strokes.length;
      final scaledPos = demoT * totalStrokes;
      final curDemoIdx = scaledPos.floor().clamp(0, totalStrokes - 1);
      final localT = (scaledPos - curDemoIdx).clamp(0.0, 1.0);

      final demoInk = Paint()
        ..color = const Color(0xFFF59E0B)
        ..strokeWidth = size.width * 0.075
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      for (int i = 0; i <= curDemoIdx; i++) {
        final scaled = strokes[i].points.map((p) => _scale(p.x, p.y, size)).toList();
        if (scaled.length < 2) continue;
        final drawEnd = i < curDemoIdx ? 1.0 : localT;
        final count = math.max(2, (scaled.length * drawEnd).ceil().clamp(2, scaled.length));
        final sub = scaled.sublist(0, count);
        canvas.drawPath(_buildSmoothPath(sub), demoInk);

        if (i == curDemoIdx) {
          final (pos, angle) = _samplePolyline(scaled, drawEnd);
          canvas.save();
          canvas.translate(pos.dx, pos.dy);
          canvas.rotate(angle);
          canvas.drawCircle(Offset.zero, 14, Paint()..color = const Color(0xFFF59E0B));
          canvas.drawCircle(
            Offset.zero,
            14,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.8,
          );
          final tri = Path()
            ..moveTo(6.0, 0)
            ..lineTo(-4.5, -5.2)
            ..lineTo(-4.5, 5.2)
            ..close();
          canvas.drawPath(tri, Paint()..color = Colors.white);
          canvas.restore();
        }
      }
      return;
    }

    // 4. Capital / Numbers Start Anchor (blue numbered circle), End Target Golden Dot & Gliding Arrow
    if (!isLowercase && activeStroke < strokes.length) {
      final pts = strokes[activeStroke].points;
      if (pts.length >= 2) {
        double rawLen = 0;
        for (int i = 1; i < pts.length; i++) {
          rawLen += (Offset(pts[i].x, pts[i].y) - Offset(pts[i - 1].x, pts[i - 1].y)).distance;
        }
        if (rawLen >= 5.0) {
          final scaled = pts.map((p) => _scale(p.x, p.y, size)).toList();
          final startPos = scaled.first;
          final endPos = scaled.last;

          // Golden end target dot
          canvas.drawCircle(endPos, 8.5, Paint()..color = const Color(0xFFFEF08A));
          canvas.drawCircle(
            endPos,
            8.5,
            Paint()
              ..color = const Color(0xFFF59E0B)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0,
          );
          canvas.drawCircle(endPos, 3.2, Paint()..color = const Color(0xFFD97706));

          // Gliding directional golden arrow
          final (arrowPos, angle) = _samplePolyline(scaled, arrowT);
          canvas.save();
          canvas.translate(arrowPos.dx, arrowPos.dy);
          canvas.rotate(angle);
          final arrowAlpha = isDrawing ? 65 : 245;
          canvas.drawCircle(
            Offset.zero,
            11.5,
            Paint()..color = const Color(0xFFF59E0B).withAlpha(arrowAlpha),
          );
          canvas.drawCircle(
            Offset.zero,
            11.5,
            Paint()
              ..color = Colors.white.withAlpha(arrowAlpha)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4,
          );
          final tri = Path()
            ..moveTo(5.2, 0)
            ..lineTo(-3.8, -4.4)
            ..lineTo(-3.8, 4.4)
            ..close();
          canvas.drawPath(tri, Paint()..color = Colors.white.withAlpha(arrowAlpha));
          canvas.restore();

          // Pulsing blue numbered start badge (hidden while actively drawing)
          if (!isDrawing) {
            final pulseRadius = 11.5 + arrowT * 10.0;
            canvas.drawCircle(
              startPos,
              pulseRadius,
              Paint()
                ..color = crayon.withAlpha(((1.0 - arrowT) * 140).round())
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.5,
            );
            canvas.drawCircle(startPos, 11.5, Paint()..color = const Color(0xFF2563EB));
            canvas.drawCircle(
              startPos,
              11.5,
              Paint()
                ..color = Colors.white
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.4,
            );
            final tp = TextPainter(
              text: TextSpan(
                text: '${activeStroke + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              textDirection: TextDirection.ltr,
            )..layout();
            tp.paint(canvas, startPos - Offset(tp.width / 2, tp.height / 2));
          }
        }
      }
    }

    // 5. Child's Completed & Live Smooth Freehand Crayon Strokes
    void drawFreehand(List<Offset> pts, Color strokeColor) {
      if (pts.isEmpty) return;
      final inkPaint = Paint()
        ..color = strokeColor
        ..strokeWidth = size.width * (isLowercase ? 0.064 : 0.095)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (pts.length == 1) {
        canvas.drawCircle(
          _scale(pts.first.dx, pts.first.dy, size),
          size.width * 0.04,
          Paint()..color = strokeColor,
        );
        return;
      }
      final scaled = pts.map((p) => _scale(p.dx, p.dy, size)).toList();
      canvas.drawPath(_buildSmoothPath(scaled), inkPaint);
    }

    for (final done in completed) {
      drawFreehand(done.points, done.color);
    }
    drawFreehand(live, crayon);

    // 6. Colorful 6-dot sparkle burst on stroke completion
    if (sparklePos != null) {
      final center = _scale(sparklePos!.dx, sparklePos!.dy, size);
      const colors = [
        Color(0xFFF59E0B),
        Color(0xFFF43F5E),
        Color(0xFF10B981),
        Color(0xFF3B82F6),
        Color(0xFF8B5CF6),
        Color(0xFFEC4899),
      ];
      for (int i = 0; i < 6; i++) {
        final rad = (i * 60.0) * math.pi / 180.0;
        final pt = center + Offset(math.cos(rad) * 20.0, math.sin(rad) * 20.0);
        canvas.drawCircle(pt, 4.5, Paint()..color = colors[i]);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FourLineBoardPainter old) => true;
}
