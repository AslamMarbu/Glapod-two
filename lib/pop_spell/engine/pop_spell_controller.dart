import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../data/levels_data.dart';
import '../data/word_bank.dart';
import '../models/balloon_entity.dart';
import '../models/difficulty_level.dart';
import '../models/level_config.dart';
import '../models/player_progress.dart';
import '../models/word_item.dart';
import '../services/progress_storage.dart';
import '../services/sound_engine.dart';

/// Complete game state controller implementing 100% of PopSpell's spelling logic,
/// per-letter 10s/5s timers, scoring, streaks, hearts, auto-skip, auto-advance,
/// flash visibility, 5-star ratings, and student progress persistence.
class PopSpellController extends ChangeNotifier {
  static const int initialHearts = 3;
  static const int firstLetterTimeMs = 10000;
  static const int nextLetterTimeMs = 5000;

  PopSpellController({
    DifficultyLevel initialLevel = DifficultyLevel.beginner,
    this.studentId,
    this.ttsEndpoint,
    this.backendApiBaseUrl,
    this.onRoundComplete,
    this.onProgressChange,
  })  : _selectedLevel = initialLevel,
        soundEngine = PopSpellSoundEngine(ttsEndpoint: ttsEndpoint) {
    _profileMeta = _storage.createEmptyProfileMeta(studentId: studentId);
    unawaited(_loadPersistedState());
  }

  final String? studentId;
  final String? ttsEndpoint;
  final String? backendApiBaseUrl;
  final void Function(RoundSummaryData summary)? onRoundComplete;
  final void Function(PlayerProgress progress)? onProgressChange;

  final PopSpellStorage _storage = PopSpellStorage();
  final PopSpellSoundEngine soundEngine;

  GamePhase _phase = GamePhase.titleMenu;
  DifficultyLevel _selectedLevel;
  PlayerProgress _progress = PlayerProgress.empty();
  late StudentProfileMeta _profileMeta;
  bool _muted = false;

  // Active round state
  List<WordItem> _roundWords = const [];
  int _wordIndex = 0;
  int _wordInstanceKey = 1;
  int _targetIndex = 0;
  List<int> _skippedIndices = const [];
  int _hearts = initialHearts;
  int _score = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _mistakes = 0;
  List<WordItem> _completedWordsInRound = const [];
  int _shakeTrigger = 0;
  BannerMessage? _bannerMessage;
  AutoPopEvent? _autoPopEvent;
  RoundSummaryData? _roundSummary;

  // Per-letter timer state (10s for 1st letter, 5s for every subsequent letter)
  int _letterTotalTimeMs = firstLetterTimeMs;
  int _letterTimeLeftMs = firstLetterTimeMs;
  bool _wordTimingFinished = false;

  // Intermediate timed flash visibility state & manual Show Word toggle
  bool _flashVisible = false;
  double _flashProgress = 1.0;
  bool _wordPeekVisible = false;

  // Phone volume & mute reminder notice
  bool _volumeTipDismissed = false;
  bool _showVolumeTip = false;

  // Internal bookkeeping matching PopSpellGame.tsx refs
  bool _isTransitioningWord = false;
  int _persistedRoundScore = 0;
  int _wordPoints = 0;
  int _autoPopSeq = 0;
  String _lastTimerKey = '';
  DateTime? _lastLetterTick;

  Timer? _letterTimer;
  Timer? _flashTimer;
  Timer? _wordAdvanceTimer;
  Timer? _bannerTimer;
  Timer? _volumeTipTimer;
  bool _disposed = false;

  // Public getters
  GamePhase get phase => _phase;
  DifficultyLevel get selectedLevel => _selectedLevel;
  LevelConfig get activeConfig => kLevelConfigs[_selectedLevel]!;
  PlayerProgress get progress => _progress;
  StudentProfileMeta get profileMeta => _profileMeta;
  bool get muted => _muted;

  List<WordItem> get roundWords => _roundWords;
  int get wordIndex => _wordIndex;
  int get wordInstanceKey => _wordInstanceKey;
  WordItem? get currentWordItem =>
      (_wordIndex >= 0 && _wordIndex < _roundWords.length)
          ? _roundWords[_wordIndex]
          : null;
  int get targetIndex => _targetIndex;
  List<int> get skippedIndices => _skippedIndices;
  int get hearts => _hearts;
  int get score => _score;
  int get streak => _streak;
  int get bestStreak => _bestStreak;
  int get mistakes => _mistakes;
  List<WordItem> get completedWordsInRound => _completedWordsInRound;
  int get shakeTrigger => _shakeTrigger;
  BannerMessage? get bannerMessage => _bannerMessage;
  AutoPopEvent? get autoPopEvent => _autoPopEvent;
  RoundSummaryData? get roundSummary => _roundSummary;

