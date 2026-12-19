import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/curriculum_models.dart';

class StarCelebrationData {
  final int stars;
  final String headline;
  final String? subtitle;
  final String? pointsText;
  final String? emoji;
  final Color accentColor;
  final Duration duration;

  const StarCelebrationData({
    required this.stars,
    required this.headline,
    this.subtitle,
    this.pointsText,
    this.emoji,
    this.accentColor = const Color(0xFFF59E0B),
    this.duration = const Duration(milliseconds: 2200),
  });
}

Future<void> showWowStarCelebration(
  BuildContext context,
  StarCelebrationData data,
) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Star celebration',
    barrierColor: const Color(0x730F172A),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (ctx, _, __) => _WowCelebrationDialog(data: data),
  );
}

class _WowCelebrationDialog extends StatefulWidget {
  final StarCelebrationData data;
  const _WowCelebrationDialog({required this.data});

  @override
  State<_WowCelebrationDialog> createState() => _WowCelebrationDialogState();
}

class _WowCelebrationDialogState extends State<_WowCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();

    Future<void>.delayed(widget.data.duration, () {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stars = widget.data.stars.clamp(1, 5);
    final accent = widget.data.accentColor;

    return GestureDetector(
      onTap: () => Navigator.of(context).maybePop(),
      child: Material(
        color: Colors.transparent,
        child: Center(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final t = _ctrl.value;
              final cardScale = Curves.elasticOut.transform(
                math.min(1.0, t * 2.1),
              );

              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Spinning golden sunburst rays
                  Transform.rotate(
                    angle: t * math.pi * 0.7,
                    child: CustomPaint(
                      size: const Size(340, 340),
                      painter: _SunburstPainter(color: accent.withAlpha(89)),
                    ),
                  ),
                  // 360-degree exploding confetti
                  CustomPaint(
                    size: const Size(340, 340),
                    painter: _ConfettiPainter(progress: t),
                  ),
                  // Main celebratory card
                  Transform.scale(
                    scale: cardScale,
                    child: Container(
                      width: 320,
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFFFFBEB),
                            Colors.white,
                            Color(0xFFF0F9FF)
                          ],
                        ),
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: Colors.white, width: 5),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withAlpha(140),
                            blurRadius: 0,
                            spreadRadius: 4,
                          ),
                          const BoxShadow(
                            color: Color(0x450F172A),
                            blurRadius: 32,
                            offset: Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.data.emoji != null
                                  ? null
                                  : Colors.white,
                              gradient: widget.data.emoji != null
                                  ? LinearGradient(
                                      colors: [accent, const Color(0xFFF59E0B)],
                                    )
                                  : null,
                              border: Border.all(color: accent, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x330F172A),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: widget.data.emoji != null
                                ? Text(
                                    widget.data.emoji!,
                                    style: const TextStyle(fontSize: 34),
                                  )
                                : const EdMasterAssetImage(
                                    'assets/images/edmaster_logo.png',
                                    fit: BoxFit.contain,
                                  ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (idx) {
                              final earned = idx < stars;
                              final delay = idx * 0.08;
                              final localT =
                                  ((t - delay) / 0.38).clamp(0.0, 1.0);
                              final s = earned
                                  ? Curves.elasticOut.transform(localT)
                                  : 0.85;
                              return Transform.scale(
                                scale: s,
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    left: 2,
                                    right: 2,
                                    bottom: idx == 2 ? 10 : 0,
                                  ),
                                  child: Icon(
                                    Icons.star_rounded,
                                    size: idx == 2 ? 52 : 44,
                                    color: earned
                                        ? const Color(0xFFFBBF24)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.data.headline,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: stars >= 4
                                  ? const Color(0xFFEA580C)
                                  : const Color(0xFF0284C7),
                            ),
                          ),
                          if (widget.data.subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              widget.data.subtitle!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ],
                          if (widget.data.pointsText != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                widget.data.pointsText!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          const Text(
                            'Tap anywhere to continue',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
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

class _SunburstPainter extends CustomPainter {
  final Color color;
  _SunburstPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final paint = Paint()..color = color;
    const rays = 12;
    for (int i = 0; i < rays; i++) {
      final a1 = (i * 2 * math.pi) / rays;
      final a2 = a1 + math.pi / rays * 0.55;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + math.cos(a1) * radius,
            center.dy + math.sin(a1) * radius)
        ..lineTo(center.dx + math.cos(a2) * radius,
            center.dy + math.sin(a2) * radius)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  _ConfettiPainter({required this.progress});

  static const _colors = [
    Color(0xFFF43F5E),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF0EA5E9),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final eased = Curves.easeOutCubic.transform(progress);
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    for (int i = 0; i < 24; i++) {
      final angle = (i / 24) * math.pi * 2;
      final dist = (90 + (i % 3) * 45) * eased;
      final pos = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist,
      );
      final paint = Paint()
        ..color = _colors[i % _colors.length].withAlpha((alpha * 255).round());
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(progress * 6 + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: 12,
            height: 6,
          ),
          const Radius.circular(3),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}
