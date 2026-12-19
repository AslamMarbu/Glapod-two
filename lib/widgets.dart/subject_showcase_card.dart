import 'dart:math';

import 'package:flutter/material.dart';

/// Actions available when a subject card is expanded.
enum SubjectAction {
  chapters,
  textbook,
  syllabus,
  questionBank,
  questions,
  samplePaper,
}

/// Decorative pattern painter. [kind] picks one of 6 patterns and
/// [animation] drives a slow, seamless motion.
class SubjectPatternPainter extends CustomPainter {
  SubjectPatternPainter({required this.kind, required this.animation})
    : super(repaint: animation);

  static const int kinds = 6;
  final int kind;
  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final fill = Paint()..color = Colors.white.withOpacity(0.18);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withOpacity(0.22);

    switch (kind % kinds) {
      case 0:
        _dots(canvas, size, t, fill);
        break;
      case 1:
        _waves(canvas, size, t, line);
        break;
      case 2:
        _rings(canvas, size, t, line);
        break;
      case 3:
        _stripes(canvas, size, t);
        break;
      case 4:
        _zigzag(canvas, size, t, line);
        break;
      default:
        _bubbles(canvas, size, t, fill);
    }
  }

  void _dots(Canvas c, Size s, double t, Paint p) {
    const gap = 22.0;
    final shift = t * gap;
    for (double y = -gap; y < s.height + gap; y += gap) {
      for (double x = -gap; x < s.width + gap; x += gap) {
        c.drawCircle(Offset(x + shift, y + shift), 2.6, p);
      }
    }
  }

  void _waves(Canvas c, Size s, double t, Paint p) {
    for (int k = 0; k < 3; k++) {
      final base = s.height * (0.3 + k * 0.25);
      final path = Path();
      for (double x = 0; x <= s.width; x += 4) {
        final y = base + sin((x / s.width) * 2 * pi * 1.5 + t * 2 * pi + k) * 9;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      c.drawPath(path, p);
    }
  }

  void _rings(Canvas c, Size s, double t, Paint p) {
    final center = Offset(s.width * 0.85, s.height * 0.25);
    for (int i = 0; i < 5; i++) {
      final r = 16 + i * 20 + sin(t * 2 * pi + i * 0.6) * 3;
      c.drawCircle(center, r, p);
    }
  }

  void _stripes(Canvas c, Size s, double t) {
    const gap = 18.0;
    final shift = t * gap;
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.14)
      ..strokeWidth = 7;
    for (double x = -s.height; x < s.width + gap; x += gap) {
      c.drawLine(
        Offset(x + shift, 0),
        Offset(x + shift + s.height, s.height),
        paint,
      );
    }
  }

  void _zigzag(Canvas c, Size s, double t, Paint p) {
    const step = 12.0;
    final shift = t * step * 2;
    for (final row in const [0.2, 0.5, 0.8]) {
      final base = s.height * row;
      final path = Path();
      var first = true;
      var k = 0;
      for (double x = -step * 4; x <= s.width + step * 2; x += step) {
        final y = base + (k.isEven ? -7 : 7);
        if (first) {
          path.moveTo(x + shift, y);
          first = false;
        } else {
          path.lineTo(x + shift, y);
        }
        k++;
      }
      c.drawPath(path, p);
    }
  }

  void _bubbles(Canvas c, Size s, double t, Paint p) {
    final rnd = Random(kind * 7 + 3);
    for (int i = 0; i < 9; i++) {
      final x = rnd.nextDouble() * s.width;
      final phase = rnd.nextDouble();
      final r = 4 + rnd.nextDouble() * 10;
      final y = s.height * (1 - ((phase + t) % 1.0));
      c.drawCircle(Offset(x, y), r, p);
    }
  }

  @override
  bool shouldRepaint(covariant SubjectPatternPainter oldDelegate) => false;
}

class SubjectShowcaseCard extends StatefulWidget {
  const SubjectShowcaseCard({
    super.key,
    required this.index,
    required this.subjectName,
    required this.color,
    required this.chapterCount,
    required this.scrollController,
    required this.ambient,
    required this.isExpanded,
    required this.onToggle,
    required this.onAction,
    this.imageUrl,
    this.textbookUrl,
    this.syllabusUrl,
    this.isQuestionBankEnabled = false,
    this.isQuestionsEnabled = false,
    this.isSamplePaperEnabled = false,
  });

  final int index;
  final String subjectName;
  final Color color;
  final int chapterCount;
  final ScrollController scrollController;
  final Animation<double> ambient;
  final bool isExpanded;
  final VoidCallback onToggle;
  final void Function(SubjectAction action) onAction;
  final String? imageUrl;
  final String? textbookUrl;
  final String? syllabusUrl;
  final bool isQuestionBankEnabled;
  final bool isQuestionsEnabled;
  final bool isSamplePaperEnabled;

