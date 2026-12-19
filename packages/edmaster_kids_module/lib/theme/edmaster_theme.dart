import 'package:flutter/material.dart';
import '../models/curriculum_models.dart';

/// Soft playful sky-blue -> soft cloud -> warm buttercream gradient matching the web app.
class EdMasterBackground extends StatelessWidget {
  final Widget child;
  const EdMasterBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.52, 1.0],
          colors: [
            Color(0xFFDFF3FF),
            Color(0xFFEEF9FF),
            Color(0xFFFEF9C3),
          ],
        ),
      ),
      child: child,
    );
  }
}

/// Chunky tactile 3D toy button with thick bottom lip and spring press animation.
class ToyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final Color lipColor;
  final Color? borderColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double? width;
  final double? height;
  final double lipDepth;

  const ToyButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.color,
    required this.lipColor,
    this.borderColor,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
    this.width,
    this.height,
    this.lipDepth = 4.5,
  });

  @override
  State<ToyButton> createState() => _ToyButtonState();
}

class _ToyButtonState extends State<ToyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final dy = _pressed ? widget.lipDepth - 1.0 : 0.0;
    final shadowDepth = _pressed ? 1.0 : widget.lipDepth;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, dy, 0),
        width: widget.width,
        height: widget.height,
        padding: widget.padding,
        decoration: BoxDecoration(
          color: enabled ? widget.color : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: widget.borderColor ?? (enabled ? widget.lipColor : const Color(0xFFCBD5E1)),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: enabled ? widget.lipColor : const Color(0xFFCBD5E1),
              offset: Offset(0, shadowDepth),
              blurRadius: 0,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: widget.child,
      ),
    );
  }
}

/// Chunky rounded white card with vibrant colored border and 3D lip shadow.
class ToyCard extends StatelessWidget {
  final Widget child;
  final Color borderColor;
  final Color backgroundColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  const ToyCard({
    super.key,
    required this.child,
    this.borderColor = const Color(0xFF7DD3FC),
    this.backgroundColor = Colors.white,
    this.borderRadius = 28,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 3.5),
        boxShadow: [
          BoxShadow(
            color: borderColor.withAlpha(76),
            offset: const Offset(0, 8),
            blurRadius: 0,
          ),
          const BoxShadow(
            color: Color(0x160F172A),
            offset: Offset(0, 12),
            blurRadius: 20,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Official EdMaster owl logo + bold "EdMaster" + rainbow tilted "KIDS" wordmark.
class EdMasterBrandLogo extends StatelessWidget {
  final bool compact;
  const EdMasterBrandLogo({super.key, this.compact = false});

  static const _kidsLetters = [
    ('K', Color(0xFFF43F5E), -0.09),
    ('I', Color(0xFFF59E0B), 0.08),
    ('D', Color(0xFF10B981), -0.08),
    ('S', Color(0xFF0EA5E9), 0.09),
  ];

  @override
  Widget build(BuildContext context) {
    final logoSize = compact ? 36.0 : 66.0;
    final edSize = compact ? 12.0 : 30.0;
    final kidsSize = compact ? 17.0 : 44.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: logoSize,
          height: logoSize,
          padding: EdgeInsets.all(compact ? 3 : 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(compact ? 12 : 20),
            border: Border.all(color: const Color(0xFFE0F2FE), width: compact ? 1.5 : 2.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1E0F172A),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: const EdMasterAssetImage(
            'assets/images/edmaster_logo.png',
            fit: BoxFit.contain,
          ),
        ),
        SizedBox(width: compact ? 8 : 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: edSize,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
                children: const [
                  TextSpan(text: 'Ed', style: TextStyle(color: Color(0xFF0F172A))),
                  TextSpan(text: 'Master', style: TextStyle(color: Color(0xFFF97316))),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: _kidsLetters.map((item) {
                return Transform.rotate(
                  angle: item.$3,
                  child: Padding(
                    padding: EdgeInsets.only(right: compact ? 1.5 : 4),
                    child: Text(
                      item.$1,
                      style: TextStyle(
                        fontSize: kidsSize,
                        fontWeight: FontWeight.w900,
                        height: 1.02,
                        color: item.$2,
                        shadows: [
                          Shadow(
                            color: const Color(0xFF0F172A),
                            offset: Offset(0, compact ? 1.5 : 3.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ],
    );
  }
}

/// Crisp 5-star row used in map tiles and result cards.
class MiniStarsRow extends StatelessWidget {
  final int stars;
  final double size;
  const MiniStarsRow({super.key, required this.stars, this.size = 14});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final filled = i < stars;
        return Icon(
          Icons.star_rounded,
          size: size,
          color: filled ? const Color(0xFFFBBF24) : const Color(0xFFCBD5E1),
        );
      }),
    );
  }
}
