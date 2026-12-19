import 'dart:async';
import 'dart:math';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../data/word_bank.dart';
import '../models/parapop_models.dart';
import '../services/speech_service.dart';
import '../services/storage_service.dart';
import '../widgets/coin_animations_overlay.dart';
import '../widgets/object_artwork.dart';
import '../widgets/ocean_waves.dart';
import '../widgets/parachute_widget.dart';
import '../widgets/parapop_asset_image.dart';
import '../widgets/word_prompt_dock.dart';

enum _GamePhase { announcing, playing, roundResult, paused, levelComplete }

enum _ParachuteStatus { falling, popped, wrong, splashed }

class _ActiveParachute {
  final String id;
  final WordItem item;
  final bool isTarget;
  final ParachutePalette palette;
  double xPct; // 12..88
  double yPct; // staggered negative to 96
  double vx;
  double targetVx;
  double dirTimer;
  final double speedJitter;
  final double swayOffset;
  final double swaySpeed;
  _ParachuteStatus status;

  _ActiveParachute({
    required this.id,
    required this.item,
    required this.isTarget,
    required this.palette,
    required this.xPct,
    required this.yPct,
    required this.vx,
    required this.targetVx,
    required this.dirTimer,
    required this.speedJitter,
    required this.swayOffset,
    required this.swaySpeed,
    this.status = _ParachuteStatus.falling,
  });
}

class _CoinMathToast {
  final int id;
  final int before;
  final int delta;
  final int after;
  final int gameAfter;
  final String reason;
  final bool isNegative;

  const _CoinMathToast({
    required this.id,
    required this.before,
    required this.delta,
    required this.after,
    required this.gameAfter,
    required this.reason,
    required this.isNegative,
  });
}

class _FloatingErrorNote {
  final String id;
  final Offset pos;
  final String text;

  const _FloatingErrorNote({required this.id, required this.pos, required this.text});
}

class _RoundResultData {
  final bool isCorrect;
  final String praise;
  final WordItem target;
  final int coinsDelta;
  final int coinsBefore;
  final int coinsAfter;
  final int streakBonus;
  final int stickerBonus;
  final bool doubleActive;
  final bool hintUsed;

  const _RoundResultData({
    required this.isCorrect,
    required this.praise,
    required this.target,
    required this.coinsDelta,
    required this.coinsBefore,
    required this.coinsAfter,
    required this.streakBonus,
    required this.stickerBonus,
    required this.doubleActive,
    required this.hintUsed,
  });
}

class ParaPopGameScreen extends StatefulWidget {
  final ParaPopLevel level;
  final String category;
  final PlayerProgress initialProgress;
  final Future<void> Function(PlayerProgress next) onProgressUpdated;
  final ValueChanged<String>? onWordMastered;

  const ParaPopGameScreen({
    super.key,
    required this.level,
    required this.category,
    required this.initialProgress,
    required this.onProgressUpdated,
    this.onWordMastered,
  });

  @override
  State<ParaPopGameScreen> createState() => _ParaPopGameScreenState();
}

