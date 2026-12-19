import 'package:flutter/material.dart';
import '../models/curriculum_models.dart';
import '../services/audio_service.dart';
import '../theme/edmaster_theme.dart';
import 'word_artwork.dart';

class WordsSpellingStage extends StatefulWidget {
  final LetterCurriculum curriculum;
  final EdMasterAudioService audio;
  final List<String> initialCompletedWords;
  final void Function(String word) onWordSpelled;
  final VoidCallback onAllWordsFinished;

  const WordsSpellingStage({
    super.key,
    required this.curriculum,
    required this.audio,
    required this.initialCompletedWords,
    required this.onWordSpelled,
    required this.onAllWordsFinished,
  });

  @override
  State<WordsSpellingStage> createState() => _WordsSpellingStageState();
}

class _WordsSpellingStageState extends State<WordsSpellingStage> {
  static const _tilePalettes = [
    (Color(0xFFF43F5E), Color(0xFFBE123C)),
    (Color(0xFF0EA5E9), Color(0xFF0369A1)),
    (Color(0xFF10B981), Color(0xFF047857)),
    (Color(0xFFF97316), Color(0xFFC2410C)),
    (Color(0xFF8B5CF6), Color(0xFF6D28D9)),
    (Color(0xFFEC4899), Color(0xFFBE185D)),
  ];

  int _wordIdx = 0;
  int? _activeLetterIdx;
  bool _isSpeaking = false;
  late Set<String> _completed;
  int _playSession = 0;

  @override
  void initState() {
    super.initState();
    _initCompleted();
    WidgetsBinding.instance.addPostFrameCallback((_) => _playWord(_wordIdx));
  }

  void _initCompleted() {
    final allowed = widget.curriculum.words.map((w) => w.word).toSet();
    _completed = widget.initialCompletedWords
        .where((w) => allowed.contains(w))
        .toSet();
  }

