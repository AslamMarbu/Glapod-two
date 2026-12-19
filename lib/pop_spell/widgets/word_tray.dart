import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/difficulty_level.dart';
import '../theme/pop_spell_theme.dart';

/// Picks 2, 3, or 4 clue letter positions based on word length for Advanced
/// partial-hint mode (e.g., MUSTARD -> M _ _ T _ R _), matching WordTray.tsx.
Set<int> getPartialClueIndices(String word) {
  final int len = word.length;
  if (len <= 4) return const {0};
  if (len <= 6) return const {0, 3};
  if (len == 7) return const {0, 3, 5};
  if (len == 8) return const {0, 3, 6};
  if (len == 9) return const {0, 2, 5, 7};
  return const {0, 3, 6, 8};
}

/// Bottom Word Spelling Tray with Memorize flash bar, per-letter timer bar,
/// Show/Hide Word toggle, Skip button, streak badge, gentle shake feedback,
/// and pop-bounce letter tiles (emerald for popped, rose with red letter for missed).
class WordTray extends StatefulWidget {
  final String word;
  final int targetIndex;
  final WordVisibilityMode visibilityMode;
  final bool flashVisible;
  final double flashProgress;
  final bool wordPeekVisible;
  final VoidCallback onTogglePeekWord;
  final VoidCallback? onSkipWord;
  final bool canSkipWord;
  final int letterTimeLeftMs;
  final int letterTotalTimeMs;
  final List<int> skippedIndices;
  final int streak;
  final int shakeTrigger;

  const WordTray({
    super.key,
    required this.word,
    required this.targetIndex,
    required this.visibilityMode,
    required this.flashVisible,
    required this.flashProgress,
    required this.wordPeekVisible,
    required this.onTogglePeekWord,
    this.onSkipWord,
    this.canSkipWord = false,
    required this.letterTimeLeftMs,
    required this.letterTotalTimeMs,
    required this.skippedIndices,
    required this.streak,
    required this.shakeTrigger,
  });

  @override
  State<WordTray> createState() => _WordTrayState();
}