  int get letterTotalTimeMs => _letterTotalTimeMs;
  int get letterTimeLeftMs => _letterTimeLeftMs;
  bool get wordTimingFinished => _wordTimingFinished;

  bool get flashVisible => _flashVisible;
  double get flashProgress => _flashProgress;
  bool get wordPeekVisible => _wordPeekVisible;
  bool get showVolumeTip => _showVolumeTip;

  bool get hasMoreWordsInLevel =>
      _progress.forLevel(_selectedLevel).usedWords.length <
      PopSpellWordBank.forLevel(_selectedLevel).length;

  Future<void> _loadPersistedState() async {
    final loadedProg = await _storage.loadProgress(studentId: studentId);
    final loadedMeta = await _storage.loadProfileMeta(studentId: studentId);
    if (_disposed) return;
    _progress = loadedProg;
    _profileMeta = loadedMeta;
    notifyListeners();
  }

  void _persistAndNotify(PlayerProgress next) {
    _progress = next;
    unawaited(_storage.saveProgress(next, studentId: studentId));
    onProgressChange?.call(next);
  }

  void _syncSnapshotToServer(StudentProfileMeta meta, PlayerProgress prog) {
    final snapshot = _storage.buildSnapshot(meta, prog);
    unawaited(
      _storage.syncProfileToServer(
        snapshot,
        backendApiBaseUrl: backendApiBaseUrl,
      ),
    );
  }

  void _clearPendingTimers() {
    _wordAdvanceTimer?.cancel();
    _wordAdvanceTimer = null;
    _bannerTimer?.cancel();
    _bannerTimer = null;
    _volumeTipTimer?.cancel();
    _volumeTipTimer = null;
    _stopLetterTimer();
    _stopFlashTimer();
  }

  void _stopLetterTimer() {
    _letterTimer?.cancel();
    _letterTimer = null;
  }

  void _stopFlashTimer() {
    _flashTimer?.cancel();
    _flashTimer = null;
  }

  void _showTempBanner(String text, {BannerTone tone = BannerTone.success}) {
    _bannerTimer?.cancel();
    _bannerMessage = BannerMessage(text: text, tone: tone);
    notifyListeners();
    _bannerTimer = Timer(const Duration(milliseconds: 1150), () {
      if (_disposed) return;
      _bannerMessage = null;
      notifyListeners();
    });
  }

  void selectLevel(DifficultyLevel level) {
    _selectedLevel = level;
    notifyListeners();
  }

  void openHistory() {
    _phase = GamePhase.history;
    notifyListeners();
  }

  void backToTitleMenu() {
    _phase = GamePhase.titleMenu;
    notifyListeners();
  }

  void toggleMute() {
    _muted = !_muted;
    soundEngine.setMuted(_muted);
    notifyListeners();
  }

  void unmuteAndTest([String? word]) {
    _muted = false;
    soundEngine.setMuted(false);
    soundEngine.playTestSound(word ?? currentWordItem?.word);
    notifyListeners();
  }

  void dismissVolumeTip() {
    _showVolumeTip = false;
    _volumeTipDismissed = true;
    notifyListeners();
  }

  void togglePeekWord() {
    _wordPeekVisible = !_wordPeekVisible;
    notifyListeners();
  }

  void pauseGame() {
    if (_phase != GamePhase.playing) return;
    _phase = GamePhase.paused;
    _stopLetterTimer();
    notifyListeners();
  }

  void resumeGame() {
    if (_phase != GamePhase.paused) return;
    _phase = GamePhase.playing;
    _startOrResumeLetterTimer();
    notifyListeners();
  }

  void restartFromPause() {
    final updatedProg = _flushPartialPoints();
    unawaited(startRound(_selectedLevel, overrideProgress: updatedProg));
  }

  void exitToMenuFromPause() {
    _clearPendingTimers();
    final updatedProg = _flushPartialPoints();
    _syncSnapshotToServer(_profileMeta, updatedProg);
    _phase = GamePhase.titleMenu;
    notifyListeners();
  }

