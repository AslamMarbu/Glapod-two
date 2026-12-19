import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/balloon_entity.dart';
import '../models/difficulty_level.dart';
import '../models/level_config.dart';
import '../models/word_item.dart';
import '../services/sound_engine.dart';

/// 60fps Balloon physics, smart anti-congestion spawning, hit-testing,
/// particle burst confetti, and floating score popup simulation engine.
/// Directly ported 1-to-1 from BalloonCanvas.tsx.
class BalloonSimulation {
  static const String _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  final math.Random _rng = math.Random();

  final List<BalloonEntity> balloons = [];
  final List<PopParticle> particles = [];
  final List<FloatingTextPopup> floatingTexts = [];

  int _nextId = 1;
  double _spawnTimer = 0.0;
  double elapsed = 0.0;
  double width = 380.0;
  double height = 540.0;
  double missFlashAlpha = 0.0;
  double _hitstopTimer = 0.0;
  int _lastWordKey = -1;
  int _lastAutoPopKey = -1;

  void updateViewport(Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    width = size.width;
    height = size.height;
  }

  String _pickDistractorLetter(String word, String needed) {
    final nonWord = <String>[];
    final fallback = <String>[];
    for (int i = 0; i < _alphabet.length; i++) {
      final ch = _alphabet[i];
      if (!word.contains(ch)) nonWord.add(ch);
      if (ch != needed) fallback.add(ch);
    }
    final pool = nonWord.isNotEmpty ? nonWord : fallback;
    return pool[_rng.nextInt(pool.length)];
  }

  void spawnBalloon(
    String letter,
    LevelConfig cfg, {
    double? initialY,
    int? forcedLane,
  }) {
    final double w = width;
    final double h = height;

    final double rx = (w * 0.082).clamp(25.0, 34.0);
    final double ry = rx * 1.18;

    final int laneCount = math.max(4, (w / (rx * 2.35)).floor());
    final double margin = rx + 14.0;
    final double usableW = math.max(40.0, w - margin * 2.0);

    int chosenLane = forcedLane ?? 0;
    if (forcedLane == null) {
      double bestScore = double.negativeInfinity;
      final lanes = List<int>.generate(laneCount, (i) => i)..shuffle(_rng);
      for (final lane in lanes) {
        final double laneX = margin +
            (laneCount == 1
                ? usableW / 2.0
                : (lane / (laneCount - 1)) * usableW);
        double minDistTop = double.infinity;
        for (final b in balloons) {
          if ((b.baseX - laneX).abs() < rx * 1.9 && b.y < h * 0.45) {
            minDistTop = math.min(minDistTop, b.y);
          }
        }
        final double score = minDistTop.isInfinite
            ? 10000.0 + _rng.nextDouble() * 500.0
            : minDistTop;
        if (score > bestScore) {
          bestScore = score;
          chosenLane = lane;
        }
      }
    }

    final double laneX = margin +
        (laneCount == 1
            ? usableW / 2.0
            : (chosenLane / (laneCount - 1)) * usableW) +
        (_rng.nextDouble() - 0.5) * 14.0;

    final double clampedX = laneX.clamp(margin, math.max(margin, w - margin));
    final double baseSpeed = h * cfg.fallSpeedRatio;
    final double speed = baseSpeed * (0.9 + _rng.nextDouble() * 0.22);

    balloons.add(
      BalloonEntity(
        id: _nextId++,
        letter: letter,
        x: clampedX,
        baseX: clampedX,
        y: initialY ?? (-ry - 16.0),
        rx: rx,
        ry: ry,
        speed: speed,
        swayAmp: 6.0 + _rng.nextDouble() * 8.0,
        swayFreq: 1.4 + _rng.nextDouble() * 1.0,
        phase: _rng.nextDouble() * math.pi * 2.0,
        palette: kBalloonPalettes[_rng.nextInt(kBalloonPalettes.length)],
        spawnScale: 0.35,
      ),
    );
  }

  /// Seeds a fresh wave of 4 balloons whenever a new word begins.
  void ensureWordSeeded(int wordInstanceKey, String word, LevelConfig cfg) {
    if (_lastWordKey == wordInstanceKey) return;
    _lastWordKey = wordInstanceKey;

    balloons.clear();
    _spawnTimer = 0.2;

    if (word.isEmpty) return;
    final String firstLetter = word[0];
    final String secondLetter =
        word.length > 1 ? word[1] : _pickDistractorLetter(word, firstLetter);
    final String distractor1 = _pickDistractorLetter(word, firstLetter);
    final String distractor2 = _pickDistractorLetter(word, firstLetter);

    final initialLetters = [firstLetter, distractor1, secondLetter, distractor2]
      ..shuffle(_rng);

    final int laneCount = math.max(4, (width / 72.0).floor());
    final lanes = List<int>.generate(laneCount, (i) => i)..shuffle(_rng);

    for (int idx = 0; idx < initialLetters.length; idx++) {
      final ltr = initialLetters[idx];
      final double startY = ltr == firstLetter ? 26.0 : -20.0 - idx * 54.0;
      spawnBalloon(
        ltr,
        cfg,
        initialY: startY,
        forcedLane: lanes[idx % lanes.length],
      );
    }
  }