class _ParaPopGameScreenState extends State<ParaPopGameScreen>
    with SingleTickerProviderStateMixin {
  final _rng = Random();
  final GlobalKey _scoreboardKey = GlobalKey();
  late final ConfettiController _confetti;
  late final Ticker _ticker;
  late final List<WordItem> _sessionWords;
  late final LevelConfig _cfg;

  late PlayerProgress _progress;
  int _roundIndex = 0;
  int _sessionNetCoins = 0;
  int _correctCount = 0;
  int _sessionStartRound = 0;
  int _streak = 0;

  late int _freeSlows;
  late int _freeHints;
  bool _slowActive = false;
  bool _hintActive = false;
  bool _hintWasFree = false;
  int _doubleRoundsLeft = 0;

  _GamePhase _phase = _GamePhase.announcing;
  _GamePhase _pausedFromPhase = _GamePhase.playing;
  List<_ActiveParachute> _parachutes = [];
  List<_ActiveParachute>? _pendingParachutes;
  bool _parachutesReleased = false;

  double _roundElapsedSec = 0;
  Duration? _lastTick;
  double? _wordTimeLeft;
  int? _activeLetterIdx;
  bool _isSpeaking = false;
  bool _isReadingFact = false;
  bool _roundEnded = false;
  bool _soundOn = true;
  bool _arenaShaking = false;
  int _activeRoundToken = 0;

  Size _arenaSize = const Size(380, 520);

  _CoinMathToast? _coinToast;
  _RoundResultData? _roundResult;
  final List<CoinFlightEvent> _coinFlights = [];
  final List<CoinDropEvent> _coinDrops = [];
  final List<OceanSplashEvent> _splashes = [];
  final List<_FloatingErrorNote> _floatingNotes = [];

  Timer? _toastTimer;
  Timer? _flashTimer;
  Timer? _announceFailsafeTimer;
  Timer? _autoAdvanceTimer;

  @override
  void initState() {
    super.initState();
    _cfg = kLevelConfigs[widget.level]!;
    _progress = widget.initialProgress;
    _soundOn = _progress.soundEnabled;
    ParaPopSpeechService.instance.soundEnabled = _soundOn;

    _sessionWords = getSessionWords(widget.level, widget.category);
    final savedRound = _progress.roundIndexByLevel[widget.level] ?? 0;
    _roundIndex = savedRound < _sessionWords.length ? savedRound : 0;
    _sessionStartRound = _roundIndex;

    final unlockedCount = _progress.unlockedStickers.length;
    _freeSlows = 2 + (unlockedCount >= 3 ? 1 : 0);
    _freeHints = 2 + (unlockedCount >= 6 ? 1 : 0);

    _confetti = ConfettiController(duration: const Duration(milliseconds: 950));
    _ticker = createTicker(_onTick)..start();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startRound(_roundIndex);
    });
  }

  @override
  void dispose() {
    _activeRoundToken += 1;
    _ticker.dispose();
    _confetti.dispose();
    _clearScheduledTimers();
    _toastTimer?.cancel();
    ParaPopSpeechService.instance.clearPrefetchQueue();
    ParaPopSpeechService.instance.stop();
    super.dispose();
  }

  void _clearScheduledTimers() {
    _flashTimer?.cancel();
    _flashTimer = null;
    _announceFailsafeTimer?.cancel();
    _announceFailsafeTimer = null;
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
  }

  WordItem get _currentTarget =>
      _sessionWords[_roundIndex.clamp(0, _sessionWords.length - 1)];

  ParaPopSkyZone get _skyZone {
    final ratio = _roundIndex / max(1, _sessionWords.length);
    if (ratio < 0.34) return ParaPopSkyZone.sunny;
    if (ratio < 0.67) return ParaPopSkyZone.sunset;
    return ParaPopSkyZone.starry;
  }

  String get _skyAsset => switch (_skyZone) {
        ParaPopSkyZone.sunny => 'assets/images/sky_sunny_bay.jpg',
        ParaPopSkyZone.sunset => 'assets/images/sky_sunset_cove.jpg',
        ParaPopSkyZone.starry => 'assets/images/sky_starry_lagoon.jpg',
      };

  ParaPopLevel? get _nextLevel => switch (widget.level) {
        ParaPopLevel.beginner => ParaPopLevel.intermediate,
        ParaPopLevel.intermediate => ParaPopLevel.expert,
        ParaPopLevel.expert => null,
      };

  double _randomWindSpeed([int? forcedDir]) {
    final dir = forcedDir ?? (_rng.nextBool() ? 1 : -1);
    final base = switch (widget.level) {
      ParaPopLevel.beginner => 6.0,
      ParaPopLevel.intermediate => 9.0,
      ParaPopLevel.expert => 11.5,
    };
    return dir * (base + _rng.nextDouble() * 5.0);
  }

  ({double minDxPct, double minDyPct, double edgeMin, double edgeMax}) _footprintPct() {
    final w = max(280.0, _arenaSize.width);
    final h = max(320.0, _arenaSize.height);
    final minDx = ((122.0 / w) * 100.0).clamp(24.0, 42.0);
    final minDy = ((168.0 / h) * 100.0).clamp(22.0, 38.0);
    final halfW = ((60.0 / w) * 100.0).clamp(10.0, 20.0);
    return (minDxPct: minDx, minDyPct: minDy, edgeMin: halfW, edgeMax: 100.0 - halfW);
  }

  List<_ActiveParachute> _buildScatteredParachutes(int idx, WordItem target) {
    final distractors = pickDistractors(
      target,
      _sessionWords,
      count: 3,
      strictCategory: widget.category,
      random: _rng,
    );
    final allFour = [target, ...distractors]..shuffle(_rng);
    final palettes = List<ParachutePalette>.from(kParachutePalettes)..shuffle(_rng);
    final fp = _footprintPct();
    final span = max(12.0, fp.edgeMax - fp.edgeMin);
    final slots = [
      fp.edgeMin + span * 0.06,
      fp.edgeMin + span * 0.36,
      fp.edgeMin + span * 0.66,
      fp.edgeMin + span * 0.94,
    ]..shuffle(_rng);

    // Start close above the arena so all four parachutes are visible within about a
    // second. Larger offsets made Beginner parachutes arrive one by one over ~9 seconds.
    final yStagger = [
      -4.0 - _rng.nextDouble() * 3.0,
      -10.0 - _rng.nextDouble() * 3.0,
      -16.0 - _rng.nextDouble() * 3.0,
      -22.0 - _rng.nextDouble() * 3.0,
    ]..shuffle(_rng);

    return List.generate(allFour.length, (i) {
      final item = allFour[i];
      final vx = _randomWindSpeed();
      return _ActiveParachute(
        id: 'p-$idx-$i-${item.id}',
        item: item,
        isTarget: item.id == target.id,
        palette: palettes[i % palettes.length],
        xPct: slots[i].clamp(fp.edgeMin, fp.edgeMax),
        yPct: yStagger[i],
        vx: vx,
        targetVx: vx,
        dirTimer: 0.9 + _rng.nextDouble() * 1.4,
        speedJitter: 0.92 + _rng.nextDouble() * 0.16,
        swayOffset: _rng.nextDouble() * pi * 2,
        swaySpeed: 1.7 + _rng.nextDouble() * 0.7,
      );
    });
  }

  void _releasePendingParachutes(int token) {
    if (!mounted || _activeRoundToken != token) return;
    if (_parachutesReleased) return;
    if (_phase == _GamePhase.paused || _phase == _GamePhase.levelComplete) return;
    final scattered = _pendingParachutes;
    if (scattered == null) return;

    _parachutesReleased = true;
    _announceFailsafeTimer?.cancel();
    _announceFailsafeTimer = null;

    setState(() {
      _parachutes = scattered;
      _lastTick = null;
      _phase = _GamePhase.playing;
    });

    _startFlashCountdown();
  }

  /// Counts the 3-second word flash down to zero. Called when parachutes are
  /// released and again on resume, because pausing cancels this timer and it
  /// would otherwise never restart (the word then stayed on screen forever).
  void _startFlashCountdown() {
    if (_cfg.wordDisplaySeconds != 3) return;
    if ((_wordTimeLeft ?? 0) <= 0) return;
    _flashTimer?.cancel();
    _flashTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || _phase != _GamePhase.playing) {
        timer.cancel();
        return;
      }
      final current = _wordTimeLeft ?? 0;
      if (current <= 0.1) {
        timer.cancel();
        setState(() => _wordTimeLeft = 0.0);
      } else {
        setState(() => _wordTimeLeft = double.parse((current - 0.1).toStringAsFixed(1)));
      }
    });
  }

  Future<bool> _triggerWordVoice(String word, {required bool spellLetters}) {
    final myToken = _activeRoundToken;
    return ParaPopSpeechService.instance
        .speakWordThenSpelling(
          word,
          spellLetters: spellLetters,
          onLetterIndex: (idx) {
            if (mounted && _activeRoundToken == myToken) {
              setState(() => _activeLetterIdx = idx);
            }
          },
          onSpeakingChange: (speaking) {
            if (mounted && _activeRoundToken == myToken) {
              setState(() => _isSpeaking = speaking);
            }
          },
        )
        .whenComplete(() {
          if (mounted && _phase == _GamePhase.announcing && !_parachutesReleased) {
            _releasePendingParachutes(myToken);
          }
        });
  }

  void _startRound(int idx) {
    _clearScheduledTimers();
    // Do NOT clear the prefetch queue here: that threw away the next round's audio
    // and forced a network wait on the child. Urgent prefetches are queued at the front.
    unawaited(ParaPopSpeechService.instance.stop());
    _activeRoundToken += 1;
    final myToken = _activeRoundToken;

    if (idx >= _sessionWords.length) {
      ParaPopSpeechService.instance.stop();
      ParaPopSpeechService.instance.playFanfare();
      _confetti.play();
      setState(() {
        _phase = _GamePhase.levelComplete;
        _parachutes = [];
        _roundResult = null;
      });
      return;
    }

    final target = _sessionWords[idx];
    final scattered = _buildScatteredParachutes(idx, target);

    _roundEnded = false;
    _parachutesReleased = false;
    _pendingParachutes = scattered;

    setState(() {
      _roundIndex = idx;
      _parachutes = [];
      _roundElapsedSec = 0;
      _lastTick = null;
      _slowActive = false;
      _hintActive = false;
      _hintWasFree = false;
      _roundResult = null;
      _isReadingFact = false;
      _activeLetterIdx = null;
      _wordTimeLeft = _cfg.wordDisplaySeconds?.toDouble();
      _splashes.clear();
      _phase = _GamePhase.announcing;
    });

    // Hard failsafe: even if network or audio stalls, parachutes ALWAYS drop so no screen ever gets stuck!
    _announceFailsafeTimer = Timer(const Duration(milliseconds: 6500), () {
      _releasePendingParachutes(myToken);
    });

    // Brief 90ms handoff after stopping previous round audio so there is ZERO clipped voice bleed
    Future<void>.delayed(const Duration(milliseconds: 90), () {
      if (!mounted || _activeRoundToken != myToken) return;
      unawaited(
        ParaPopSpeechService.instance
            .speakWordThenSpelling(
              target.word,
              spellLetters: true,
              onLetterIndex: (letterIdx) {
                if (mounted && _activeRoundToken == myToken) {
                  setState(() => _activeLetterIdx = letterIdx);
                }
              },
              onSpeakingChange: (speaking) {
                if (mounted && _activeRoundToken == myToken) {
                  setState(() => _isSpeaking = speaking);
                }
              },
            )
            .then((finishedCleanly) {
              if (!mounted || _activeRoundToken != myToken) return;
              if (_phase == _GamePhase.paused || _phase == _GamePhase.levelComplete) return;
              if (finishedCleanly || !_parachutesReleased) {
                _releasePendingParachutes(myToken);
              }
            }),
      );
    });

    // Prefetch order matters: the NEXT round's spelling is the most urgent job, so it
    // goes to the front of the queue and is ready before this round ends.
    if (idx + 1 < _sessionWords.length) {
      final nextWord = _sessionWords[idx + 1].word;
      ParaPopSpeechService.instance.prefetchWordSpelling(nextWord, urgent: true);
      ParaPopSpeechService.instance.prefetchWordOnly(nextWord, urgent: true);
    }
    // Then this round's extras (yields to high-priority speech).
    final roundPraise = kPraiseMessages[idx % kPraiseMessages.length];
    ParaPopSpeechService.instance.prefetchWordOnly(target.word);
    ParaPopSpeechService.instance.prefetchCelebrationAndFact(roundPraise, target.word, target.fact);
    for (final p in scattered) {
      if (!p.isTarget) {
        ParaPopSpeechService.instance.prefetchWrongTapMessage(p.item.word);
      }
    }
  }

  void _onTick(Duration elapsed) {
    if (_phase != _GamePhase.playing || _roundEnded) {
      _lastTick = elapsed;
      return;
    }
    final prev = _lastTick;
    _lastTick = elapsed;
    if (prev == null) return;

    final dt = ((elapsed - prev).inMicroseconds / 1e6).clamp(0.0, 0.05);
    final speedFactor = _slowActive ? 0.45 : 1.0;
    final baseRatePerSec = (102.0 / _cfg.dropDurationSec) * speedFactor;
    final fp = _footprintPct();

    _roundElapsedSec += dt;
    _ActiveParachute? missedTarget;
    final newSplashes = <OceanSplashEvent>[];

    // Step 1: Vertical fall + zig-zag wind drift
    for (final p in _parachutes) {
      if (p.status != _ParachuteStatus.falling) continue;

      p.yPct += baseRatePerSec * p.speedJitter * dt;
      p.dirTimer -= dt;
      if (p.dirTimer <= 0) {
        final flip = p.targetVx >= 0 ? -1 : 1;
        p.targetVx = _randomWindSpeed(flip);
        p.dirTimer = 1.0 + _rng.nextDouble() * 1.4;
      }
      p.vx += (p.targetVx - p.vx) * min(1.0, dt * 3.2);
      p.xPct += p.vx * speedFactor * dt;

      if (p.xPct < fp.edgeMin) {
        p.xPct = fp.edgeMin;
        p.targetVx = _randomWindSpeed(1).abs();
        p.vx = p.vx.abs() * 0.75;
        p.dirTimer = 1.0 + _rng.nextDouble() * 1.1;
      } else if (p.xPct > fp.edgeMax) {
        p.xPct = fp.edgeMax;
        p.targetVx = -_randomWindSpeed(1).abs();
        p.vx = -p.vx.abs() * 0.75;
        p.dirTimer = 1.0 + _rng.nextDouble() * 1.1;
      }

      if (p.yPct >= 96.0) {
        p.yPct = 98.0;
        p.status = _ParachuteStatus.splashed;
        newSplashes.add(
          OceanSplashEvent(
            id: 'splash-${p.id}-${DateTime.now().microsecondsSinceEpoch}',
            xFraction: p.xPct / 100.0,
            emoji: p.item.emoji,
            isMissedTarget: p.isTarget,
          ),
        );
        if (p.isTarget) {
          missedTarget = p;
        } else {
          ParaPopSpeechService.instance.playSplash();
        }
      }
    }

    // Step 2: 4-pass AABB collision solver so parachutes NEVER overlap!
    final canSeparateX = fp.edgeMax - fp.edgeMin >= fp.minDxPct + 2.0;
    for (int iter = 0; iter < 4; iter++) {
      for (int i = 0; i < _parachutes.length; i++) {
        final a = _parachutes[i];
        if (a.status != _ParachuteStatus.falling) continue;
        for (int j = i + 1; j < _parachutes.length; j++) {
          final b = _parachutes[j];
          if (b.status != _ParachuteStatus.falling) continue;
          final dx = b.xPct - a.xPct;
          final dy = b.yPct - a.yPct;
          final overlapX = fp.minDxPct - dx.abs();
          final overlapY = fp.minDyPct - dy.abs();
          if (overlapX > 0 && overlapY > 0) {
            if (canSeparateX && overlapX <= overlapY * 1.2) {
              final push = dx >= 0 ? 1.0 : -1.0;
              final halfPush = overlapX * 0.52;
              a.xPct = (a.xPct - push * halfPush).clamp(fp.edgeMin, fp.edgeMax);
              b.xPct = (b.xPct + push * halfPush).clamp(fp.edgeMin, fp.edgeMax);
              a.targetVx = -push * max(8.0, a.targetVx.abs());
              b.targetVx = push * max(8.0, b.targetVx.abs());
              a.vx = -push * max(6.0, a.vx.abs() * 0.8);
              b.vx = push * max(6.0, b.vx.abs() * 0.8);
            } else {
              final pushY = dy >= 0 ? 1.0 : -1.0;
              final halfPushY = overlapY * 0.52;
              a.yPct = min(94.0, a.yPct - pushY * halfPushY);
              b.yPct = min(94.0, b.yPct + pushY * halfPushY);
            }
          }
        }
      }
    }

    if (newSplashes.isNotEmpty) {
      _splashes.addAll(newSplashes);
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        final ids = newSplashes.map((s) => s.id).toSet();
        setState(() => _splashes.removeWhere((s) => ids.contains(s.id)));
      });
    }

    if (missedTarget != null) {
      _handleTargetSplashed(missedTarget);
    } else if (mounted) {
      setState(() {});
    }
  }

  Offset _scoreboardCenter() {
    final box = _scoreboardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      return box.localToGlobal(box.size.center(Offset.zero));
    }
    return Offset(MediaQuery.of(context).size.width - 110, 48);
  }

  void _triggerCoinFlight(Offset fromPos, int earned) {
    final event = CoinFlightEvent(
      id: DateTime.now().microsecondsSinceEpoch,
      start: fromPos,
      target: _scoreboardCenter(),
      count: earned.clamp(5, 10),
    );
    setState(() => _coinFlights.add(event));
    Future<void>.delayed(const Duration(milliseconds: 950), () {
      if (mounted) setState(() => _coinFlights.removeWhere((e) => e.id == event.id));
    });
  }

  void _triggerCoinDrop(int deducted) {
    if (deducted <= 0) return;
    final event = CoinDropEvent(
      id: DateTime.now().microsecondsSinceEpoch,
      start: _scoreboardCenter(),
      amount: deducted,
      count: (deducted / 2).ceil().clamp(4, 8),
    );
    setState(() => _coinDrops.add(event));
    Future<void>.delayed(const Duration(milliseconds: 1050), () {
      if (mounted) setState(() => _coinDrops.removeWhere((e) => e.id == event.id));
    });
  }

  void _triggerArenaShake() {
    setState(() => _arenaShaking = true);
    Future<void>.delayed(const Duration(milliseconds: 360), () {
      if (mounted) setState(() => _arenaShaking = false);
    });
  }

  void _showToast(
    int before,
    int delta,
    int after,
    int gameAfter,
    String reason, {
    required bool isNegative,
  }) {
    _toastTimer?.cancel();
    setState(() {
      _coinToast = _CoinMathToast(
        id: DateTime.now().millisecondsSinceEpoch,
        before: before,
        delta: delta,
        after: after,
        gameAfter: gameAfter,
        reason: reason,
        isNegative: isNegative,
      );
    });
    _toastTimer = Timer(const Duration(milliseconds: 2300), () {
      if (mounted) setState(() => _coinToast = null);
    });
  }

  ({int before, int after, int actualDelta}) _applyPenalty(int penaltyAmount, String reason) {
    final before = _progress.totalCoins;
    final after = max(0, before - penaltyAmount);
    final actualDeducted = before - after;
    final nextGame = _sessionNetCoins - actualDeducted;

    final nextProgress = _progress.copyWith(totalCoins: after);
    setState(() {
      _progress = nextProgress;
      _sessionNetCoins = nextGame;
    });
    widget.onProgressUpdated(nextProgress);
    if (actualDeducted > 0) {
      _triggerCoinDrop(actualDeducted);
    }
    _showToast(before, -actualDeducted, after, nextGame, reason, isNegative: true);
    return (before: before, after: after, actualDelta: -actualDeducted);
  }

  void _handleTargetSplashed(_ActiveParachute targetParachute) {
    if (_roundEnded) return;
    _roundEnded = true;
    final myToken = _activeRoundToken;
    _clearScheduledTimers();
    ParaPopSpeechService.instance.stop();
    ParaPopSpeechService.instance.playSplash();
    ParaPopSpeechService.instance.playErrorBoing();
    _triggerArenaShake();

    final res = _applyPenalty(_cfg.wrongPenalty, 'Splashed');

    setState(() {
      _streak = 0;
      _roundResult = _RoundResultData(
        isCorrect: false,
        praise: 'Oh no! It splashed!',
        target: targetParachute.item,
        coinsDelta: res.actualDelta,
        coinsBefore: res.before,
        coinsAfter: res.after,
        streakBonus: 0,
        stickerBonus: 0,
        doubleActive: false,
        hintUsed: false,
      );
      _phase = _GamePhase.roundResult;
    });

    unawaited(
      ParaPopSpeechService.instance.speakSplashMessage(targetParachute.item.word).then((completed) {
        if (!mounted || _activeRoundToken != myToken || _phase != _GamePhase.roundResult) return;
        if (!completed && ParaPopSpeechService.instance.isSpeechActive) return;
        _autoAdvanceTimer = Timer(const Duration(milliseconds: 950), () {
          if (mounted && _activeRoundToken == myToken) _startRound(_roundIndex + 1);
        });
      }),
    );
  }

  void _handleTapParachute(_ActiveParachute p, Offset globalTapPos) {
    if (_phase != _GamePhase.playing || _roundEnded || p.status != _ParachuteStatus.falling) return;

    if (p.isTarget) {
      _roundEnded = true;
      p.status = _ParachuteStatus.popped;
      final myToken = _activeRoundToken;
      _clearScheduledTimers();
      ParaPopSpeechService.instance.stop();
      ParaPopSpeechService.instance.playPopAndCoin();
      ParaPopSpeechService.instance.playFanfare();
      _confetti.play();

      final nextStreak = _streak + 1;
      if (nextStreak % 5 == 0) {
        _freeHints += 1;
      }
      final streakBonus = nextStreak >= 3 ? min(15, (nextStreak - 2) * 5) : 0;
      final stickerBonus = _progress.unlockedStickers.length;
      final isDouble = _doubleRoundsLeft > 0;
      // Only FREE Magic Hint halves reward; paid 15-coin Hint keeps full reward!
      final usedFreeHint = _hintActive && _hintWasFree;
      final rawReward = _cfg.baseCoins + streakBonus + stickerBonus;
      final afterHint = usedFreeHint ? max(1, rawReward ~/ 2) : rawReward;
      final earned = isDouble ? afterHint * 2 : afterHint;

      final before = _progress.totalCoins;
      final after = before + earned;
      final nextGame = _sessionNetCoins + earned;
      final isNewMastered = !_progress.masteredWords.contains(p.item.word);
      final nextMastered = Set<String>.from(_progress.masteredWords)..add(p.item.word);
      final nextRoundsMap = Map<ParaPopLevel, int>.from(_progress.roundIndexByLevel)
        ..[widget.level] = _roundIndex + 1;
      final nextProgress = _progress.copyWith(
        totalCoins: after,
        masteredWords: nextMastered,
        roundIndexByLevel: nextRoundsMap,
      );

      final praise = kPraiseMessages[_roundIndex % kPraiseMessages.length];
      _triggerCoinFlight(globalTapPos, earned);

      setState(() {
        _progress = nextProgress;
        _streak = nextStreak;
        _correctCount += 1;
        _sessionNetCoins = nextGame;
        if (_doubleRoundsLeft > 0) _doubleRoundsLeft -= 1;
        _roundResult = _RoundResultData(
          isCorrect: true,
          praise: praise,
          target: p.item,
          coinsDelta: earned,
          coinsBefore: before,
          coinsAfter: after,
          streakBonus: streakBonus,
          stickerBonus: stickerBonus,
          doubleActive: isDouble,
          hintUsed: usedFreeHint,
        );
        _phase = _GamePhase.roundResult;
      });
      widget.onProgressUpdated(nextProgress);
      if (isNewMastered) widget.onWordMastered?.call(p.item.word);
      _showToast(before, earned, after, nextGame, 'Won', isNegative: false);

      Future<void>.delayed(const Duration(milliseconds: 90), () {
        if (!mounted || _activeRoundToken != myToken) return;
        unawaited(
          ParaPopSpeechService.instance
              .speakCelebrationAndFact(
                praise,
                p.item.word,
                p.item.fact,
                onSpeakingChange: (speaking) {
                  if (mounted && _activeRoundToken == myToken) {
                    setState(() => _isReadingFact = speaking);
                  }
                },
              )
              .then((completed) {
                if (!mounted || _activeRoundToken != myToken || _phase != _GamePhase.roundResult) return;
                if (!completed && ParaPopSpeechService.instance.isSpeechActive) return;
                _autoAdvanceTimer = Timer(const Duration(milliseconds: 2800), () {
                  if (mounted && _activeRoundToken == myToken) _startRound(_roundIndex + 1);
                });
              }),
        );
      });
    } else {
      // Mark wrong immediately so rapid second tap cannot double-charge
      p.status = _ParachuteStatus.wrong;
      ParaPopSpeechService.instance.playErrorBoing();
      _triggerArenaShake();
      setState(() => _streak = 0);
      final res = _applyPenalty(_cfg.wrongPenalty, 'Wrong');
      ParaPopSpeechService.instance.speakWrongTap(p.item.word);

      final noteId = 'err-${DateTime.now().microsecondsSinceEpoch}';
      final note = _FloatingErrorNote(
        id: noteId,
        pos: globalTapPos,
        text: 'Oops! That\'s ${p.item.word} (${res.actualDelta} 🪙)',
      );
      setState(() => _floatingNotes.add(note));
      Future<void>.delayed(const Duration(milliseconds: 1100), () {
        if (mounted) setState(() => _floatingNotes.removeWhere((n) => n.id == noteId));
      });
    }
  }

  void _activateSlow() {
    if (_slowActive || _phase != _GamePhase.playing) return;
    if (_freeSlows > 0) {
      ParaPopSpeechService.instance.playClick();
      setState(() {
        _freeSlows -= 1;
        _slowActive = true;
      });
      return;
    }
    if (_progress.totalCoins < 15) {
      ParaPopSpeechService.instance.playErrorBoing();
      return;
    }
    ParaPopSpeechService.instance.playClick();
    _applyPenalty(15, 'Slow');
    setState(() => _slowActive = true);
  }

  void _activateHint() {
    if (_hintActive || _phase != _GamePhase.playing) return;
    if (_freeHints > 0) {
      ParaPopSpeechService.instance.playClick();
      setState(() {
        _freeHints -= 1;
        _hintActive = true;
        _hintWasFree = true;
      });
      return;
    }
    if (_progress.totalCoins < 15) {
      ParaPopSpeechService.instance.playErrorBoing();
      return;
    }
    ParaPopSpeechService.instance.playClick();
    _applyPenalty(15, 'Hint');
    setState(() {
      _hintActive = true;
      _hintWasFree = false;
    });
  }

  void _activateDoubleGold() {
    if ((_phase != _GamePhase.playing && _phase != _GamePhase.announcing) || _doubleRoundsLeft > 0) return;
    if (_progress.totalCoins < 25) {
      ParaPopSpeechService.instance.playErrorBoing();
      return;
    }
    ParaPopSpeechService.instance.playClick();
    _applyPenalty(25, '2x Gold');
    setState(() => _doubleRoundsLeft = 3);
  }

  void _toggleSound() {
    final next = !_soundOn;
    ParaPopSpeechService.instance.soundEnabled = next;
    if (!next) {
      ParaPopSpeechService.instance.stop();
    } else {
      ParaPopSpeechService.instance.playClick();
    }
    final updated = _progress.copyWith(soundEnabled: next);
    setState(() {
      _soundOn = next;
      _progress = updated;
    });
    widget.onProgressUpdated(updated);
  }

  /// Share of this session's rounds that were won (a resumed session counts only the rounds played in it).
  int _accuracyPct() {
    final rounds = _sessionWords.length - _sessionStartRound;
    if (rounds <= 0) return 0;
    return ((_correctCount * 100) / rounds).round();
  }

  void _togglePause() {
    ParaPopSpeechService.instance.playClick();
    if (_phase == _GamePhase.paused) {
      if (_pausedFromPhase == _GamePhase.announcing && _parachutes.isEmpty) {
        _startRound(_roundIndex);
      } else {
        setState(() {
          _lastTick = null;
          _phase = _GamePhase.playing;
        });
        if (_parachutesReleased) _startFlashCountdown();
      }
    } else if (_phase == _GamePhase.playing || _phase == _GamePhase.announcing) {
      _pausedFromPhase = _phase;
      _clearScheduledTimers();
      ParaPopSpeechService.instance.stop();
      setState(() => _phase = _GamePhase.paused);
    }
  }

  @override
  Widget build(BuildContext context) {
    final toast = _coinToast;
    final isDeducting = toast != null && toast.isNegative && toast.delta != 0;
    final isWinning = toast != null && !toast.isNegative && toast.delta > 0;

    return Scaffold(
      backgroundColor: const Color(0xFF0284C7),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: _arenaShaking
            ? Matrix4.translationValues(6, 0, 0)
            : Matrix4.identity(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full-Screen Dynamic 3-Zone Storybook Sky Backdrop (edge-to-edge cover!)
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 650),
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  fit: StackFit.expand,
                  children: [
                    ...previousChildren,
                    if (currentChild != null) currentChild,
                  ],
                ),
                child: SizedBox.expand(
                  key: ValueKey(_skyAsset),
                  child: ParaPopAssetImage(
                    assetPath: _skyAsset,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),

            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Top HUD Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
                    child: Row(
                      children: [
                        _hudCircleBtn(
                          icon: Icons.arrow_back_rounded,
                          onTap: () {
                            ParaPopSpeechService.instance.stop();
                            ParaPopSpeechService.instance.playClick();
                            Navigator.of(context).pop();
                          },
                        ),
                        const SizedBox(width: 6),
                        _hudCircleBtn(
                          icon: _phase == _GamePhase.paused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          onTap: _togglePause,
                        ),
                        if (_streak >= 2) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFF97316), Color(0xFFE11D48)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '🔥 $_streak',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        // Unified Side-by-Side [ Game | Total ] Coin Scoreboard
                        AnimatedContainer(
                          key: _scoreboardKey,
                          duration: const Duration(milliseconds: 160),
                          transform: isDeducting
                              ? Matrix4.translationValues(0, 2, 0)
                              : Matrix4.identity(),
                          decoration: BoxDecoration(
                            color: isDeducting
                                ? const Color(0xFFE11D48)
                                : isWinning
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFFBBF24),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDeducting
                                  ? const Color(0xFF881337)
                                  : isWinning
                                      ? const Color(0xFF047857)
                                      : const Color(0xFFB45309),
                              width: 2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                decoration: BoxDecoration(
                                  color: isDeducting || isWinning
                                      ? Colors.black.withAlpha(30)
                                      : _sessionNetCoins > 0
                                          ? const Color(0xFF10B981)
                                          : _sessionNetCoins < 0
                                              ? const Color(0xFFE11D48)
                                              : Colors.white.withAlpha(225),
                                  borderRadius: const BorderRadius.horizontal(
                                    left: Radius.circular(14),
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'GAME',
                                      style: TextStyle(
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                        color: (isDeducting || isWinning || _sessionNetCoins != 0)
                                            ? Colors.white
                                            : const Color(0xFF475569),
                                      ),
                                    ),
                                    Text(
                                      _sessionNetCoins > 0
                                          ? '+$_sessionNetCoins'
                                          : '$_sessionNetCoins',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        height: 1.05,
                                        color: (isDeducting || isWinning || _sessionNetCoins != 0)
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                child: Row(
                                  children: [
                                    const Text('🪙', style: TextStyle(fontSize: 16)),
                                    const SizedBox(width: 4),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'TOTAL',
                                          style: TextStyle(
                                            fontSize: 8,
                                            fontWeight: FontWeight.w900,
                                            color: isDeducting || isWinning
                                                ? Colors.white
                                                : const Color(0xFF78350F),
                                          ),
                                        ),
                                        Text(
                                          '${_progress.totalCoins}',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w900,
                                            height: 1.05,
                                            color: isDeducting || isWinning
                                                ? Colors.white
                                                : const Color(0xFF451A03),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        _hudCircleBtn(
                          icon: _soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                          onTap: _toggleSound,
                        ),
                      ],
                    ),
                  ),

                  // Compact Round + Power-Ups Strip
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A).withAlpha(88),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white.withAlpha(90)),
                              ),
                              child: Text(
                                '${_cfg.title} · #${min(_roundIndex + 1, _sessionWords.length)}/${_sessionWords.length}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                        _powerChip(
                          label: _slowActive
                              ? 'Slow ON'
                              : _freeSlows > 0
                                  ? '💨 $_freeSlows'
                                  : '💨 15🪙',
                          active: _slowActive,
                          onTap: _activateSlow,
                        ),
                        const SizedBox(width: 5),
                        _powerChip(
                          label: _hintActive
                              ? 'Hint ON'
                              : _freeHints > 0
                                  ? '💡 $_freeHints'
                                  : '💡 15🪙',
                          active: _hintActive,
                          onTap: _activateHint,
                        ),
                        const SizedBox(width: 5),
                        _powerChip(
                          label: _doubleRoundsLeft > 0 ? '✨ 2x($_doubleRoundsLeft)' : '✨ 25🪙',
                          active: _doubleRoundsLeft > 0,
                          onTap: _activateDoubleGold,
                        ),
                      ],
                    ),
                  ),

                  // Main Sky Play Area (strictly clipped below HUD + Ocean Waves integrated at bottom!)
                  Expanded(
                    child: ClipRect(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          _arenaSize = Size(constraints.maxWidth, constraints.maxHeight);
                          final w = constraints.maxWidth;
                          final h = constraints.maxHeight;
                          return Stack(
                            clipBehavior: Clip.hardEdge,
                            children: [
                              for (final p in _parachutes)
                                if (p.status != _ParachuteStatus.splashed && p.yPct >= -18.0)
                                  Positioned(
                                    key: ValueKey(p.id),
                                    left: (p.xPct / 100.0) * w - 62,
                                    top: (p.yPct / 100.0) * (h - 54) - 86,
                                    child: Opacity(
                                      opacity: p.yPct < 0
                                          ? ((p.yPct + 18.0) / 18.0).clamp(0.0, 1.0)
                                          : 1.0,
                                      child: Builder(
                                        builder: (pCtx) {
                                          final windTilt = (-p.vx * 0.015).clamp(-0.30, 0.30);
                                          final pendulum = sin(_roundElapsedSec * p.swaySpeed + p.swayOffset) *
                                              (_slowActive ? 0.06 : 0.11);
                                          return ParachuteWidget(
                                            item: p.item,
                                            palette: p.palette,
                                            swayAngle: windTilt + pendulum,
                                            isHinted: _hintActive && p.isTarget && p.status == _ParachuteStatus.falling,
                                            isShaking: p.status == _ParachuteStatus.wrong,
                                            isPopped: p.status == _ParachuteStatus.popped,
                                            onTap: () {
                                              final box = pCtx.findRenderObject() as RenderBox?;
                                              final pos = box != null
                                                  ? box.localToGlobal(box.size.center(Offset.zero))
                                                  : Offset(w / 2, h / 2);
                                              _handleTapParachute(p, pos);
                                            },
                                          );
                                        },
                                      ),
                                    ),
                                  ),

                              // Animated 2-Layer Ocean Waves + Water Splashes anchored to bottom of sky
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: OceanWavesWidget(splashes: _splashes, skyZone: _skyZone),
                              ),

                              // Exact "Listen Carefully!" Owl Announcing Card
                              if (_phase == _GamePhase.announcing)
                                Center(
                                  child: IgnorePointer(
                                    child: Container(
                                      margin: const EdgeInsets.fromLTRB(20, 0, 20, 48),
                                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withAlpha(246),
                                        borderRadius: BorderRadius.circular(28),
                                        border: Border.all(color: const Color(0xFFFCD34D), width: 3.5),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF0369A1).withAlpha(85),
                                            blurRadius: 24,
                                            offset: const Offset(0, 10),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 58,
                                            height: 58,
                                            padding: const EdgeInsets.all(5),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white,
                                              border: Border.all(color: const Color(0xFFFBBF24), width: 3),
                                            ),
                                            child: const ParaPopAssetImage(
                                              assetPath: kOwlLogoAsset,
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          const Flexible(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Listen Carefully!',
                                                  style: TextStyle(
                                                    fontSize: 20,
                                                    fontWeight: FontWeight.w900,
                                                    color: Color(0xFF0F172A),
                                                  ),
                                                ),
                                                SizedBox(height: 2),
                                                Text(
                                                  'Hearing the word & spelling — parachutes drop next!',
                                                  style: TextStyle(
                                                    fontSize: 12,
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
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),

                  // Bottom Word Prompt Dock nestled seamlessly over deep ocean water
                  if (_phase != _GamePhase.levelComplete)
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: switch (_skyZone) {
                            ParaPopSkyZone.sunny => const [Color(0xFF0369A1), Color(0xFF0C4A6E)],
                            ParaPopSkyZone.sunset => const [Color(0xFF1E3A8A), Color(0xFF172554)],
                            ParaPopSkyZone.starry => const [Color(0xFF0F172A), Color(0xFF020617)],
                          },
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Center(
                          child: WordPromptDock(
                            word: _currentTarget.word,
                            category: _currentTarget.category,
                            level: widget.level,
                            wordTimeLeft: _wordTimeLeft,
                            activeLetterIdx: _activeLetterIdx,
                            isSpeaking: _isSpeaking,
                            onRepeatSpell: () => unawaited(_triggerWordVoice(_currentTarget.word, spellLetters: true)),
                            onRepeatWordOnly: () => unawaited(_triggerWordVoice(_currentTarget.word, spellLetters: false)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Floating Error Callouts on Wrong Tap
            for (final note in _floatingNotes)
              Positioned(
                left: (note.pos.dx - 95).clamp(12.0, max(12.0, MediaQuery.of(context).size.width - 220)),
                top: max(84.0, note.pos.dy - 46),
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE11D48),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(70),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      note.text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),

            // Flying Gold Coins & Falling −X 🪙 Drop Animations
            CoinAnimationsOverlay(flights: _coinFlights, drops: _coinDrops),

            // Centered Viewport-Safe Live Coin Math Banner (positioned cleanly below Top HUD + Power-Ups)
            if (toast != null && toast.delta != 0)
              Positioned(
                top: MediaQuery.of(context).padding.top + 102,
                left: 12,
                right: 12,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: toast.isNegative
                            ? const Color(0xFFE11D48)
                            : const Color(0xFF059669),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(65),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        '${toast.reason} ${toast.delta > 0 ? "+${toast.delta}" : "−${toast.delta.abs()}"} 🪙  ·  '
                        'Game: ${toast.gameAfter > 0 ? "+${toast.gameAfter}" : "${toast.gameAfter}"}  ·  '
                        'Total: ${toast.before} ${toast.delta > 0 ? "+ ${toast.delta}" : "− ${toast.delta.abs()}"} = ${toast.after}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Confetti Burst
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confetti,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
              ),
            ),

            if (_phase == _GamePhase.roundResult && _roundResult != null) _buildRoundResultOverlay(_roundResult!),
            if (_phase == _GamePhase.paused) _buildPauseOverlay(),
            if (_phase == _GamePhase.levelComplete) _buildLevelCompleteOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _hudCircleBtn({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(242),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFBAE6FD), width: 1.5),
        ),
        child: Icon(icon, color: const Color(0xFF0F172A), size: 22),
      ),
    );
  }

  Widget _powerChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFF59E0B) : Colors.white.withAlpha(238),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? const Color(0xFFB45309) : const Color(0xFFBAE6FD),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: active ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
      ),
    );
  }

  Widget _buildRoundResultOverlay(_RoundResultData res) {
    return Container(
      color: const Color(0xFF0F172A).withAlpha(110),
      padding: const EdgeInsets.all(18),
      alignment: Alignment.center,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: res.isCorrect
                ? const [Colors.white, Color(0xFFFFFBEB), Color(0xFFFEF3C7)]
                : const [Colors.white, Color(0xFFF0F9FF)],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: res.isCorrect ? const Color(0xFFFBBF24) : const Color(0xFFFDA4AF),
            width: 4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(90),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFFCD34D), width: 3),
                    ),
                    child: const ParaPopAssetImage(assetPath: kOwlLogoAsset, fit: BoxFit.contain),
                  ),
                  const SizedBox(width: 12),
                  ObjectArtwork(item: res.target, size: 84),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                res.praise,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  color: res.isCorrect ? const Color(0xFF047857) : const Color(0xFFE11D48),
                ),
              ),
              Text(
                res.target.word,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.5,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFCD34D), width: 2),
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Text(
                      '🪙 ${res.coinsDelta >= 0 ? "+${res.coinsDelta}" : "−${res.coinsDelta.abs()}"} Gold Coins',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: res.coinsDelta >= 0 ? const Color(0xFF047857) : const Color(0xFFE11D48),
                      ),
                    ),
                    Text(
                      '| ${res.coinsBefore} ${res.coinsDelta >= 0 ? "+ ${res.coinsDelta}" : "− ${res.coinsDelta.abs()}"} = ${res.coinsAfter} Total',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'This Game: ${_sessionNetCoins > 0 ? "+$_sessionNetCoins" : "$_sessionNetCoins"} 🪙 · Total Collected: ${_progress.totalCoins} 🪙',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFBAE6FD), width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Fun Fact',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF075985),
                              ),
                            ),
                            if (_isReadingFact) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.graphic_eq_rounded, size: 16, color: Color(0xFF059669)),
                            ],
                          ],
                        ),
                        InkWell(
                          onTap: () {
                            _clearScheduledTimers();
                            unawaited(
                              ParaPopSpeechService.instance.speakCelebrationAndFact(
                                '',
                                '',
                                res.target.fact,
                                onSpeakingChange: (s) {
                                  if (mounted) setState(() => _isReadingFact = s);
                                },
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.volume_up_rounded, size: 14, color: Color(0xFF0369A1)),
                                SizedBox(width: 4),
                                Text(
                                  'Read Again',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0369A1),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      res.target.fact,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    ParaPopSpeechService.instance.playClick();
                    _startRound(_roundIndex + 1);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text(
                    'Next Parachutes →',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return Container(
      color: const Color(0xFF0F172A).withAlpha(140),
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF7DD3FC), width: 3.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Game Paused',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              '${_cfg.title} · Round ${_roundIndex + 1} of ${_sessionWords.length}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _togglePause,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Resume Playing', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () {
                ParaPopSpeechService.instance.playClick();
                final nextRounds = Map<ParaPopLevel, int>.from(_progress.roundIndexByLevel)
                  ..[widget.level] = 0;
                final updated = _progress.copyWith(roundIndexByLevel: nextRounds);
                setState(() {
                  _progress = updated;
                  _sessionNetCoins = 0;
                  _correctCount = 0;
                  _streak = 0;
                });
                widget.onProgressUpdated(updated);
                _startRound(0);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFEF3C7),
                foregroundColor: const Color(0xFF78350F),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Reset & Restart From Round 1', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () {
                ParaPopSpeechService.instance.stop();
                Navigator.of(context).pop();
              },
              child: const Text('Back to Home', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelCompleteOverlay() {
    final nextLvl = _nextLevel;
    return Container(
      color: const Color(0xFF0F172A).withAlpha(145),
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFFBBF24), width: 4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: SizedBox(
                width: 82,
                height: 82,
                child: ParaPopAssetImage(assetPath: kOwlLogoAsset, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${_cfg.title} Level Mastered!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Accuracy: ${_accuracyPct()}%  ·  Popped: $_correctCount  ·  Game: ${_sessionNetCoins > 0 ? "+$_sessionNetCoins" : "$_sessionNetCoins"}  ·  Total: ${_progress.totalCoins} 🪙',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 18),
            if (nextLvl != null) ...[
              ElevatedButton(
                onPressed: () {
                  ParaPopSpeechService.instance.playClick();
                  Navigator.of(context).pop(nextLvl);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: Text(
                  'Play ${kLevelConfigs[nextLvl]!.title} Level →',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 10),
            ],
            ElevatedButton(
              onPressed: () {
                ParaPopSpeechService.instance.playClick();
                setState(() {
                  _sessionNetCoins = 0;
                  _correctCount = 0;
                  _streak = 0;
                });
                _startRound(0);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B),
                foregroundColor: const Color(0xFF451A03),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              child: const Text('Play Again', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to Home', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