  Future<void> startRound(
    DifficultyLevel level, {
    PlayerProgress? overrideProgress,
    bool resetCycleFirst = false,
  }) async {
    _clearPendingTimers();

    PlayerProgress currentProg = overrideProgress ?? _progress;
    if (resetCycleFirst) {
      currentProg = await _storage.resetLevelWordCycle(
        currentProg,
        level,
        studentId: studentId,
      );
      _persistAndNotify(currentProg);
    }

    final cfg = kLevelConfigs[level]!;
    final picked =
        _storage.pickNonRepeatingWords(level, currentProg, cfg.wordsPerRound);

    List<WordItem> chosenWords = picked.words;
    PlayerProgress updatedProg = currentProg;

    if (picked.cycleExhausted || chosenWords.isEmpty) {
      updatedProg = await _storage.resetLevelWordCycle(
        currentProg,
        level,
        studentId: studentId,
      );
      _persistAndNotify(updatedProg);
      chosenWords = _storage
          .pickNonRepeatingWords(level, updatedProg, cfg.wordsPerRound)
          .words;
    }

    _isTransitioningWord = false;
    _persistedRoundScore = 0;
    _wordPoints = 0;
    _lastTimerKey = '';

    _selectedLevel = level;
    _roundWords = chosenWords;
    _wordIndex = 0;
    _wordInstanceKey += 1;
    _targetIndex = 0;
    _skippedIndices = const [];
    _wordTimingFinished = false;
    _letterTotalTimeMs = firstLetterTimeMs;
    _letterTimeLeftMs = firstLetterTimeMs;
    _hearts = initialHearts;
    _score = 0;
    _streak = 0;
    _bestStreak = 0;
    _mistakes = 0;
    _completedWordsInRound = const [];
    _roundSummary = null;
    _bannerMessage = null;
    _autoPopEvent = null;
    _wordPeekVisible = false;
    _phase = GamePhase.playing;

    if (!_volumeTipDismissed) {
      _showVolumeTip = true;
      _volumeTipTimer = Timer(const Duration(milliseconds: 6500), () {
        if (_disposed) return;
        _showVolumeTip = false;
        notifyListeners();
      });
    }

    if (chosenWords.isNotEmpty) {
      final firstWord = chosenWords.first.word;
      final lp = updatedProg.forLevel(level);
      if (!lp.usedWords.contains(firstWord)) {
        updatedProg = updatedProg.updateLevel(
          level,
          lp.copyWith(usedWords: [...lp.usedWords, firstWord]),
        );
        _persistAndNotify(updatedProg);
      }
      Future<void>.delayed(const Duration(milliseconds: 200), () {
        if (!_disposed && _phase == GamePhase.playing) {
          soundEngine.speakWord(firstWord);
        }
      });
    }

    _startFlashCountdownIfNeeded();
    _startOrResumeLetterTimer();
    notifyListeners();
  }

  void _startFlashCountdownIfNeeded() {
    _stopFlashTimer();
    final cfg = activeConfig;
    if (_phase != GamePhase.playing || currentWordItem == null) return;
    if (cfg.wordVisibility != WordVisibilityMode.flash) {
      _flashVisible = false;
      _flashProgress = 0.0;
      return;
    }

    _flashVisible = true;
    _flashProgress = 1.0;
    final int totalMs = cfg.flashDurationMs;
    final startTime = DateTime.now();

    _flashTimer = Timer.periodic(const Duration(milliseconds: 45), (timer) {
      if (_disposed || _phase != GamePhase.playing) return;
      final elapsedMs = DateTime.now().difference(startTime).inMilliseconds;
      final remaining = (1.0 - elapsedMs / totalMs).clamp(0.0, 1.0);
      _flashProgress = remaining;
      if (remaining <= 0.0) {
        _flashVisible = false;
        timer.cancel();
      }
      notifyListeners();
    });
  }

