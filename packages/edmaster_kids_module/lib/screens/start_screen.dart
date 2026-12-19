import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/curriculum_models.dart';
import '../theme/edmaster_theme.dart';

class EdMasterStartScreen extends StatefulWidget {
  final String resumeLetter;
  final int resumeNumber;
  final bool hasStarted;
  final int totalPoints;
  final int totalStars;
  final VoidCallback onStartLetters;
  final VoidCallback onStartNumbers;
  final VoidCallback onOpenMap;
  final VoidCallback onOpenRules;

  const EdMasterStartScreen({
    super.key,
    required this.resumeLetter,
    required this.resumeNumber,
    required this.hasStarted,
    required this.totalPoints,
    required this.totalStars,
    required this.onStartLetters,
    required this.onStartNumbers,
    required this.onOpenMap,
    required this.onOpenRules,
  });

  @override
  State<EdMasterStartScreen> createState() => _EdMasterStartScreenState();
}

class _EdMasterStartScreenState extends State<EdMasterStartScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatCtrl;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final bgAsset = screenW >= 720
        ? 'assets/images/start_bg_desktop.jpg'
        : 'assets/images/start_bg_mobile.jpg';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          EdMasterAssetImage(bgAsset, fit: BoxFit.cover),
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                radius: 0.92,
                colors: [Color(0xE8FFFDF5), Color(0xA8FFFDF5), Color(0x28FFFDF5)],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0.0, constraints.maxHeight - 40),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const EdMasterBrandLogo(compact: false),
                          const SizedBox(height: 12),
                          const Text(
                            'Trace, Count & Shine — ABC & 123',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(height: 12),
                          AnimatedBuilder(
                            animation: _floatCtrl,
                            builder: (_, child) {
                              final dy = math.sin(_floatCtrl.value * math.pi) * -7.0;
                              return Transform.translate(
                                offset: Offset(0, dy),
                                child: child,
                              );
                            },
                            child: const EdMasterAssetImage(
                              'assets/images/kids_writing_transparent.png',
                              height: 196,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ToyButton(
                            width: 310,
                            height: 54,
                            color: const Color(0xFF10B981),
                            lipColor: const Color(0xFF047857),
                            borderRadius: 20,
                            onTap: widget.onStartLetters,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  widget.hasStarted
                                      ? 'Continue Letter ${widget.resumeLetter}'
                                      : 'Start Letters A–Z',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          ToyButton(
                            width: 310,
                            height: 52,
                            color: const Color(0xFFF97316),
                            lipColor: const Color(0xFFC2410C),
                            borderRadius: 20,
                            onTap: widget.onStartNumbers,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.tag_rounded, color: Colors.white),
                                const SizedBox(width: 8),
                                Text(
                                  widget.resumeNumber > 1
                                      ? 'Continue Numbers (#${widget.resumeNumber})'
                                      : 'Play Numbers 1–100',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          ToyButton(
                            width: 310,
                            height: 46,
                            color: Colors.white,
                            lipColor: const Color(0xFF38BDF8),
                            borderColor: const Color(0xFF7DD3FC),
                            borderRadius: 18,
                            onTap: widget.onOpenMap,
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.grid_view_rounded, size: 18, color: Color(0xFF0284C7)),
                                SizedBox(width: 8),
                                Text(
                                  'Open A–Z Alphabet Map',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0369A1),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.hasStarted) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(220),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFFCD34D),
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                '${widget.totalPoints} pts · ${widget.totalStars} ★',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          TextButton.icon(
                            onPressed: widget.onOpenRules,
                            icon: const Icon(
                              Icons.menu_book_rounded,
                              size: 18,
                              color: Color(0xFF0284C7),
                            ),
                            label: const Text(
                              'Point System Rules',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0369A1),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
