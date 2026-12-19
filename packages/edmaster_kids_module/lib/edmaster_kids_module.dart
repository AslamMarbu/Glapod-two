library edmaster_kids_module;

import 'package:flutter/material.dart';
import 'models/curriculum_models.dart';
import 'services/audio_service.dart';
import 'services/points_engine.dart';
import 'theme/edmaster_theme.dart';
import 'screens/start_screen.dart';
import 'screens/alphabet_map_screen.dart';
import 'screens/numbers_map_screen.dart';
import 'screens/roman_numerals_chart_screen.dart';
import 'screens/parent_insights_screen.dart';
import 'widgets/four_line_tracing_board.dart';
import 'widgets/star_celebration_popup.dart';
import 'widgets/word_artwork.dart';
import 'widgets/words_spelling_stage.dart';

export 'models/curriculum_models.dart';
export 'services/points_engine.dart';
export 'services/audio_service.dart';
export 'theme/edmaster_theme.dart';
export 'widgets/word_artwork.dart';
export 'widgets/words_spelling_stage.dart';
export 'widgets/four_line_tracing_board.dart';
export 'widgets/star_celebration_popup.dart';

enum _ModuleView {
  letters,
  alphabetMap,
  numbers,
  numbersMap,
  romanChart,
  parentInsights,
}

enum _LetterStage { upper, upperResult, words, lower, lowerResult }

class EdMasterKidsModule extends StatefulWidget {
  final String initialChildName;
  final void Function(int letterPoints, int numberPoints)? onPointsChanged;

  const EdMasterKidsModule({
    super.key,
    this.initialChildName = 'Little Star',
    this.onPointsChanged,
  });

  @override
  State<EdMasterKidsModule> createState() => _EdMasterKidsModuleState();
}