  void _startOrResumeLetterTimer() {
    _stopLetterTimer();
    final item = currentWordItem;
    if (item == null ||
        _phase != GamePhase.playing ||
        _wordTimingFinished ||
        _isTransitioningWord ||
        _targetIndex >= item.word.length) {
      return;
    }

    final timerKey = '$_wordInstanceKey:$_targetIndex';
    if (_lastTimerKey != timerKey) {
      _lastTimerKey = timerKey;
      final total = _targetIndex == 0 ? firstLetterTimeMs : nextLetterTimeMs;
      _letterTotalTimeMs = total;
      _letterTimeLeftMs = total;
    }

    _lastLetterTick = DateTime.now();
    _letterTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_disposed || _phase != GamePhase.playing) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final elapsed =
          now.difference(_lastLetterTick ?? now).inMilliseconds;
      _lastLetterTick = now;

      _letterTimeLeftMs = math.max(0, _letterTimeLeftMs - elapsed);
      notifyListeners();

      if (_letterTimeLeftMs <= 0) {
        timer.cancel();
        _handleLetterTimeout(_targetIndex);
      }
    });
  }

  PlayerProgress _flushPartialPoints([int? explicitScore]) {
    final currentScore = explicitScore ?? _score;
    final delta = currentScore - _persistedRoundScore;
    if (delta == 0) return _progress;
    _persistedRoundScore = currentScore;

    final prevLp = _progress.forLevel(_selectedLevel);
    final updated = _progress.updateLevel(
      _selectedLevel,
      prevLp.copyWith(
        totalPoints: math.max(0, prevLp.totalPoints + delta),
        bestScore: math.max(prevLp.bestScore, currentScore),
      ),
    );
    _persistAndNotify(updated);
    return updated;
  }

  void _handleLetterTimeout(int timedOutIdx) {
    final item = currentWordItem;
    if (item == null || _isTransitioningWord || _wordTimingFinished) return;
    if (timedOutIdx >= item.word.length) return;

    final int penalty = activeConfig.pointsPerLetter;
    final String missedLetter = item.word[timedOutIdx];
    final int nextScore = math.max(0, _score - penalty);
    _score = nextScore;
    _wordPoints -= penalty;

    _streak = 0;
    _mistakes += 1;
    _shakeTrigger += 1;
    soundEngine.playWrongTap();
    soundEngine.triggerHaptic(HapticType.wrong);

    _autoPopSeq += 1;
    _autoPopEvent = AutoPopEvent(
      key: _autoPopSeq,
      letter: missedLetter,
      penaltyPoints: penalty,
    );

    if (!_skippedIndices.contains(timedOutIdx)) {
      _skippedIndices = [..._skippedIndices, timedOutIdx];
    }

    final int nextTargetIdx = timedOutIdx + 1;
    _targetIndex = nextTargetIdx;

    final updatedProg = _flushPartialPoints(nextScore);

    if (nextTargetIdx >= item.word.length) {
      _isTransitioningWord = true;
      _wordTimingFinished = true;
      _stopLetterTimer();
      _showTempBanner(
        'Missed $missedLetter! -$penalty pts',
        tone: BannerTone.loss,
      );
      _wordAdvanceTimer = Timer(const Duration(milliseconds: 700), () {
        if (_disposed) return;
        _advanceToNextWord(
          updatedProg: updatedProg,
          finalScoreForRound: nextScore,
          completedList: _completedWordsInRound,
          finalMistakes: _mistakes,
          finalBestStreak: _bestStreak,
        );
      });
    } else {
      _showTempBanner(
        'Missed $missedLetter! -$penalty pts',
        tone: BannerTone.loss,
      );
      _startOrResumeLetterTimer();
    }
    notifyListeners();
  }

  void handleCorrectLetter(String letter, int tappedIdx) {
    final item = currentWordItem;
    if (item == null || _isTransitioningWord || _wordTimingFinished) return;
    if (tappedIdx != _targetIndex) return;

    final int nextTargetIdx = _targetIndex + 1;
    final int newStreak = _streak + 1;
    final int nextBestStreak = math.max(_bestStreak, newStreak);
    final int streakBonus = newStreak >= 3 ? 5 : 0;
    final int letterPoints = activeConfig.pointsPerLetter + streakBonus;

    _streak = newStreak;
    _bestStreak = nextBestStreak;
    _targetIndex = nextTargetIdx;

    if (nextTargetIdx >= item.word.length) {
      _isTransitioningWord = true;
      _stopLetterTimer();

      final bool hadSkipped = _skippedIndices.isNotEmpty;
      final bool mostlySkipped =
          _skippedIndices.length > (item.word.length ~/ 2);
      final int wordBonus = hadSkipped ? 0 : activeConfig.wordBonusPoints;
      final int earnedForWord = _wordPoints + letterPoints + wordBonus;
      _wordPoints = earnedForWord;

      final int totalWordScore = _score + letterPoints + wordBonus;
      _score = totalWordScore;

      soundEngine.playWordComplete();
      soundEngine.triggerHaptic(HapticType.word);
      final ptsText =
          earnedForWord >= 0 ? '+$earnedForWord' : '$earnedForWord';
      _showTempBanner(
        '${item.emoji} ${item.word}! $ptsText pts',
        tone: earnedForWord >= 0 ? BannerTone.success : BannerTone.loss,
      );

      final List<WordItem> nextCompleted = mostlySkipped
          ? _completedWordsInRound
          : [..._completedWordsInRound, item];
      _completedWordsInRound = nextCompleted;

      final prevLp = _progress.forLevel(_selectedLevel);
      final nextUsed = prevLp.usedWords.contains(item.word)
          ? prevLp.usedWords
          : [...prevLp.usedWords, item.word];
      final nextMastered =
          hadSkipped || prevLp.masteredWords.contains(item.word)
              ? prevLp.masteredWords
              : [...prevLp.masteredWords, item.word];

      final int pointsDelta = totalWordScore - _persistedRoundScore;
      _persistedRoundScore = totalWordScore;

      final updatedProg = _progress.updateLevel(
        _selectedLevel,
        prevLp.copyWith(
          usedWords: nextUsed,
          masteredWords: nextMastered,
          totalPoints: math.max(0, prevLp.totalPoints + pointsDelta),
          bestScore: math.max(prevLp.bestScore, totalWordScore),
        ),
      );
      _persistAndNotify(updatedProg);

      _wordAdvanceTimer = Timer(const Duration(milliseconds: 720), () {
        if (_disposed) return;
        _advanceToNextWord(
          updatedProg: updatedProg,
          finalScoreForRound: totalWordScore,
          completedList: nextCompleted,
          finalMistakes: _mistakes,
          finalBestStreak: nextBestStreak,
        );
      });
    } else {
      _wordPoints += letterPoints;
      _score += letterPoints;
      _startOrResumeLetterTimer();
    }
    notifyListeners();
  }

  void handleWrongTap(String tappedLetter) {
    _streak = 0;
    _mistakes += 1;
    _shakeTrigger += 1;
    notifyListeners();
  }

  void handleTargetMissed(String missedLetter) {
    if (_isTransitioningWord || _wordTimingFinished) return;
    _streak = 0;
    _mistakes += 1;
    _shakeTrigger += 1;
    _hearts = math.max(0, _hearts - 1);

    if (_hearts <= 0) {
      _clearPendingTimers();
      final updatedProg = _flushPartialPoints();
      _syncSnapshotToServer(_profileMeta, updatedProg);
      _phase = GamePhase.gameOver;
    }
    notifyListeners();
  }

  void handleSkipWord() {
    if (_selectedLevel != DifficultyLevel.advanced ||
        !_wordTimingFinished ||
        currentWordItem == null ||
        _isTransitioningWord) {
      return;
    }
    _isTransitioningWord = true;
    _clearPendingTimers();
    final updatedProg = _flushPartialPoints();

    _streak = 0;
    _showTempBanner('Next word →', tone: BannerTone.info);

    _wordAdvanceTimer = Timer(const Duration(milliseconds: 340), () {
      if (_disposed) return;
      _advanceToNextWord(
        updatedProg: updatedProg,
        finalScoreForRound: _score,
        completedList: _completedWordsInRound,
        finalMistakes: _mistakes,
        finalBestStreak: _bestStreak,
      );
    });
    notifyListeners();
  }

  void _advanceToNextWord({
    required PlayerProgress updatedProg,
    required int finalScoreForRound,
    required List<WordItem> completedList,
    required int finalMistakes,
    required int finalBestStreak,
  }) {
    _isTransitioningWord = false;
    final int nextWordIdx = _wordIndex + 1;
    if (nextWordIdx >= _roundWords.length) {
      _finishRound(
        finalScore: finalScoreForRound,
        finalCompleted: completedList,
        finalMistakes: finalMistakes,
        finalBestStreak: finalBestStreak,
        latestProg: updatedProg,
      );
    } else {
      _skippedIndices = const [];
      _lastTimerKey = '';
      _letterTimeLeftMs = firstLetterTimeMs;
      _letterTotalTimeMs = firstLetterTimeMs;
      _wordPoints = 0;

      _wordIndex = nextWordIdx;
      _targetIndex = 0;
      _wordTimingFinished = false;
      _wordPeekVisible = false;
      _autoPopEvent = null;
      _wordInstanceKey += 1;

      final upcoming = _roundWords[nextWordIdx];
      final prevLp = updatedProg.forLevel(_selectedLevel);
      if (!prevLp.usedWords.contains(upcoming.word)) {
        final nextProg = updatedProg.updateLevel(
          _selectedLevel,
          prevLp.copyWith(usedWords: [...prevLp.usedWords, upcoming.word]),
        );
        _persistAndNotify(nextProg);
      }
      soundEngine.speakWord(upcoming.word);

      _startFlashCountdownIfNeeded();
      _startOrResumeLetterTimer();
      notifyListeners();
    }
  }

  void _finishRound({
    required int finalScore,
    required List<WordItem> finalCompleted,
    required int finalMistakes,
    required int finalBestStreak,
    required PlayerProgress latestProg,
  }) {
    _clearPendingTimers();
    final int totalWordsInRound = math.max(1, _roundWords.length);
    final bool skippedAll = finalCompleted.isEmpty;
    int stars = 1;
    if (!skippedAll) {
      if (finalCompleted.length >= totalWordsInRound) {
        if (finalMistakes == 0) {
          stars = 5;
        } else if (finalMistakes == 1) {
          stars = 4;
        } else if (finalMistakes == 2) {
          stars = 3;
        } else if (finalMistakes <= 4) {
          stars = 2;
        } else {
          stars = 1;
        }
      } else {
        final int completionBase =
            ((finalCompleted.length / totalWordsInRound) * 5).round();
        stars = (completionBase - (finalMistakes >= 2 ? 1 : 0)).clamp(1, 4);
      }
    }

    final levelProg = latestProg.forLevel(_selectedLevel);
    final totalInLevel = PopSpellWordBank.forLevel(_selectedLevel).length;
    final bool masteredNow = levelProg.usedWords.length >= totalInLevel;

    final updated = latestProg.updateLevel(
      _selectedLevel,
      levelProg.copyWith(
        bestScore: math.max(levelProg.bestScore, finalScore),
        bestStars: math.max(levelProg.bestStars, stars),
        lastStars: stars,
        roundsCompleted: levelProg.roundsCompleted + 1,
      ),
    );
    _persistAndNotify(updated);

    final nextMeta = _profileMeta.copyWith(
      totalStarRating: _profileMeta.totalStarRating + stars,
      lastStarRating: stars,
      updatedAt: DateTime.now().toIso8601String(),
    );
    _profileMeta = nextMeta;
    unawaited(_storage.saveProfileMeta(nextMeta, studentId: studentId));
    _syncSnapshotToServer(nextMeta, updated);

    soundEngine.playRoundVictory();

    final summary = RoundSummaryData(
      level: _selectedLevel,
      score: finalScore,
      levelTotalPoints: updated.forLevel(_selectedLevel).totalPoints,
      wordsCompleted: finalCompleted,
      mistakes: finalMistakes,
      bestStreak: finalBestStreak,
      starsEarned: stars,
      levelMasteredNow: masteredNow,
    );
    _roundSummary = summary;
    _phase = GamePhase.roundSummary;
    notifyListeners();
    onRoundComplete?.call(summary);
  }

  Future<void> resetAllProgress() async {
    final empty = PlayerProgress.empty();
    _persistAndNotify(empty);
    final resetMeta = _profileMeta.copyWith(
      totalStarRating: 0,
      lastStarRating: 0,
      updatedAt: DateTime.now().toIso8601String(),
    );
    _profileMeta = resetMeta;
    await _storage.saveProfileMeta(resetMeta, studentId: studentId);
    _syncSnapshotToServer(resetMeta, empty);
    notifyListeners();
  }

  Future<void> resetLevelCycle(DifficultyLevel level) async {
    final updated = await _storage.resetLevelWordCycle(
      _progress,
      level,
      studentId: studentId,
    );
    _persistAndNotify(updated);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _clearPendingTimers();
    unawaited(soundEngine.dispose());
    super.dispose();
  }
}
