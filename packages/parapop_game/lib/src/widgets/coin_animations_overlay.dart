import 'dart:math';
import 'package:flutter/material.dart';

class CoinFlightEvent {
  final int id;
  final Offset start;
  final Offset target;
  final int count;

  const CoinFlightEvent({
    required this.id,
    required this.start,
    required this.target,
    required this.count,
  });
}

class CoinDropEvent {
  final int id;
  final Offset start;
  final int amount;
  final int count;

  const CoinDropEvent({
    required this.id,
    required this.start,
    required this.amount,
    required this.count,
  });
}

/// Renders flying gold coins arcing into the Coin Scoreboard on Win,
/// and tumbling spinning coins + bold crimson −X 🪙 badge dropping on deduction.
class CoinAnimationsOverlay extends StatelessWidget {
  final List<CoinFlightEvent> flights;
  final List<CoinDropEvent> drops;

  const CoinAnimationsOverlay({
    super.key,
    required this.flights,
    required this.drops,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final f in flights)
            _CoinFlightBurst(key: ValueKey('flight-${f.id}'), event: f),
          for (final d in drops)
            _CoinDropBurst(key: ValueKey('drop-${d.id}'), event: d),
        ],
      ),
    );
  }
}

class _CoinFlightBurst extends StatefulWidget {
  final CoinFlightEvent event;

  const _CoinFlightBurst({super.key, required this.event});

  @override
  State<_CoinFlightBurst> createState() => _CoinFlightBurstState();
}

class _CoinFlightBurstState extends State<_CoinFlightBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 820),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Stack(
          children: List.generate(e.count, (i) {
            final delay = i * 0.06;
            final t = ((_ctrl.value - delay) / (1.0 - delay)).clamp(0.0, 1.0);
            final ease = Curves.easeInOutCubic.transform(t);
            final spreadX = (i - (e.count - 1) / 2) * 16.0;
            final midX = (e.start.dx + e.target.dx) / 2 + spreadX;
            final midY = max(24.0, min(e.start.dy, e.target.dy) - 34.0);

            final inv = 1.0 - ease;
            final x = inv * inv * e.start.dx + 2 * inv * ease * midX + ease * ease * e.target.dx;
            final y = inv * inv * e.start.dy + 2 * inv * ease * midY + ease * ease * e.target.dy;
            final opacity = t < 0.85 ? 1.0 : ((1.0 - t) / 0.15).clamp(0.0, 1.0);
            final scale = 0.75 + sin(t * pi) * 0.45;

            return Positioned(
              left: x - 14,
              top: y - 14,
              child: Opacity(
                opacity: opacity,
                child: Transform.scale(
                  scale: scale,
                  child: const Text('🪙', style: TextStyle(fontSize: 24)),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _CoinDropBurst extends StatefulWidget {
  final CoinDropEvent event;

  const _CoinDropBurst({super.key, required this.event});

  @override
  State<_CoinDropBurst> createState() => _CoinDropBurstState();
}

class _CoinDropBurstState extends State<_CoinDropBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final screenW = MediaQuery.of(context).size.width;
    final safeX = e.start.dx.clamp(48.0, max(48.0, screenW - 56.0));

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = _ctrl.value;
        final badgeOpacity = t < 0.72 ? 1.0 : ((1.0 - t) / 0.28).clamp(0.0, 1.0);
        final badgeY = e.start.dy + 10 + Curves.easeOut.transform(t) * 68;

        return Stack(
          children: [
            // Bold crimson −X 🪙 badge dropping down
            Positioned(
              left: safeX - 36,
              top: badgeY,
              child: Opacity(
                opacity: badgeOpacity,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE11D48),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(60),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    '−${e.amount} 🪙',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
            // Tumbling gold coins fanning out & falling down
            ...List.generate(e.count, (i) {
              final fan = e.count > 1 ? (i / (e.count - 1) - 0.5) : 0.0;
              final dx = fan * 110.0 * Curves.easeOut.transform(t);
              final dy = -16.0 * sin(t * pi) + t * t * 135.0;
              final op = t < 0.7 ? 1.0 : ((1.0 - t) / 0.3).clamp(0.0, 1.0);
              return Positioned(
                left: safeX + dx - 12,
                top: e.start.dy + dy,
                child: Opacity(
                  opacity: op,
                  child: Transform.rotate(
                    angle: fan * 6.0 * t,
                    child: const Text('🪙', style: TextStyle(fontSize: 20)),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