  @override
  State<SubjectShowcaseCard> createState() => _SubjectShowcaseCardState();
}

class _SubjectShowcaseCardState extends State<SubjectShowcaseCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro;
  // 0 = card is at the bottom edge of the screen, 1 = fully revealed.
  final ValueNotifier<double> _reveal = ValueNotifier<double>(0);
  double _viewportHeight = 800;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    widget.scrollController.addListener(_updateReveal);

    // Staggered entrance for the first few cards.
    Future.delayed(Duration(milliseconds: 70 * min(widget.index, 8)), () {
      if (mounted) _intro.forward();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updateReveal();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewportHeight = MediaQuery.sizeOf(context).height;
  }

  @override
  void didUpdateWidget(covariant SubjectShowcaseCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController.removeListener(_updateReveal);
      widget.scrollController.addListener(_updateReveal);
    }
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_updateReveal);
    _intro.dispose();
    _reveal.dispose();
    super.dispose();
  }

  void _updateReveal() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final v = ((_viewportHeight - top) / (_viewportHeight * 0.35))
        .clamp(0.0, 1.0)
        .toDouble();
    if ((v - _reveal.value).abs() > 0.002) {
      _reveal.value = v;
    }
  }

  List<_ActionSpec> _actions() {
    return [
      const _ActionSpec(
        SubjectAction.chapters,
        'Chapters',
        Icons.auto_stories_rounded,
      ),
      if (widget.textbookUrl != null)
        const _ActionSpec(
          SubjectAction.textbook,
          'Textbook',
          Icons.menu_book_rounded,
        ),
      if (widget.syllabusUrl != null)
        const _ActionSpec(
          SubjectAction.syllabus,
          'Syllabus',
          Icons.description_rounded,
        ),
      if (widget.isQuestionBankEnabled)
        const _ActionSpec(
          SubjectAction.questionBank,
          'Question Bank',
          Icons.library_books_rounded,
        ),
      if (widget.isQuestionsEnabled)
        const _ActionSpec(
          SubjectAction.questions,
          'Questions',
          Icons.quiz_rounded,
        ),
      if (widget.isSamplePaperEnabled)
        const _ActionSpec(
          SubjectAction.samplePaper,
          'Sample Paper',
          Icons.article_rounded,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final actions = _actions();

    return AnimatedBuilder(
      animation: _intro,
      builder: (context, inner) {
        final intro = Curves.easeOutCubic.transform(_intro.value);
        return ValueListenableBuilder<double>(
          valueListenable: _reveal,
          builder: (context, reveal, child) {
            final t = (Curves.easeOutCubic.transform(reveal) * intro)
                .clamp(0.0, 1.0)
                .toDouble();
            return Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 36),
                child: Transform.scale(scale: 0.94 + 0.06 * t, child: child),
              ),
            );
          },
          child: inner,
        );
      },
      child: _card(actions),
    );
  }

  Widget _card(List<_ActionSpec> actions) {
    final c = widget.color;
    final dark = Color.lerp(c, Colors.black, 0.3)!;
    final expanded = widget.isExpanded;
    final radius = BorderRadius.circular(26);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: c.withOpacity(expanded ? 0.45 : 0.28),
            blurRadius: expanded ? 28 : 16,
            offset: Offset(0, expanded ? 14 : 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c, dark],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: SubjectPatternPainter(
                      kind: widget.index,
                      animation: widget.ambient,
                    ),
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.onToggle,
                  splashColor: Colors.white.withOpacity(0.15),
                  highlightColor: Colors.white.withOpacity(0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _header(actions.length - 1),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            child: expanded
                                ? _actionWrap(actions)
                                : const SizedBox(
                                    key: ValueKey('closed'),
                                    width: double.infinity,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(int resourceCount) {
    return Row(
      children: [
        _badge(),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.subjectName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.chapterCount} chapters • $resourceCount resources',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        AnimatedRotation(
          turns: widget.isExpanded ? 0.5 : 0,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.22),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
      ],
    );
  }

  Widget _badge() {
    final name = widget.subjectName;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final fallback = Center(
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
    final url = widget.imageUrl;

    return Container(
      width: 60,
      height: 60,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.22),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
      ),
      child: url == null
          ? fallback
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback,
            ),
    );
  }

  Widget _actionWrap(List<_ActionSpec> actions) {
    return Padding(
      key: const ValueKey('open'),
      padding: const EdgeInsets.only(top: 16),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final a in actions)
            _ActionChip(
              icon: a.icon,
              label: a.label,
              onTap: () => widget.onAction(a.action),
            ),
        ],
      ),
    );
  }
}

class _ActionSpec {
  const _ActionSpec(this.action, this.label, this.icon);
  final SubjectAction action;
  final String label;
  final IconData icon;
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withOpacity(0.2),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