  /// Guarantees the currently needed letter is immediately scrolling in view.
  void ensureNeededLetterVisible(
    String word,
    int targetIndex,
    LevelConfig cfg,
  ) {
    if (targetIndex < 0 || targetIndex >= word.length) return;
    final String neededLetter = word[targetIndex];
    final bool hasVisibleNeeded = balloons.any(
      (b) => b.letter == neededLetter && b.y >= -10.0 && b.y < height * 0.78,
    );
    if (!hasVisibleNeeded) {
      spawnBalloon(neededLetter, cfg, initialY: 24.0);
    }
  }

  /// Triggers the matching balloon pop burst when a letter timer expires.
  void handleAutoPopEvent(AutoPopEvent? event) {
    if (event == null || event.key == _lastAutoPopKey) return;
    _lastAutoPopKey = event.key;

    int matchIdx = balloons.indexWhere(
      (b) => b.letter == event.letter && b.y >= 0 && b.y <= height,
    );
    if (matchIdx == -1) {
      matchIdx = balloons.indexWhere((b) => b.letter == event.letter);
    }

    if (matchIdx != -1) {
      final targetBalloon = balloons.removeAt(matchIdx);
      spawnPopBurst(
        targetBalloon.x,
        math.max(48.0, targetBalloon.y),
        targetBalloon.palette,
        '-${event.penaltyPoints} pts',
        textColor: const Color(0xFFF87171),
      );
    } else {
      spawnPopBurst(
        width / 2.0,
        height * 0.3,
        kBalloonPalettes[0],
        '-${event.penaltyPoints} pts',
        textColor: const Color(0xFFF87171),
      );
    }
    missFlashAlpha = 0.28;
  }

  void spawnPopBurst(
    double x,
    double y,
    BalloonPalette palette,
    String pointsText, {
    Color textColor = const Color(0xFFFDE047),
  }) {
    const shapes = [ParticleShape.shard, ParticleShape.dot, ParticleShape.star];
    for (int i = 0; i < 16; i++) {
      final double angle =
          (math.pi * 2.0 * i) / 16.0 + (_rng.nextDouble() - 0.5) * 0.35;
      final double speed = 110.0 + _rng.nextDouble() * 190.0;
      particles.add(
        PopParticle(
          x: x,
          y: y,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed - 65.0,
          size: 4.0 + _rng.nextDouble() * 5.0,
          color: i % 4 == 0 ? Colors.white : palette.confetti,
          maxLife: 0.45 + _rng.nextDouble() * 0.25,
          rotation: _rng.nextDouble() * math.pi * 2.0,
          vRot: (_rng.nextDouble() - 0.5) * 14.0,
          shape: shapes[i % shapes.length],
        ),
      );
    }

    floatingTexts.add(
      FloatingTextPopup(
        x: x,
        y: y - 12.0,
        text: pointsText,
        color: textColor,
      ),
    );
  }