class _WordTrayState extends State<WordTray>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  void didUpdateWidget(covariant WordTray oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeTrigger != oldWidget.shakeTrigger &&
        widget.shakeTrigger > 0) {
      _shakeController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<String> letters = widget.word.split('');
    final bool isVeryLong = letters.length >= 10;
    final bool isLong = letters.length >= 7;

    final Set<int> partialClueIndices =
        widget.visibilityMode == WordVisibilityMode.partial
            ? getPartialClueIndices(widget.word)
            : const <int>{};

    final Set<int> skippedSet = widget.skippedIndices.toSet();

    final bool isFullWordShown =
        widget.visibilityMode == WordVisibilityMode.always ||
            (widget.visibilityMode == WordVisibilityMode.flash &&
                (widget.flashVisible || widget.wordPeekVisible));

    final bool isTimingFinished = widget.targetIndex >= letters.length;
    final int secondsLeft =
        math.max(0, (widget.letterTimeLeftMs / 1000.0).ceil());
    final double timerRatio = widget.letterTotalTimeMs > 0
        ? (widget.letterTimeLeftMs / widget.letterTotalTimeMs).clamp(0.0, 1.0)
        : 0.0;
    final bool isLowTime = !isTimingFinished && widget.letterTimeLeftMs <= 2200;

    final String statusLabel = isTimingFinished
        ? 'Next word...'
        : widget.visibilityMode == WordVisibilityMode.always
            ? 'Pop letters in order'
            : widget.visibilityMode == WordVisibilityMode.flash
                ? (isFullWordShown
                    ? 'Read & pop letters in order'
                    : 'Spell or tap Show Word')
                : widget.visibilityMode == WordVisibilityMode.partial
                    ? 'Fill in the missing letters'
                    : 'Listen & spell from picture';

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Intermediate Flash "Memorize!" Countdown Bar
          if (widget.visibilityMode == WordVisibilityMode.flash &&
              widget.flashVisible &&
              !widget.wordPeekVisible)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Text(
                      'Memorize!',
                      style: PopSpellTheme.body(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: PopSpellTheme.amber800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          height: 6,
                          color: PopSpellTheme.amber100,
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: widget.flashProgress.clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: PopSpellTheme.amber500,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Main Word Tray Card with gentle shake
          AnimatedBuilder(
            animation: _shakeController,
            builder: (context, child) {
              final double dx =
                  math.sin(_shakeController.value * math.pi * 2.0) * -5.0;
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: PopSpellTheme.sky100),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x160F172A),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Per-Letter Timer Progress Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: isTimingFinished
                                ? PopSpellTheme.violet100
                                : isLowTime
                                    ? PopSpellTheme.rose100
                                    : PopSpellTheme.sky100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 12,
                                color: isTimingFinished
                                    ? PopSpellTheme.violet800
                                    : isLowTime
                                        ? PopSpellTheme.rose700
                                        : PopSpellTheme.sky800,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isTimingFinished ? 'Time up' : '${secondsLeft}s',
                                style: PopSpellTheme.monoNum(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: isTimingFinished
                                      ? PopSpellTheme.violet800
                                      : isLowTime
                                          ? PopSpellTheme.rose700
                                          : PopSpellTheme.sky800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              height: 6,
                              color: PopSpellTheme.slate100,
                              alignment: Alignment.centerLeft,
                              child: AnimatedFractionallySizedBox(
                                duration: const Duration(milliseconds: 100),
                                widthFactor: isTimingFinished ? 0.0 : timerRatio,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isTimingFinished
                                        ? PopSpellTheme.violet400
                                        : isLowTime
                                            ? PopSpellTheme.rose500
                                            : PopSpellTheme.sky500,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Status label + Streak + Show Word / Skip actions
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            statusLabel,
                            style: PopSpellTheme.body(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: PopSpellTheme.slate600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.streak >= 2) ...[
                              Text(
                                '${widget.streak}x streak',
                                style: PopSpellTheme.monoNum(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: PopSpellTheme.amber600,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (widget.visibilityMode ==
                                WordVisibilityMode.flash)
                              _TrayActionButton(
                                onTap: widget.onTogglePeekWord,
                                backgroundColor: widget.wordPeekVisible
                                    ? PopSpellTheme.slate200
                                    : PopSpellTheme.sky600,
                                foregroundColor: widget.wordPeekVisible
                                    ? PopSpellTheme.slate800
                                    : Colors.white,
                                icon: widget.wordPeekVisible
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                label: widget.wordPeekVisible
                                    ? 'Hide'
                                    : 'Show Word',
                              ),
                            if (widget.onSkipWord != null)
                              _TrayActionButton(
                                onTap:
                                    widget.canSkipWord ? widget.onSkipWord : null,
                                backgroundColor: widget.canSkipWord
                                    ? PopSpellTheme.violet600
                                    : PopSpellTheme.slate200,
                                foregroundColor: widget.canSkipWord
                                    ? Colors.white
                                    : PopSpellTheme.slate400,
                                leadingIcon: widget.canSkipWord
                                    ? null
                                    : Icons.lock_rounded,
                                trailingIcon: Icons.skip_next_rounded,
                                label: 'Skip',
                                ringColor: widget.canSkipWord
                                    ? PopSpellTheme.violet300
                                    : null,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Letter Tiles Row
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final double gap = isVeryLong
                          ? 3.0
                          : letters.length >= 8
                              ? 4.0
                              : isLong
                                  ? 6.0
                                  : 8.0;
                      final double maxTileW =
                          (constraints.maxWidth - gap * (letters.length - 1)) /
                              math.max(1, letters.length);
                      final double targetW = isVeryLong
                          ? 28.0
                          : letters.length >= 8
                              ? 32.0
                              : isLong
                                  ? 36.0
                                  : 44.0;
                      final double tileW = math.min(targetW, maxTileW);
                      final double tileH = isVeryLong
                          ? 34.0
                          : letters.length >= 8
                              ? 38.0
                              : isLong
                                  ? 42.0
                                  : 48.0;
                      final double fontSize = isVeryLong
                          ? 15.0
                          : letters.length >= 8
                              ? 17.0
                              : isLong
                                  ? 19.0
                                  : 24.0;

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(letters.length, (idx) {
                          final String char = letters[idx];
                          final bool isAutoSkipped = skippedSet.contains(idx);
                          final bool isPopped =
                              idx < widget.targetIndex && !isAutoSkipped;
                          final bool isCurrent = idx == widget.targetIndex;
                          final bool isPartialClue =
                              widget.visibilityMode ==
                                      WordVisibilityMode.partial &&
                                  partialClueIndices.contains(idx);
                          final bool showUnpoppedChar =
                              isFullWordShown || isPartialClue;

                          return Padding(
                            padding: EdgeInsets.only(
                              left: idx == 0 ? 0 : gap,
                            ),
                            child: _LetterTile(
                              key: ValueKey(
                                '${widget.word}-$idx-${isPopped ? 'done' : isAutoSkipped ? 'skip' : 'wait'}',
                              ),
                              char: char,
                              width: tileW,
                              height: tileH,
                              fontSize: fontSize,
                              isAutoSkipped: isAutoSkipped,
                              isPopped: isPopped,
                              isCurrent: isCurrent,
                              isPartialClue: isPartialClue,
                              showUnpoppedChar: showUnpoppedChar,
                            ),
                          );
                        }),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LetterTile extends StatefulWidget {
  final String char;
  final double width;
  final double height;
  final double fontSize;
  final bool isAutoSkipped;
  final bool isPopped;
  final bool isCurrent;
  final bool isPartialClue;
  final bool showUnpoppedChar;

  const _LetterTile({
    super.key,
    required this.char,
    required this.width,
    required this.height,
    required this.fontSize,
    required this.isAutoSkipped,
    required this.isPopped,
    required this.isCurrent,
    required this.isPartialClue,
    required this.showUnpoppedChar,
  });

  @override
  State<_LetterTile> createState() => _LetterTileState();
}

class _LetterTileState extends State<_LetterTile>
    with SingleTickerProviderStateMixin {
  AnimationController? _popController;
  Animation<double>? _scaleAnim;

  @override
  void initState() {
    super.initState();
    if (widget.isPopped || widget.isAutoSkipped) {
      _popController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 220),
      );
      _scaleAnim = TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween(begin: 0.75, end: 1.14)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 55,
        ),
        TweenSequenceItem(
          tween: Tween(begin: 1.14, end: 1.0)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 45,
        ),
      ]).animate(_popController!);
      _popController!.forward();
    }
  }

  @override
  void dispose() {
    _popController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color textColor;
    Border? border;

    if (widget.isAutoSkipped) {
      bgColor = PopSpellTheme.rose100;
      textColor = PopSpellTheme.rose600;
      border = Border.all(color: PopSpellTheme.rose400, width: 2);
    } else if (widget.isPopped) {
      bgColor = PopSpellTheme.emerald500;
      textColor = Colors.white;
      border = null;
    } else if (widget.isCurrent) {
      bgColor = PopSpellTheme.amber50;
      textColor = widget.showUnpoppedChar
          ? PopSpellTheme.amber900
          : PopSpellTheme.amber500;
      border = Border.all(color: PopSpellTheme.amber400, width: 2);
    } else if (widget.isPartialClue) {
      bgColor = PopSpellTheme.violet50;
      textColor = PopSpellTheme.violet900;
      border = Border.all(color: PopSpellTheme.violet200, width: 1);
    } else {
      bgColor = PopSpellTheme.slate100;
      textColor = widget.showUnpoppedChar
          ? PopSpellTheme.slate500
          : PopSpellTheme.slate400;
      border = Border.all(color: PopSpellTheme.slate200, width: 1);
    }

    final String displayChar = (widget.isAutoSkipped ||
            widget.isPopped ||
            widget.showUnpoppedChar)
        ? widget.char
        : '_';

    final tile = Container(
      width: widget.width,
      height: widget.height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: border,
        boxShadow: widget.isPopped
            ? const [
                BoxShadow(
                  color: Color(0x200F172A),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Text(
        displayChar,
        style: PopSpellTheme.display(
          fontSize: widget.fontSize,
          fontWeight: FontWeight.w700,
          color: textColor,
          height: 1.0,
        ),
      ),
    );

    if (_scaleAnim != null) {
      return ScaleTransition(scale: _scaleAnim!, child: tile);
    }
    return tile;
  }
}

class _TrayActionButton extends StatelessWidget {
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final String label;
  final Color? ringColor;

  const _TrayActionButton({
    required this.onTap,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
    this.leadingIcon,
    this.trailingIcon,
    required this.label,
    this.ringColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: ringColor != null
              ? Border.all(color: ringColor!, width: 2)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: foregroundColor),
              const SizedBox(width: 4),
            ],
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 12, color: foregroundColor),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: PopSpellTheme.body(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: foregroundColor,
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 3),
              Icon(trailingIcon, size: 15, color: foregroundColor),
            ],
          ],
        ),
      ),
    );
  }
}