class _EdMasterKidsModuleState extends State<EdMasterKidsModule> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final EdMasterAudioService _audio = EdMasterAudioService();
  List<LetterCurriculum> _alphabet = [];
  List<NumberCurriculum> _numbers = [];
  EdMasterProgressStore? _store;

  bool _showStart = true;
  _ModuleView _view = _ModuleView.letters;
  _LetterStage _letterStage = _LetterStage.upper;
  int _letterIdx = 0;
  int _numberIdx = 0;

  TracingResult? _lastLetterResult;
  PointUpdateResult? _lastLetterPointChange;
  bool _showNumberResult = false;
  TracingResult? _lastNumResult;
  PointUpdateResult? _lastNumPointChange;

  static const _rainbowTiles = [
    (Color(0xFFF43F5E), Color(0xFFBE123C)),
    (Color(0xFF0EA5E9), Color(0xFF0369A1)),
    (Color(0xFF10B981), Color(0xFF047857)),
    (Color(0xFFF97316), Color(0xFFC2410C)),
    (Color(0xFF8B5CF6), Color(0xFF6D28D9)),
    (Color(0xFFEC4899), Color(0xFFBE185D)),
  ];

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _audio.init();
    final results = await Future.wait([
      CurriculumRepository.loadAlphabet(),
      CurriculumRepository.loadNumbers(),
      EdMasterProgressStore.load(defaultName: widget.initialChildName),
    ]);
    if (!mounted) return;
    final alpha = results[0] as List<LetterCurriculum>;
    final nums = results[1] as List<NumberCurriculum>;
    final store = results[2] as EdMasterProgressStore;

    final lIdx = alpha.indexWhere((e) => e.letter == store.resumeLetter);
    setState(() {
      _alphabet = alpha;
      _numbers = nums;
      _store = store;
      _audio.voiceEnabled = store.voiceEnabled;
      _letterIdx = lIdx >= 0 ? lIdx : 0;
      _numberIdx = (store.resumeNumber - 1).clamp(0, nums.length - 1);
    });
  }

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }

  /// Auto-speaks the active Capital/Small letter or Number whenever the child
  /// opens or transitions to a tracing board (matching the web app).
  void _scheduleAutoSpeak() {
    Future.delayed(const Duration(milliseconds: 220), () {
      if (!mounted || _showStart) return;
      final store = _store;
      if (store == null || !store.voiceEnabled) return;
      if (_view == _ModuleView.letters && _alphabet.isNotEmpty) {
        final cur = _alphabet[_letterIdx];
        if (_letterStage == _LetterStage.upper) {
          _audio.speakLetterIntro(cur.letter, isLower: false);
        } else if (_letterStage == _LetterStage.lower) {
          _audio.speakLetterIntro(cur.letter, isLower: true);
        }
      } else if (_view == _ModuleView.numbers &&
          !_showNumberResult &&
          _numbers.isNotEmpty) {
        final cur = _numbers[_numberIdx];
        _audio.speakNumber(cur.num, cur.displayWord);
      }
    });
  }

  /// Shows the 50-Point Replay Warning dialog before re-tracing a mastered
  /// letter side or number (matching web app's ReplayMaxPointsModal).
  Future<bool> _confirmReplayIfFull({
    required int currentPoints,
    required String targetLabel,
  }) async {
    if (currentPoints < 50) return true;
    _audio.playTap();
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ToyCard(
            borderColor: const Color(0xFFF59E0B),
            borderRadius: 28,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFFCD34D), width: 2.5),
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFFD97706),
                    size: 30,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Replaying Full Score (50 pts)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFDE68A), width: 1.5),
                  ),
                  child: Text(
                    'You already earned full 50 / 50 points on $targetLabel! Replaying will reset this score and count fresh from your new stars.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF92400E),
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ToyButton(
                        color: const Color(0xFFF1F5F9),
                        lipColor: const Color(0xFFCBD5E1),
                        height: 46,
                        onTap: () {
                          _audio.playTap();
                          Navigator.pop(ctx, false);
                        },
                        child: const Text(
                          'Keep 50 pts',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ToyButton(
                        color: const Color(0xFFF59E0B),
                        lipColor: const Color(0xFFD97706),
                        height: 46,
                        onTap: () {
                          _audio.playTap();
                          Navigator.pop(ctx, true);
                        },
                        child: const Text(
                          'Trace Again',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return proceed == true;
  }

  Future<void> _showPointsRulesDialog() async {
    _audio.playTap();
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ToyCard(
            borderColor: const Color(0xFF38BDF8),
            borderRadius: 28,
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFFCD34D),
                            width: 2,
                          ),
                        ),
                        child: const EdMasterAssetImage(
                          'assets/images/edmaster_logo.png',
                          width: 34,
                          height: 34,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Point System Rules',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              'Every star updates your letter & number score!',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _ruleRow(
                    '★★★★★',
                    '5 Stars · Neat & Inside Lines',
                    '+30 pts',
                    const Color(0xFF059669),
                    const Color(0xFFECFDF5),
                    const Color(0xFFA7F3D0),
                  ),
                  _ruleRow(
                    '★★★★☆',
                    '4 Stars · Very Good',
                    '+15 pts',
                    const Color(0xFF0284C7),
                    const Color(0xFFF0F9FF),
                    const Color(0xFFBAE6FD),
                  ),
                  _ruleRow(
                    '★★★☆☆',
                    '3 Stars · Good Try',
                    '+5 pts',
                    const Color(0xFFD97706),
                    const Color(0xFFFFFBEB),
                    const Color(0xFFFDE68A),
                  ),
                  _ruleRow(
                    '★★☆☆☆',
                    '2 Stars · Needs Practice',
                    '-5 pts',
                    const Color(0xFFE11D48),
                    const Color(0xFFFFF1F2),
                    const Color(0xFFFECDD3),
                  ),
                  _ruleRow(
                    '★☆☆☆☆',
                    '1 Star · Crossed Lines',
                    '-10 pts',
                    const Color(0xFFBE123C),
                    const Color(0xFFFFF1F2),
                    const Color(0xFFFDA4AF),
                  ),
                  const SizedBox(height: 10),
                  _ruleInfoBox(
                    'Maximum Points',
                    'Up to 50 pts for Capital + 50 pts for Small (100 pts per letter), and up to 50 pts per Number (1 to 100).',
                  ),
                  const SizedBox(height: 6),
                  _ruleInfoBox(
                    'Higher Stars Add the Difference',
                    'Trace again with better accuracy to earn more points until you reach 50 / 50.',
                  ),
                  const SizedBox(height: 6),
                  _ruleInfoBox(
                    'Negative Points Recovery',
                    'If points drop below 0 from 1–2 stars, keep tracing neatly to earn positive points and climb back above 0.',
                  ),
                  const SizedBox(height: 6),
                  _ruleInfoBox(
                    'Replaying After Full 50 Points',
                    'Once you hit 50 / 50 on a level, tracing it again resets that side and counts fresh from your new stars.',
                  ),
                  const SizedBox(height: 16),
                  ToyButton(
                    color: const Color(0xFF10B981),
                    lipColor: const Color(0xFF047857),
                    height: 48,
                    onTap: () {
                      _audio.playTap();
                      _store?.hasSeenRules = true;
                      _store?.save();
                      Navigator.of(ctx).pop();
                    },
                    child: const Text(
                      'Got it! Let\'s Play!',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ruleRow(
    String stars,
    String label,
    String pts,
    Color ptsColor,
    Color bgColor,
    Color borderColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Row(
        children: [
          Text(
            stars,
            style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 13.5),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
          Text(
            pts,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12.5,
              color: ptsColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ruleInfoBox(String title, String body) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            body,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRestartGame() async {
    _audio.playTap();
    final store = _store;
    final totalPts =
        (store?.totalLetterPoints ?? 0) + (store?.totalNumberPoints ?? 0);
    final totalStars =
        (store?.totalLetterStars ?? 0) + (store?.totalNumberStars ?? 0);
    final unlockedL = store?.unlockedLettersCount ?? 1;
    final unlockedN = store?.unlockedNumbersCount ?? 1;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ToyCard(
            borderColor: const Color(0xFFF43F5E),
            borderRadius: 28,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE4E6),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFFDA4AF), width: 2.5),
                  ),
                  child: const Icon(
                    Icons.restart_alt_rounded,
                    color: Color(0xFFE11D48),
                    size: 30,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Restart Game?',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'This resets all points, stars, and unlocked levels back to Letter A and Number 1.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFECDD3), width: 1.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _restartStat('$totalPts', 'Points'),
                      _restartStat('$totalStars ★', 'Stars'),
                      _restartStat('$unlockedL/26', 'Letters'),
                      _restartStat('$unlockedN/100', 'Numbers'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ToyButton(
                        color: const Color(0xFFF1F5F9),
                        lipColor: const Color(0xFFCBD5E1),
                        height: 46,
                        onTap: () {
                          _audio.playTap();
                          Navigator.pop(ctx, false);
                        },
                        child: const Text(
                          'Keep Playing',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ToyButton(
                        color: const Color(0xFFF43F5E),
                        lipColor: const Color(0xFFBE123C),
                        height: 46,
                        onTap: () {
                          _audio.playTap();
                          Navigator.pop(ctx, true);
                        },
                        child: const Text(
                          'Yes, Restart',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) {
      await _resetAllProgress();
    }
  }

  Widget _restartStat(String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Color(0xFFBE123C),
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Future<void> _resetAllProgress() async {
    _audio.stop();
    final fresh = EdMasterProgressStore.initial(
      childName: _store?.childName ?? widget.initialChildName,
    )
      ..hasSeenRules = true
      ..voiceEnabled = _store?.voiceEnabled ?? true;
    await fresh.save();
    if (!mounted) return;
    setState(() {
      _store = fresh;
      _letterIdx = 0;
      _numberIdx = 0;
      _letterStage = _LetterStage.upper;
      _showNumberResult = false;
      _lastLetterResult = null;
      _lastNumResult = null;
      _view = _ModuleView.letters;
    });
    widget.onPointsChanged?.call(0, 0);
    _scheduleAutoSpeak();
  }

  Future<void> _handleLetterComplete(TracingResult res, bool isLower) async {
    final store = _store!;
    final cur = _alphabet[_letterIdx];
    final lp = store.letters[cur.letter]!;
    final pc = calculateNextSidePoints(
      isLower ? lp.lowerPoints : lp.upperPoints,
      res.stars,
    );

    setState(() {
      lp.attempts++;
      if (isLower) {
        lp.lowerCompleted = true;
        lp.lowerPoints = pc.newPoints;
        lp.lowerStars = pc.wasResetFromMax
            ? res.stars
            : (res.stars > lp.lowerStars ? res.stars : lp.lowerStars);
        lp.lowerAccuracy = res.accuracy;
        if (_letterIdx + 1 < _alphabet.length) {
          final nextCode = _alphabet[_letterIdx + 1].letter;
          store.letters[nextCode]?.unlocked = true;
          store.resumeLetter = nextCode;
        }
      } else {
        lp.upperCompleted = true;
        lp.upperPoints = pc.newPoints;
        lp.upperStars = pc.wasResetFromMax
            ? res.stars
            : (res.stars > lp.upperStars ? res.stars : lp.upperStars);
        lp.upperAccuracy = res.accuracy;
      }
      _lastLetterResult = res;
      _lastLetterPointChange = pc;
      _letterStage = isLower ? _LetterStage.lowerResult : _LetterStage.upperResult;
    });
    await store.save();
    widget.onPointsChanged?.call(
      store.totalLetterPoints,
      store.totalNumberPoints,
    );

    if (res.stars >= 4) {
      _audio.playFanfare();
    } else {
      _audio.playStarReward();
    }
    _audio.speakStarPraise(res.stars);

    if (!mounted) return;
    await showWowStarCelebration(
      context,
      StarCelebrationData(
        stars: res.stars,
        headline: res.stars >= 5
            ? 'WOOHOO! EXCELLENT!'
            : res.stars == 4
                ? 'YAY! VERY GOOD!'
                : 'NICE! GOOD TRY!',
        subtitle:
            '${isLower ? 'Small ${cur.lower}' : 'Capital ${cur.letter}'} · ${res.accuracy}% Accuracy',
        pointsText: pc.delta >= 0 ? '+${pc.delta} POINTS!' : '${pc.delta} POINTS',
        accentColor: isLower ? const Color(0xFF8B5CF6) : cur.color,
      ),
    );
  }

  Future<void> _handleNumberComplete(TracingResult res) async {
    final store = _store!;
    final cur = _numbers[_numberIdx];
    final np = store.numbers[cur.num]!;
    final pc = calculateNextSidePoints(np.points, res.stars);

    setState(() {
      np.completed = true;
      np.attempts++;
      np.points = pc.newPoints;
      np.stars = pc.wasResetFromMax
          ? res.stars
          : (res.stars > np.stars ? res.stars : np.stars);
      np.accuracy = res.accuracy;
      if (cur.num < 100) {
        store.numbers[cur.num + 1]?.unlocked = true;
        store.resumeNumber = cur.num + 1;
      }
      _lastNumResult = res;
      _lastNumPointChange = pc;
      _showNumberResult = true;
    });
    await store.save();
    widget.onPointsChanged?.call(
      store.totalLetterPoints,
      store.totalNumberPoints,
    );

    if (res.stars >= 4) {
      _audio.playFanfare();
    } else {
      _audio.playStarReward();
    }
    _audio.speakNumberResult(cur.num, cur.displayWord, res.stars);

    if (!mounted) return;
    await showWowStarCelebration(
      context,
      StarCelebrationData(
        stars: res.stars,
        headline: res.stars >= 5
            ? 'WOOHOO! EXCELLENT!'
            : res.stars == 4
                ? 'YAY! VERY GOOD!'
                : 'NICE! GOOD TRY!',
        subtitle: 'Number ${cur.num} · ${cur.word}',
        pointsText: pc.delta >= 0 ? '+${pc.delta} POINTS!' : '${pc.delta} POINTS',
        accentColor: cur.color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    if (store == null || _alphabet.isEmpty || _numbers.isEmpty) {
      return const Scaffold(
        body: EdMasterBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_showStart) {
      return EdMasterStartScreen(
        resumeLetter: store.resumeLetter,
        resumeNumber: store.resumeNumber,
        hasStarted: store.hasStarted,
        totalPoints: store.totalLetterPoints + store.totalNumberPoints,
        totalStars: store.totalLetterStars + store.totalNumberStars,
        onStartLetters: () async {
          _audio.playTap();
          setState(() {
            _showStart = false;
            _view = _ModuleView.letters;
            _letterStage = _LetterStage.upper;
          });
          if (!store.hasSeenRules) {
            await _showPointsRulesDialog();
          }
          _scheduleAutoSpeak();
        },
        onStartNumbers: () async {
          _audio.playTap();
          setState(() {
            _showStart = false;
            _view = _ModuleView.numbers;
            _showNumberResult = false;
          });
          if (!store.hasSeenRules) {
            await _showPointsRulesDialog();
          }
          _scheduleAutoSpeak();
        },
        onOpenMap: () {
          _audio.playTap();
          setState(() {
            _showStart = false;
            _view = _ModuleView.alphabetMap;
          });
        },
        onOpenRules: _showPointsRulesDialog,
      );
    }

    final curLetter = _alphabet[_letterIdx];
    final curNumber = _numbers[_numberIdx];
    final isNumbersMode = _view == _ModuleView.numbers ||
        _view == _ModuleView.numbersMap ||
        _view == _ModuleView.romanChart;

    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildRichDrawer(store, curLetter, curNumber),
      body: EdMasterBackground(
        child: SafeArea(
          child: Column(
            children: [
              // 1. Custom Chunky 3D Toy Top Header + Live Points HUD Bar
              _buildToyHeaderAndHud(
                store: store,
                curLetter: curLetter,
                curNumber: curNumber,
                isNumbersMode: isNumbersMode,
              ),

              // 2. Active Screen Body
              Expanded(
                child: _buildActiveBody(store, curLetter, curNumber),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToyHeaderAndHud({
    required EdMasterProgressStore store,
    required LetterCurriculum curLetter,
    required NumberCurriculum curNumber,
    required bool isNumbersMode,
  }) {
    final lp = store.letters[curLetter.letter]!;
    final np = store.numbers[curNumber.num]!;
    final totalPts = isNumbersMode ? store.totalNumberPoints : store.totalLetterPoints;
    final totalStars = isNumbersMode ? store.totalNumberStars : store.totalLetterStars;
    final bestLabel = isNumbersMode
        ? (store.bestNumber != null
            ? '#${store.bestNumber!.num} (${store.bestNumber!.points})'
            : '—')
        : (store.bestLetter != null
            ? '${store.bestLetter!.letter} (${store.bestLetter!.totalPoints})'
            : '—');

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xF5FFFFFF),
        border: Border(
          bottom: BorderSide(
            color: isNumbersMode
                ? const Color(0xFFFDE68A)
                : const Color(0xFFBAE6FD),
            width: 2,
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              children: [
                // Chunky 3D Menu Button
                ToyButton(
                  width: 40,
                  height: 40,
                  padding: EdgeInsets.zero,
                  borderRadius: 13,
                  lipDepth: 3.5,
                  color: isNumbersMode
                      ? const Color(0xFFF97316)
                      : const Color(0xFF0EA5E9),
                  lipColor: isNumbersMode
                      ? const Color(0xFFC2410C)
                      : const Color(0xFF0369A1),
                  onTap: () {
                    _audio.playTap();
                    _scaffoldKey.currentState?.openDrawer();
                  },
                  child: const Icon(Icons.menu_rounded, color: Colors.white, size: 22),
                ),
                const Spacer(),

                // Center Tappable Owl + Rainbow KIDS Logo
                GestureDetector(
                  onTap: () {
                    _audio.stop();
                    _audio.playTap();
                    setState(() => _showStart = true);
                  },
                  child: const EdMasterBrandLogo(compact: true),
                ),
                const Spacer(),

                // Right Chunky 3D Controls: Rules, Restart, Sound
                ToyButton(
                  width: 36,
                  height: 36,
                  padding: EdgeInsets.zero,
                  borderRadius: 12,
                  lipDepth: 3,
                  color: const Color(0xFFE0F2FE),
                  lipColor: const Color(0xFF7DD3FC),
                  onTap: _showPointsRulesDialog,
                  child: const Icon(
                    Icons.help_outline_rounded,
                    size: 19,
                    color: Color(0xFF0369A1),
                  ),
                ),
                const SizedBox(width: 6),
                ToyButton(
                  width: 36,
                  height: 36,
                  padding: EdgeInsets.zero,
                  borderRadius: 12,
                  lipDepth: 3,
                  color: const Color(0xFFFFE4E6),
                  lipColor: const Color(0xFFFDA4AF),
                  onTap: _confirmRestartGame,
                  child: const Icon(
                    Icons.refresh_rounded,
                    size: 19,
                    color: Color(0xFFBE123C),
                  ),
                ),
                const SizedBox(width: 6),
                ToyButton(
                  width: 38,
                  height: 36,
                  padding: EdgeInsets.zero,
                  borderRadius: 12,
                  lipDepth: 3,
                  color: store.voiceEnabled
                      ? const Color(0xFFFBBF24)
                      : const Color(0xFFE2E8F0),
                  lipColor: store.voiceEnabled
                      ? const Color(0xFFD97706)
                      : const Color(0xFF94A3B8),
                  onTap: () {
                    setState(() {
                      store.voiceEnabled = !store.voiceEnabled;
                      _audio.voiceEnabled = store.voiceEnabled;
                    });
                    if (!store.voiceEnabled) {
                      _audio.stop();
                    } else {
                      _audio.playTap();
                    }
                    store.save();
                  },
                  child: Icon(
                    store.voiceEnabled
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    size: 19,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),

          // Live Points HUD Strip
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            color: isNumbersMode
                ? const Color(0xFFFFFBEB)
                : const Color(0xFFF0F9FF),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total: $totalPts pts',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: totalPts < 0
                        ? const Color(0xFFE11D48)
                        : const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  isNumbersMode
                      ? 'Num #${curNumber.num}: ${np.points}/50'
                      : 'Lvl ${curLetter.letter}: ${lp.totalPoints}/100',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: isNumbersMode
                        ? const Color(0xFFC2410C)
                        : const Color(0xFF0369A1),
                  ),
                ),
                Text(
                  'Best: $bestLabel',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF475569),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                    const SizedBox(width: 2),
                    Text(
                      '$totalStars',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRichDrawer(
    EdMasterProgressStore store,
    LetterCurriculum curLetter,
    NumberCurriculum curNumber,
  ) {
    final completedNums =
        store.numbers.values.where((n) => n.completed).length;
    final totalAllPts = store.totalLetterPoints + store.totalNumberPoints;

    Widget toyNavCard({
      required String title,
      required String subtitle,
      required IconData icon,
      required Color iconBg,
      required bool active,
      Color? cardBg,
      Color? borderColor,
      Color? lipColor,
      Widget? trailing,
      bool closeDrawer = true,
      required VoidCallback onTap,
    }) {
      final bg = cardBg ?? (active ? const Color(0xFFE0F2FE) : Colors.white);
      final border = borderColor ??
          (active ? const Color(0xFF38BDF8) : const Color(0xFFE2E8F0));
      final lip = lipColor ??
          (active ? const Color(0xFF7DD3FC) : const Color(0xFFCBD5E1));

      return Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: GestureDetector(
          onTap: () {
            _audio.playTap();
            if (closeDrawer) Navigator.pop(context);
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border, width: 2),
              boxShadow: [
                BoxShadow(color: lip, offset: const Offset(0, 3)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 6),
                  trailing,
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Drawer(
      width: 312,
      backgroundColor: const Color(0xFFF8FAFC),
      child: SafeArea(
        child: Column(
          children: [
            // 1. Crisp White Drawer Header with Owl Logo, Child Info & X Close Button
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE0F2FE), width: 2),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: const Color(0xFFFDE68A),
                        width: 2,
                      ),
                    ),
                    child: const EdMasterAssetImage(
                      'assets/images/edmaster_logo.png',
                      width: 34,
                      height: 34,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'EdMaster KIDS',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          '${store.childName} · $totalAllPts pts',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      _audio.playTap();
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: const Color(0xFFCBD5E1),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 19,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Scrollable 3D Toy Nav List + Quick Controls
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(13, 12, 13, 14),
                children: [
                  // Warm Amber Home Screen Button
                  toyNavCard(
                    title: 'Home Screen',
                    subtitle: 'Return to EdMaster KIDS home',
                    icon: Icons.home_rounded,
                    iconBg: const Color(0xFFF97316),
                    active: false,
                    cardBg: const Color(0xFFFFFBEB),
                    borderColor: const Color(0xFFFCD34D),
                    lipColor: const Color(0xFFF59E0B),
                    onTap: () {
                      _audio.stop();
                      setState(() => _showStart = true);
                    },
                  ),

                  // 1. Write Letter X
                  toyNavCard(
                    title: 'Write Letter ${curLetter.letter}',
                    subtitle: '4-line A–Z trace & 5 words',
                    icon: Icons.edit_rounded,
                    iconBg: const Color(0xFFF43F5E),
                    active: _view == _ModuleView.letters,
                    onTap: () {
                      _audio.stop();
                      setState(() {
                        _view = _ModuleView.letters;
                        _letterStage = _LetterStage.upper;
                      });
                      _scheduleAutoSpeak();
                    },
                  ),

                  // 2. Numbers 1–100
                  toyNavCard(
                    title: 'Numbers 1–100 (#${curNumber.num})',
                    subtitle: '$completedNums of 100 completed · 50 pts each',
                    icon: Icons.tag_rounded,
                    iconBg: const Color(0xFF6366F1),
                    active: _view == _ModuleView.numbers,
                    onTap: () {
                      _audio.stop();
                      setState(() {
                        _view = _ModuleView.numbers;
                        _showNumberResult = false;
                      });
                      _scheduleAutoSpeak();
                    },
                  ),

                  // 3. A–Z Alphabet Map
                  toyNavCard(
                    title: 'A–Z Alphabet Map',
                    subtitle: '${store.unlockedLettersCount} of 26 letters unlocked',
                    icon: Icons.grid_view_rounded,
                    iconBg: const Color(0xFF0EA5E9),
                    active: _view == _ModuleView.alphabetMap,
                    onTap: () {
                      _audio.stop();
                      setState(() => _view = _ModuleView.alphabetMap);
                    },
                  ),

                  // 4. 1–100 Numbers Map
                  toyNavCard(
                    title: '1–100 Numbers Map',
                    subtitle: '${store.unlockedNumbersCount} of 100 numbers unlocked',
                    icon: Icons.apps_rounded,
                    iconBg: const Color(0xFF0D9488),
                    active: _view == _ModuleView.numbersMap,
                    onTap: () {
                      _audio.stop();
                      setState(() => _view = _ModuleView.numbersMap);
                    },
                  ),

                  // 5. Roman Numerals (I–C)
                  toyNavCard(
                    title: 'Roman Numerals (I–C)',
                    subtitle: 'Colorful 1–100 Roman chart · tap to hear',
                    icon: Icons.menu_book_rounded,
                    iconBg: const Color(0xFFF59E0B),
                    active: _view == _ModuleView.romanChart,
                    onTap: () {
                      _audio.stop();
                      setState(() => _view = _ModuleView.romanChart);
                    },
                  ),

                  // 6. Parent Insights
                  toyNavCard(
                    title: 'Parent Insights',
                    subtitle: 'Letters & Numbers points analytics',
                    icon: Icons.bar_chart_rounded,
                    iconBg: const Color(0xFF10B981),
                    active: _view == _ModuleView.parentInsights,
                    onTap: () {
                      _audio.stop();
                      setState(() => _view = _ModuleView.parentInsights);
                    },
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(color: Color(0xFFE2E8F0), thickness: 1.5),
                  ),

                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'QUICK CONTROLS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),

                  // Quick Control 1: Point System Rules
                  toyNavCard(
                    title: 'Point System Rules',
                    subtitle: 'View star points & scoring rules',
                    icon: Icons.help_outline_rounded,
                    iconBg: const Color(0xFF0284C7),
                    active: false,
                    onTap: _showPointsRulesDialog,
                  ),

                  // Quick Control 2: Voice & Sound Effects (Live ON/OFF)
                  toyNavCard(
                    title: 'Voice & Sound Effects',
                    subtitle: store.voiceEnabled
                        ? 'Indian-accent voice is ON'
                        : 'Sound is currently muted',
                    icon: store.voiceEnabled
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    iconBg: store.voiceEnabled
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFF94A3B8),
                    active: false,
                    closeDrawer: false,
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: store.voiceEnabled
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: store.voiceEnabled
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFFCBD5E1),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        store.voiceEnabled ? 'ON' : 'OFF',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: store.voiceEnabled
                              ? const Color(0xFF15803D)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                    onTap: () {
                      setState(() {
                        store.voiceEnabled = !store.voiceEnabled;
                        _audio.voiceEnabled = store.voiceEnabled;
                      });
                      if (!store.voiceEnabled) {
                        _audio.stop();
                      }
                      store.save();
                    },
                  ),

                  // Quick Control 3: Restart Game
                  toyNavCard(
                    title: 'Restart Game',
                    subtitle: 'Reset all points, stars & progress',
                    icon: Icons.refresh_rounded,
                    iconBg: const Color(0xFFE11D48),
                    active: false,
                    cardBg: const Color(0xFFFFF1F2),
                    borderColor: const Color(0xFFFDA4AF),
                    lipColor: const Color(0xFFF43F5E),
                    onTap: _confirmRestartGame,
                  ),

                  const SizedBox(height: 6),
                  const Text(
                    'Works 100% offline with Indian-accent voice & local progress.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveBody(
    EdMasterProgressStore store,
    LetterCurriculum curLetter,
    NumberCurriculum curNumber,
  ) {
    switch (_view) {
      case _ModuleView.alphabetMap:
        return AlphabetMapScreen(
          alphabet: _alphabet,
          store: store,
          audio: _audio,
          onSelectLetter: (idx) {
            _audio.stop();
            setState(() {
              _letterIdx = idx;
              _letterStage = _LetterStage.upper;
              _view = _ModuleView.letters;
            });
            _scheduleAutoSpeak();
          },
        );
      case _ModuleView.numbersMap:
        return NumbersMapScreen(
          numbers: _numbers,
          store: store,
          audio: _audio,
          onSelectNumber: (idx) {
            _audio.stop();
            setState(() {
              _numberIdx = idx;
              _showNumberResult = false;
              _view = _ModuleView.numbers;
            });
            _scheduleAutoSpeak();
          },
        );
      case _ModuleView.romanChart:
        return RomanNumeralsChartScreen(numbers: _numbers, audio: _audio);
      case _ModuleView.parentInsights:
        return ParentInsightsScreen(
          store: store,
          audio: _audio,
          onProgressUpdated: () => setState(() {}),
          onResetAll: _resetAllProgress,
        );
      case _ModuleView.numbers:
        return _buildNumbersView(store, curNumber);
      case _ModuleView.letters:
        return _buildLettersView(store, curLetter);
    }
  }

  Widget _buildLettersView(EdMasterProgressStore store, LetterCurriculum cur) {
    final lp = store.letters[cur.letter]!;
    final hasPrev = _letterIdx > 0;
    final hasNextUnlocked = _letterIdx + 1 < _alphabet.length &&
        (store.letters[_alphabet[_letterIdx + 1].letter]?.unlocked ?? false);
    final isLower = _letterStage == _LetterStage.lower;
    final isTracing =
        _letterStage == _LetterStage.upper || _letterStage == _LetterStage.lower;

    return Column(
      children: [
        // Top Stepper + 3-Stage Pill Switcher
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Row(
            children: [
              ToyButton(
                width: 34,
                height: 34,
                padding: EdgeInsets.zero,
                borderRadius: 11,
                lipDepth: 2.5,
                color: Colors.white,
                lipColor: const Color(0xFFBAE6FD),
                onTap: hasPrev
                    ? () {
                        _audio.stop();
                        _audio.playTap();
                        setState(() {
                          _letterIdx--;
                          _letterStage = _LetterStage.upper;
                        });
                        _scheduleAutoSpeak();
                      }
                    : null,
                child: const Icon(
                  Icons.chevron_left_rounded,
                  size: 20,
                  color: Color(0xFF0369A1),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () {
                  _audio.stop();
                  _audio.playTap();
                  setState(() => _view = _ModuleView.alphabetMap);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF7DD3FC), width: 2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${cur.letter}${cur.lower}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: cur.color,
                        ),
                      ),
                      if (cur.words.isNotEmpty) ...[
                        const SizedBox(width: 5),
                        WordArtworkWidget(
                          word: cur.words.first.word,
                          emoji: cur.words.first.emoji,
                          size: 20,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ToyButton(
                width: 34,
                height: 34,
                padding: EdgeInsets.zero,
                borderRadius: 11,
                lipDepth: 2.5,
                color: Colors.white,
                lipColor: const Color(0xFFBAE6FD),
                onTap: hasNextUnlocked
                    ? () {
                        _audio.stop();
                        _audio.playTap();
                        setState(() {
                          _letterIdx++;
                          _letterStage = _LetterStage.upper;
                        });
                        _scheduleAutoSpeak();
                      }
                    : null,
                child: const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Color(0xFF0369A1),
                ),
              ),
              const Spacer(),

              // [A Trace | 5 Words | a Trace] Stage Switcher
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFBAE6FD), width: 2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _stagePill(
                      label: '${cur.letter} Trace',
                      active: _letterStage == _LetterStage.upper ||
                          _letterStage == _LetterStage.upperResult,
                      activeColor: cur.color,
                      onTap: () {
                        _audio.stop();
                        _audio.playTap();
                        setState(() => _letterStage = _LetterStage.upper);
                        _scheduleAutoSpeak();
                      },
                    ),
                    _stagePill(
                      label: '5 Words',
                      active: _letterStage == _LetterStage.words,
                      activeColor: const Color(0xFFF59E0B),
                      onTap: () {
                        _audio.stop();
                        _audio.playTap();
                        setState(() => _letterStage = _LetterStage.words);
                      },
                    ),
                    _stagePill(
                      label: '${cur.lower} Trace',
                      active: _letterStage == _LetterStage.lower ||
                          _letterStage == _LetterStage.lowerResult,
                      activeColor: const Color(0xFF8B5CF6),
                      onTap: () {
                        _audio.stop();
                        _audio.playTap();
                        setState(() => _letterStage = _LetterStage.lower);
                        _scheduleAutoSpeak();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Compact Letter Info Card directly above the 4-line board (matches LessonFlow.tsx)
        if (isTracing)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: _buildLetterInfoStrip(cur, lp, isLower),
          ),

        // Main Stage Body
        Expanded(
          child: _letterStage == _LetterStage.words
              ? WordsSpellingStage(
                  key: ValueKey('words_${cur.letter}'),
                  curriculum: cur,
                  audio: _audio,
                  initialCompletedWords: lp.wordsLearned,
                  onWordSpelled: (word) {
                    if (!lp.wordsLearned.contains(word)) {
                      setState(() => lp.wordsLearned.add(word));
                      store.save();
                    }
                  },
                  onAllWordsFinished: () {
                    setState(() => _letterStage = _LetterStage.lower);
                    _scheduleAutoSpeak();
                  },
                )
              : (_letterStage == _LetterStage.upperResult ||
                      _letterStage == _LetterStage.lowerResult)
                  ? _buildLetterResultCard(
                      cur: cur,
                      lp: lp,
                      isLower: _letterStage == _LetterStage.lowerResult,
                    )
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: FourLineTracingBoard(
                        key: ValueKey('trace_${cur.letter}_$isLower'),
                        label: isLower ? cur.lower : cur.letter,
                        strokes: isLower ? cur.lowerStrokes : cur.upperStrokes,
                        accentColor:
                            isLower ? const Color(0xFF8B5CF6) : cur.color,
                        isLowercase: isLower,
                        onHearTap: () => _audio.speakLetterIntro(
                          cur.letter,
                          isLower: isLower,
                        ),
                        onDemoTap: _audio.speakWatchArrow,
                        onStrokeComplete: _audio.playStrokeComplete,
                        onOffTrack: _audio.playOffTrack,
                        onCompleted: (res) => _handleLetterComplete(
                          res,
                          isLower,
                        ),
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildLetterInfoStrip(
    LetterCurriculum cur,
    LetterProgress lp,
    bool isLower,
  ) {
    final accent = isLower ? const Color(0xFF8B5CF6) : cur.color;
    final letterGlyph = isLower ? cur.lower : cur.letter;
    final firstWord = cur.words.isNotEmpty ? cur.words.first.word : '';
    final sidePts = isLower ? lp.lowerPoints : lp.upperPoints;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(242),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              _audio.playTap();
              _audio.speakLetterIntro(cur.letter, isLower: isLower);
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.3, -0.35),
                  radius: 0.9,
                  colors: [
                    accent.withAlpha(210),
                    accent,
                  ],
                ),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: accent.withAlpha(80),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                letterGlyph,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.0,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isLower
                      ? 'Small "${cur.lower}"'
                      : (firstWord.isNotEmpty
                          ? '${cur.letter} for $firstWord'
                          : 'Capital "${cur.letter}"'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  isLower
                      ? 'Write small "${cur.lower}" smoothly on the 4 lines!'
                      : 'Follow the arrow to write ${cur.letter}!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${isLower ? 'Small ${cur.lower}' : 'Capital ${cur.letter}'}: $sidePts / 50 pts',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: sidePts < 0
                        ? const Color(0xFFE11D48)
                        : const Color(0xFF0284C7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ToyButton(
            height: 38,
            borderRadius: 13,
            lipDepth: 3,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            color: const Color(0xFF0EA5E9),
            lipColor: const Color(0xFF0369A1),
            onTap: () {
              _audio.playTap();
              _audio.speakLetterIntro(cur.letter, isLower: isLower);
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.volume_up_rounded, size: 16, color: Colors.white),
                const SizedBox(width: 4),
                Text(
                  'Say $letterGlyph',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stagePill({
    required String label,
    required bool active,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            color: active ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  Widget _buildLetterResultCard({
    required LetterCurriculum cur,
    required LetterProgress lp,
    required bool isLower,
  }) {
    final res = _lastLetterResult!;
    final pc = _lastLetterPointChange;
    final letterLabel = isLower ? cur.lower : cur.letter;
    final sidePts = isLower ? lp.lowerPoints : lp.upperPoints;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ToyCard(
            borderColor: const Color(0xFF7DD3FC),
            borderRadius: 30,
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MiniStarsRow(stars: res.stars, size: 42),
                const SizedBox(height: 10),
                Text(
                  res.stars >= 5
                      ? 'Awesome, $letterLabel!'
                      : res.stars == 4
                          ? 'Great Job, $letterLabel!'
                          : 'Good Try, $letterLabel!',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${res.stars} of 5 Stars · ${res.accuracy}% Drawing Accuracy',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFD97706),
                  ),
                ),
                if (pc != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: pc.delta >= 0
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: pc.delta >= 0
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFFFDA4AF),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${pc.delta >= 0 ? '+${pc.delta}' : '${pc.delta}'} Points · Now ${pc.newPoints} / 50 pts',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: pc.delta >= 0
                                ? const Color(0xFF047857)
                                : const Color(0xFFBE123C),
                          ),
                        ),
                        if (pc.newPoints < 0) ...[
                          const SizedBox(height: 3),
                          Text(
                            'Earn +${-pc.newPoints} positive points to climb back to 0.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF9F1239),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (res.stars <= 2) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFECDD3), width: 1.5),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: Color(0xFFE11D48),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Keep inside the 4 lines! Crossing lines reduces stars.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFBE123C),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Miniature 4-line notebook card showing child's ACTUAL handwritten letter!
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
                  ),
                  child: Row(
                    children: [
                      HandwritingPreviewBox(
                        strokes: res.drawnStrokes,
                        crayon: res.crayon,
                        isMathGrid: false,
                        size: 82,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your handwritten $letterLabel!',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isLower
                                  ? 'Trace again for even more stars, or move to the next letter!'
                                  : 'Trace again for more stars, or move ahead to 5 ${cur.letter} words!',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Expanded(
                      child: ToyButton(
                        color: const Color(0xFFF8FAFC),
                        lipColor: const Color(0xFFCBD5E1),
                        height: 50,
                        onTap: () async {
                          final ok = await _confirmReplayIfFull(
                            currentPoints: sidePts,
                            targetLabel: isLower
                                ? 'Small "${cur.lower}"'
                                : 'Capital "${cur.letter}"',
                          );
                          if (!ok || !mounted) return;
                          _audio.stop();
                          _audio.playTap();
                          setState(() {
                            _letterStage = isLower
                                ? _LetterStage.lower
                                : _LetterStage.upper;
                          });
                          _scheduleAutoSpeak();
                        },
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.refresh_rounded, size: 18, color: Color(0xFF334155)),
                            SizedBox(width: 6),
                            Text(
                              'Trace Again',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF334155),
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
                        height: 50,
                        onTap: () {
                          _audio.stop();
                          _audio.playTap();
                          setState(() {
                            if (!isLower) {
                              _letterStage = _LetterStage.words;
                            } else if (_letterIdx + 1 < _alphabet.length) {
                              _letterIdx++;
                              _letterStage = _LetterStage.upper;
                            } else {
                              _view = _ModuleView.alphabetMap;
                            }
                          });
                          if (isLower && _view == _ModuleView.letters) {
                            _scheduleAutoSpeak();
                          }
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              !isLower
                                  ? '5 Words'
                                  : _letterIdx + 1 < _alphabet.length
                                      ? 'Letter ${_alphabet[_letterIdx + 1].letter}'
                                      : 'All Maps',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumbersView(EdMasterProgressStore store, NumberCurriculum cur) {
    final np = store.numbers[cur.num]!;
    final hasPrev = _numberIdx > 0;
    final hasNextUnlocked = _numberIdx + 1 < _numbers.length &&
        (store.numbers[cur.num + 1]?.unlocked ?? false);

    return Column(
      children: [
        // Top Numbers Stepper Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          child: Row(
            children: [
              ToyButton(
                width: 34,
                height: 34,
                padding: EdgeInsets.zero,
                borderRadius: 11,
                lipDepth: 2.5,
                color: Colors.white,
                lipColor: const Color(0xFFFDBA74),
                onTap: hasPrev
                    ? () {
                        _audio.stop();
                        _audio.playTap();
                        setState(() {
                          _numberIdx--;
                          _showNumberResult = false;
                        });
                        _scheduleAutoSpeak();
                      }
                    : null,
                child: const Icon(
                  Icons.chevron_left_rounded,
                  size: 20,
                  color: Color(0xFFEA580C),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () {
                  _audio.stop();
                  _audio.playTap();
                  setState(() => _view = _ModuleView.numbersMap);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cur.color, width: 2),
                  ),
                  child: Text(
                    '#${cur.num} · ${cur.word}',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: cur.color,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ToyButton(
                width: 34,
                height: 34,
                padding: EdgeInsets.zero,
                borderRadius: 11,
                lipDepth: 2.5,
                color: Colors.white,
                lipColor: const Color(0xFFFDBA74),
                onTap: hasNextUnlocked
                    ? () {
                        _audio.stop();
                        _audio.playTap();
                        setState(() {
                          _numberIdx++;
                          _showNumberResult = false;
                        });
                        _scheduleAutoSpeak();
                      }
                    : null,
                child: const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Color(0xFFEA580C),
                ),
              ),
              const Spacer(),
              // Quick 1–100 Map chip
              GestureDetector(
                onTap: () {
                  _audio.stop();
                  _audio.playTap();
                  setState(() => _view = _ModuleView.numbersMap);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDFA),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: const Color(0xFF5EEAD4), width: 1.8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.apps_rounded, size: 14, color: Color(0xFF0F766E)),
                      SizedBox(width: 3),
                      Text(
                        '1–100',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFFCD34D), width: 1.8),
                ),
                child: Text(
                  'Roman: ${cur.roman}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Compact Number Info Strip directly above the Math-Grid Board
        if (!_showNumberResult)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: _buildNumberInfoStrip(cur, np),
          ),

        Expanded(
          child: _showNumberResult && _lastNumResult != null
              ? _buildNumberResultCard(cur, np)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                  child: FourLineTracingBoard(
                    key: ValueKey('num_trace_${cur.num}'),
                    label: cur.label,
                    strokes: cur.strokes,
                    accentColor: cur.color,
                    isMathGrid: true,
                    onHearTap: () => _audio.speakNumber(cur.num, cur.displayWord),
                    onDemoTap: _audio.speakWatchArrow,
                    onStrokeComplete: _audio.playStrokeComplete,
                    onOffTrack: _audio.playOffTrack,
                    onCompleted: _handleNumberComplete,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildNumberInfoStrip(NumberCurriculum cur, NumberProgress np) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(242),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              _audio.playTap();
              _audio.speakNumber(cur.num, cur.displayWord);
            },
            child: Container(
              width: 46,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: RadialGradient(
                  center: const Alignment(-0.3, -0.35),
                  radius: 0.9,
                  colors: [
                    cur.color.withAlpha(210),
                    cur.color,
                  ],
                ),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: cur.color.withAlpha(80),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    cur.label,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${cur.num} · ${cur.word}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  'Follow the arrow to write ${cur.num} neatly!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Score: ${np.points} / 50 pts',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: np.points < 0
                        ? const Color(0xFFE11D48)
                        : const Color(0xFFC2410C),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ToyButton(
            height: 38,
            borderRadius: 13,
            lipDepth: 3,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            color: const Color(0xFF0EA5E9),
            lipColor: const Color(0xFF0369A1),
            onTap: () {
              _audio.playTap();
              _audio.speakNumber(cur.num, cur.displayWord);
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.volume_up_rounded, size: 16, color: Colors.white),
                const SizedBox(width: 4),
                Text(
                  'Say ${cur.num}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberResultCard(NumberCurriculum cur, NumberProgress np) {
    final res = _lastNumResult!;
    final pc = _lastNumPointChange;
    final wordChars = cur.word.toUpperCase().split('');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ToyCard(
            borderColor: cur.color,
            borderRadius: 30,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MiniStarsRow(stars: res.stars, size: 40),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    HandwritingPreviewBox(
                      strokes: res.drawnStrokes,
                      crayon: res.crayon,
                      isMathGrid: true,
                      size: 76,
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cur.label,
                          style: TextStyle(
                            fontSize: 54,
                            fontWeight: FontWeight.w900,
                            height: 1.0,
                            color: cur.color,
                          ),
                        ),
                        Text(
                          'Roman: ${cur.roman}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFD97706),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (pc != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: pc.delta >= 0
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: pc.delta >= 0
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFFFDA4AF),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${pc.delta >= 0 ? '+${pc.delta}' : '${pc.delta}'} Points · Now ${pc.newPoints} / 50 pts',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: pc.delta >= 0
                                ? const Color(0xFF047857)
                                : const Color(0xFFBE123C),
                          ),
                        ),
                        if (pc.newPoints < 0) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Earn +${-pc.newPoints} positive points to climb back to 0.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF9F1239),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // Rainbow 3D Number Word Tiles
                Wrap(
                  spacing: 5,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: List.generate(wordChars.length, (i) {
                    final ch = wordChars[i];
                    if (ch == ' ' || ch == '-') {
                      return const SizedBox(width: 10);
                    }
                    final pal = _rainbowTiles[i % _rainbowTiles.length];
                    return Container(
                      width: wordChars.length > 10 ? 28 : 34,
                      height: wordChars.length > 10 ? 36 : 42,
                      decoration: BoxDecoration(
                        color: pal.$1,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(color: pal.$2, offset: const Offset(0, 3)),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        ch,
                        style: TextStyle(
                          fontSize: wordChars.length > 10 ? 16 : 19,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),

                ToyButton(
                  color: const Color(0xFFFBBF24),
                  lipColor: const Color(0xFFD97706),
                  height: 48,
                  onTap: () {
                    _audio.playTap();
                    _audio.speakNumber(cur.num, cur.displayWord);
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.volume_up_rounded, color: Color(0xFF0F172A)),
                      const SizedBox(width: 8),
                      Text(
                        'Say "${cur.word}"',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: ToyButton(
                        color: const Color(0xFFF8FAFC),
                        lipColor: const Color(0xFFCBD5E1),
                        height: 48,
                        onTap: () async {
                          final ok = await _confirmReplayIfFull(
                            currentPoints: np.points,
                            targetLabel: 'Number ${cur.num}',
                          );
                          if (!ok || !mounted) return;
                          _audio.stop();
                          _audio.playTap();
                          setState(() => _showNumberResult = false);
                          _scheduleAutoSpeak();
                        },
                        child: Text(
                          'Retry ${cur.num}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (_numberIdx + 1 < _numbers.length)
                      Expanded(
                        child: ToyButton(
                          color: const Color(0xFF10B981),
                          lipColor: const Color(0xFF047857),
                          height: 48,
                          onTap: () {
                            _audio.stop();
                            _audio.playTap();
                            setState(() {
                              _numberIdx++;
                              _showNumberResult = false;
                            });
                            _scheduleAutoSpeak();
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Play ${cur.num + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