  @override
  void didUpdateWidget(covariant WordsSpellingStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.curriculum.letter != widget.curriculum.letter) {
      _playSession++;
      _wordIdx = 0;
      _activeLetterIdx = null;
      _isSpeaking = false;
      _initCompleted();
      WidgetsBinding.instance.addPostFrameCallback((_) => _playWord(0));
    }
  }

  @override
  void dispose() {
    _playSession++;
    widget.audio.stop();
    super.dispose();
  }

  Future<void> _playWord(int idx) async {
    final mySession = ++_playSession;
    final word = widget.curriculum.words[idx];
    if (!mounted) return;
    setState(() {
      _isSpeaking = true;
      _activeLetterIdx = null;
    });

    final finishedCleanly = await widget.audio.speakWordAndSpell(
      widget.curriculum.letter,
      word.word,
      (activeIdx) {
        if (mounted && mySession == _playSession) {
          setState(() => _activeLetterIdx = activeIdx);
        }
      },
    );

    if (!mounted || mySession != _playSession) return;
    setState(() {
      _isSpeaking = false;
      _activeLetterIdx = null;
    });

    if (finishedCleanly) {
      final isFirst = !_completed.contains(word.word);
      setState(() => _completed.add(word.word));
      widget.onWordSpelled(word.word);
      if (isFirst) {
        widget.audio.playStrokeComplete();
      }
    }
  }

  void _tapTile(String ch, int idx) {
    _playSession++;
    widget.audio.playTap();
    setState(() {
      _isSpeaking = false;
      _activeLetterIdx = idx;
    });
    widget.audio.speakSingleLetter(ch);
    Future<void>.delayed(const Duration(milliseconds: 520), () {
      if (mounted && _activeLetterIdx == idx) {
        setState(() => _activeLetterIdx = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.curriculum.words;
    final safeIdx = _wordIdx.clamp(0, words.length - 1);
    final current = words[safeIdx];
    final letters = current.word.toUpperCase().split('');
    final allDone = _completed.length >= words.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              // 5-Word Colorful Picture Tabs with Earned Golden Stars
              Row(
                children: List.generate(words.length, (i) {
                  final w = words[i];
                  final isCur = i == safeIdx;
                  final isDone = _completed.contains(w.word);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ToyButton(
                        color: isCur
                            ? const Color(0xFFFCD34D)
                            : isDone
                                ? const Color(0xFFD1FAE5)
                                : Colors.white,
                        lipColor: isCur
                            ? const Color(0xFFD97706)
                            : isDone
                                ? const Color(0xFF10B981)
                                : const Color(0xFFBAE6FD),
                        borderRadius: 16,
                        lipDepth: 3.5,
                        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                        onTap: () {
                          widget.audio.playTap();
                          if (i == safeIdx) {
                            _playWord(i);
                          } else {
                            setState(() {
                              _wordIdx = i;
                              _activeLetterIdx = null;
                            });
                            _playWord(i);
                          }
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            WordArtworkWidget(
                              word: w.word,
                              emoji: w.emoji,
                              size: 26,
                            ),
                            const SizedBox(height: 3),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isDone)
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 12,
                                    color: Color(0xFFD97706),
                                  ),
                                Flexible(
                                  child: Text(
                                    w.word,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: isCur
                                          ? const Color(0xFF0F172A)
                                          : isDone
                                              ? const Color(0xFF065F46)
                                              : const Color(0xFF334155),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),

              // Main Vibrant Word Card with thick colored border + 3D lip
              ToyCard(
                borderColor: current.accent,
                borderRadius: 32,
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
                child: Column(
                  children: [
                    Text(
                      '${widget.curriculum.letter} is for ${current.word} · Word ${safeIdx + 1} of ${words.length}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Giant Glowing Tappable Picture Medallion (RepaintBoundary prevents any flicker!)
                    GestureDetector(
                      onTap: () {
                        widget.audio.playTap();
                        _playWord(safeIdx);
                      },
                      child: RepaintBoundary(
                        child: Container(
                          width: 156,
                          height: 156,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              center: const Alignment(-0.35, -0.45),
                              colors: [
                                Colors.white,
                                current.accent.withAlpha(64),
                              ],
                            ),
                            border: Border.all(color: Colors.white, width: 5),
                            boxShadow: [
                              BoxShadow(
                                color: current.accent.withAlpha(88),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: WordArtworkWidget(
                            key: ValueKey('medallion_${current.word}'),
                            word: current.word,
                            emoji: current.emoji,
                            size: 126,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      current.clue,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Flicker-Free Rainbow 3D Letter-by-Letter Spelling Blocks
                    Wrap(
                      spacing: 7,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: List.generate(letters.length, (i) {
                        final highlighted = _activeLetterIdx == i;
                        final palette = _tilePalettes[i % _tilePalettes.length];
                        final tileW = letters.length >= 9
                            ? 34.0
                            : letters.length >= 7
                                ? 40.0
                                : 46.0;
                        final tileH = letters.length >= 9
                            ? 44.0
                            : letters.length >= 7
                                ? 48.0
                                : 54.0;
                        final fontSz = letters.length >= 9
                            ? 20.0
                            : letters.length >= 7
                                ? 23.0
                                : 27.0;

                        return GestureDetector(
                          onTap: () => _tapTile(letters[i], i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            curve: Curves.easeOut,
                            margin: EdgeInsets.only(
                              top: highlighted ? 0.0 : 6.0,
                              bottom: highlighted ? 6.0 : 0.0,
                            ),
                            width: tileW,
                            height: tileH,
                            decoration: BoxDecoration(
                              color: highlighted
                                  ? const Color(0xFFFBBF24)
                                  : palette.$1,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: highlighted
                                    ? const Color(0xFFD97706)
                                    : palette.$2,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: highlighted
                                      ? const Color(0xFFD97706)
                                      : palette.$2,
                                  offset: const Offset(0, 4),
                                  blurRadius: 0,
                                ),
                                BoxShadow(
                                  color: highlighted
                                      ? const Color(0x99FDE68A)
                                      : const Color(0x00FDE68A),
                                  blurRadius: highlighted ? 10 : 0,
                                  spreadRadius: highlighted ? 3 : 0,
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              letters[i],
                              style: TextStyle(
                                fontSize: fontSz,
                                fontWeight: FontWeight.w900,
                                color: highlighted
                                    ? const Color(0xFF0F172A)
                                    : Colors.white,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      _isSpeaking
                          ? '✨ Spelling ${letters.join(' · ')}'
                          : 'Tap any colored block to hear its letter!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _isSpeaking
                            ? const Color(0xFF0369A1)
                            : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Chunky 3D Spell Again + Next Word Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ToyButton(
                            color: const Color(0xFFFBBF24),
                            lipColor: const Color(0xFFD97706),
                            height: 52,
                            onTap: () {
                              widget.audio.playTap();
                              _playWord(safeIdx);
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _isSpeaking
                                      ? Icons.refresh_rounded
                                      : Icons.volume_up_rounded,
                                  size: 20,
                                  color: const Color(0xFF0F172A),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'Spell Again',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ToyButton(
                            color: const Color(0xFF10B981),
                            lipColor: const Color(0xFF047857),
                            height: 52,
                            onTap: () {
                              widget.audio.playTap();
                              _playSession++;
                              widget.audio.stop();
                              if (safeIdx + 1 < words.length) {
                                setState(() {
                                  _wordIdx = safeIdx + 1;
                                  _activeLetterIdx = null;
                                });
                                _playWord(safeIdx + 1);
                              } else {
                                widget.onAllWordsFinished();
                              }
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    safeIdx + 1 < words.length
                                        ? 'Next Word'
                                        : 'Write Small "${widget.curriculum.lower}"',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (allDone && safeIdx < words.length - 1) ...[
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () {
                          _playSession++;
                          widget.audio.stop();
                          widget.onAllWordsFinished();
                        },
                        child: Text(
                          'All 5 words done — jump to Small "${widget.curriculum.lower}" →',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
