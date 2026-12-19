import 'package:flutter/material.dart';
import 'difficulty_level.dart';

class LevelConfig {
  final DifficultyLevel id;
  final String title;
  final String subtitle;
  final String speedLabel;
  final String hintModeLabel;
  final Color accentColor;
  final Color bgTint;
  final Color borderTint;

  /// Fraction of canvas height fallen per second.
  final double fallSpeedRatio;

  /// Base spawn interval in seconds.
  final double spawnIntervalSec;

  /// Maximum simultaneous balloons on screen.
  final int maxBalloons;

  /// Probability of spawning a distractor when target is already present.
  final double distractorChance;

  final WordVisibilityMode wordVisibility;

  /// Flash duration in milliseconds for [WordVisibilityMode.flash].
  final int flashDurationMs;

  final int wordsPerRound;
  final int pointsPerLetter;
  final int wordBonusPoints;

  const LevelConfig({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.speedLabel,
    required this.hintModeLabel,
    required this.accentColor,
    required this.bgTint,
    required this.borderTint,
    required this.fallSpeedRatio,
    required this.spawnIntervalSec,
    required this.maxBalloons,
    required this.distractorChance,
    required this.wordVisibility,
    required this.flashDurationMs,
    required this.wordsPerRound,
    required this.pointsPerLetter,
    required this.wordBonusPoints,
  });
}