  /// Advances physics by [rawDt] seconds (clamped to <= 50ms for stability).
  void step({
    required double rawDt,
    required WordItem currentWord,
    required int targetIndex,
    required LevelConfig cfg,
    required bool paused,
    required PopSpellSoundEngine soundEngine,
    required void Function(String missedLetter) onTargetMissed,
  }) {
    if (paused) return;
    final double dt = rawDt.clamp(0.0, 0.05);

    if (_hitstopTimer > 0) {
      _hitstopTimer = math.max(0.0, _hitstopTimer - dt);
    } else {
      elapsed += dt;
      if (missFlashAlpha > 0) {
        missFlashAlpha = math.max(0.0, missFlashAlpha - dt * 1.4);
      }

      final bool isWordDone = targetIndex >= currentWord.word.length;
      final String neededLetter =
          isWordDone ? '' : currentWord.word[targetIndex];

      // 1. Update falling balloons
      final List<BalloonEntity> surviving = [];
      final List<String> toRespawn = [];
      bool triggeredMissThisFrame = false;

      for (final b in balloons) {
        b.y += b.speed * dt;
        b.spawnScale = math.min(1.0, b.spawnScale + dt * 4.5);
        if (b.wobbleTimer > 0) {
          b.wobbleTimer = math.max(0.0, b.wobbleTimer - dt);
        }
        if (b.wrongFlash > 0) {
          b.wrongFlash = math.max(0.0, b.wrongFlash - dt * 3.0);
        }

        final double wobbleOffset =
            b.wobbleTimer > 0 ? math.sin(b.wobbleTimer * 48.0) * 7.0 : 0.0;
        b.x = b.baseX +
            math.sin(elapsed * b.swayFreq + b.phase) * b.swayAmp +
            wobbleOffset;

        if (b.y - b.ry > height + 12.0) {
          if (!isWordDone &&
              neededLetter.isNotEmpty &&
              b.letter == neededLetter &&
              !triggeredMissThisFrame) {
            final bool anotherNeededVisible = balloons.any(
              (other) =>
                  other.id != b.id &&
                  other.letter == neededLetter &&
                  other.y - other.ry < height * 0.92,
            );
            if (!anotherNeededVisible) {
              triggeredMissThisFrame = true;
              missFlashAlpha = 0.42;
              soundEngine.playMissLife();
              soundEngine.triggerHaptic(HapticType.miss);
              onTargetMissed(neededLetter);
              toRespawn.add(neededLetter);
            }
          }
          continue;
        }
        surviving.add(b);
      }

      balloons
        ..clear()
        ..addAll(surviving);

      for (final ltr in toRespawn) {
        final double rx = (width * 0.082).clamp(25.0, 34.0);
        final double ry = rx * 1.18;
        spawnBalloon(ltr, cfg, initialY: -ry - 10.0);
      }

      // 2. Smart spawning (always guarantee neededLetter is scrolling in view)
      if (!isWordDone && neededLetter.isNotEmpty) {
        _spawnTimer -= dt;

        final bool hasNeededOnScreen = balloons.any(
          (b) =>
              b.letter == neededLetter && b.y >= -b.ry && b.y < height * 0.86,
        );

        if (!hasNeededOnScreen) {
          spawnBalloon(neededLetter, cfg, initialY: 20.0);
          _spawnTimer = cfg.spawnIntervalSec * 0.65;
        } else if (_spawnTimer <= 0 && balloons.length < cfg.maxBalloons) {
          _spawnTimer =
              cfg.spawnIntervalSec * (0.85 + _rng.nextDouble() * 0.30);

          final remainingLetters = currentWord.word
              .substring(targetIndex + 1)
              .split('')
              .where((ltr) => !balloons.any((b) => b.letter == ltr))
              .toList();

          if (remainingLetters.isNotEmpty &&
              _rng.nextDouble() > cfg.distractorChance) {
            spawnBalloon(remainingLetters.first, cfg);
          } else {
            spawnBalloon(
              _pickDistractorLetter(currentWord.word, neededLetter),
              cfg,
            );
          }
        }
      }
    }

    // 3. Update pop particles
    for (int i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.life += dt;
      if (p.life >= p.maxLife) {
        particles.removeAt(i);
        continue;
      }
      p.vy += 320.0 * dt; // soft gravity
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.rotation += p.vRot * dt;
      p.alpha = (1.0 - p.life / p.maxLife).clamp(0.0, 1.0);
    }

    // 4. Update floating score popups
    for (int i = floatingTexts.length - 1; i >= 0; i--) {
      final ft = floatingTexts[i];
      ft.life += dt;
      if (ft.life >= 0.75) {
        floatingTexts.removeAt(i);
        continue;
      }
      ft.y -= 44.0 * dt;
      ft.alpha = (1.0 - ft.life / 0.75).clamp(0.0, 1.0);
    }
  }

  /// Processes a tap at local canvas coordinates with generous kid-friendly hitboxes.
  void handleTap({
    required Offset localPosition,
    required WordItem currentWord,
    required int targetIndex,
    required LevelConfig cfg,
    required bool paused,
    required PopSpellSoundEngine soundEngine,
    required void Function(String letter, int index) onCorrectLetter,
    required void Function(String tappedLetter) onWrongTap,
  }) {
    if (paused || targetIndex >= currentWord.word.length) return;

    final double px = localPosition.dx;
    final double py = localPosition.dy;
    final String neededLetter = currentWord.word[targetIndex];

    // Top-most balloon first (reverse order)
    for (int i = balloons.length - 1; i >= 0; i--) {
      final b = balloons[i];
      final double dx = (px - b.x) / (b.rx * 1.24);
      final double dy = (py - b.y) / (b.ry * 1.20);
      if (dx * dx + dy * dy <= 1.0) {
        if (b.letter == neededLetter) {
          balloons.removeAt(i);
          _hitstopTimer = 0.032; // crisp 32ms tactile impact freeze
          spawnPopBurst(b.x, b.y, b.palette, '+${cfg.pointsPerLetter}');
          soundEngine.speakLetter(b.letter);
          soundEngine.triggerHaptic(HapticType.pop);
          onCorrectLetter(b.letter, targetIndex);
        } else {
          b.wobbleTimer = 0.32;
          b.wrongFlash = 0.9;
          floatingTexts.add(
            FloatingTextPopup(
              x: b.x,
              y: b.y - b.ry - 6.0,
              text: cfg.wordVisibility == WordVisibilityMode.always
                  ? 'Tap $neededLetter!'
                  : 'Oops!',
              color: const Color(0xFFFCA5A5),
            ),
          );
          soundEngine.playWrongTap();
          soundEngine.triggerHaptic(HapticType.wrong);
          onWrongTap(b.letter);
        }
        return;
      }
    }
  }
}
