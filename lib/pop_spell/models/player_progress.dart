import 'difficulty_level.dart';
import 'word_item.dart';

class LevelProgress {
  final List<String> usedWords;
  final List<String> masteredWords;
  final int totalPoints;
  final int bestScore;
  final int bestStars;
  final int lastStars;
  final int roundsCompleted;

  const LevelProgress({
    this.usedWords = const [],
    this.masteredWords = const [],
    this.totalPoints = 0,
    this.bestScore = 0,
    this.bestStars = 0,
    this.lastStars = 0,
    this.roundsCompleted = 0,
  });

  LevelProgress copyWith({
    List<String>? usedWords,
    List<String>? masteredWords,
    int? totalPoints,
    int? bestScore,
    int? bestStars,
    int? lastStars,
    int? roundsCompleted,
  }) {
    return LevelProgress(
      usedWords: usedWords ?? this.usedWords,
      masteredWords: masteredWords ?? this.masteredWords,
      totalPoints: totalPoints ?? this.totalPoints,
      bestScore: bestScore ?? this.bestScore,
      bestStars: bestStars ?? this.bestStars,
      lastStars: lastStars ?? this.lastStars,
      roundsCompleted: roundsCompleted ?? this.roundsCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'usedWords': usedWords,
        'masteredWords': masteredWords,
        'totalPoints': totalPoints,
        'bestScore': bestScore,
        'bestStars': bestStars,
        'lastStars': lastStars,
        'roundsCompleted': roundsCompleted,
      };

  factory LevelProgress.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const LevelProgress();
    return LevelProgress(
      usedWords: (json['usedWords'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      masteredWords: (json['masteredWords'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
      bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
      bestStars: (json['bestStars'] as num?)?.toInt() ?? 0,
      lastStars: (json['lastStars'] as num?)?.toInt() ?? 0,
      roundsCompleted: (json['roundsCompleted'] as num?)?.toInt() ?? 0,
    );
  }
}

class PlayerProgress {
  final LevelProgress beginner;
  final LevelProgress intermediate;
  final LevelProgress advanced;

  const PlayerProgress({
    this.beginner = const LevelProgress(),
    this.intermediate = const LevelProgress(),
    this.advanced = const LevelProgress(),
  });

  factory PlayerProgress.empty() => const PlayerProgress();

  LevelProgress forLevel(DifficultyLevel level) {
    switch (level) {
      case DifficultyLevel.beginner:
        return beginner;
      case DifficultyLevel.intermediate:
        return intermediate;
      case DifficultyLevel.advanced:
        return advanced;
    }
  }

  PlayerProgress updateLevel(DifficultyLevel level, LevelProgress next) {
    switch (level) {
      case DifficultyLevel.beginner:
        return PlayerProgress(
          beginner: next,
          intermediate: intermediate,
          advanced: advanced,
        );
      case DifficultyLevel.intermediate:
        return PlayerProgress(
          beginner: beginner,
          intermediate: next,
          advanced: advanced,
        );
      case DifficultyLevel.advanced:
        return PlayerProgress(
          beginner: beginner,
          intermediate: intermediate,
          advanced: next,
        );
    }
  }

  int get cumulativePoints =>
      beginner.totalPoints + intermediate.totalPoints + advanced.totalPoints;

  int get bestLevelPoints {
    final values = [
      beginner.totalPoints,
      intermediate.totalPoints,
      advanced.totalPoints,
      beginner.bestScore,
      intermediate.bestScore,
      advanced.bestScore,
    ];
    return values.reduce((a, b) => a > b ? a : b);
  }

  int get bestStarRating {
    final values = [
      beginner.bestStars,
      intermediate.bestStars,
      advanced.bestStars,
    ];
    return values.reduce((a, b) => a > b ? a : b);
  }

  int get roundsPlayed =>
      beginner.roundsCompleted +
      intermediate.roundsCompleted +
      advanced.roundsCompleted;

  Map<String, dynamic> toJson() => {
        'beginner': beginner.toJson(),
        'intermediate': intermediate.toJson(),
        'advanced': advanced.toJson(),
      };

  factory PlayerProgress.fromJson(Map<String, dynamic>? json) {
    if (json == null) return PlayerProgress.empty();
    return PlayerProgress(
      beginner:
          LevelProgress.fromJson(json['beginner'] as Map<String, dynamic>?),
      intermediate:
          LevelProgress.fromJson(json['intermediate'] as Map<String, dynamic>?),
      advanced:
          LevelProgress.fromJson(json['advanced'] as Map<String, dynamic>?),
    );
  }
}

class StudentProfileMeta {
  final String id;
  final String name;
  final String age;
  final String studentClass;
  final int totalStarRating;
  final int lastStarRating;
  final String updatedAt;

  const StudentProfileMeta({
    required this.id,
    this.name = '',
    this.age = '',
    this.studentClass = '',
    this.totalStarRating = 0,
    this.lastStarRating = 0,
    required this.updatedAt,
  });

  StudentProfileMeta copyWith({
    String? id,
    String? name,
    String? age,
    String? studentClass,
    int? totalStarRating,
    int? lastStarRating,
    String? updatedAt,
  }) {
    return StudentProfileMeta(
      id: id ?? this.id,
      name: name ?? this.name,
      age: age ?? this.age,
      studentClass: studentClass ?? this.studentClass,
      totalStarRating: totalStarRating ?? this.totalStarRating,
      lastStarRating: lastStarRating ?? this.lastStarRating,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'age': age,
        'studentClass': studentClass,
        'totalStarRating': totalStarRating,
        'lastStarRating': lastStarRating,
        'updatedAt': updatedAt,
      };

  factory StudentProfileMeta.fromJson(
    Map<String, dynamic>? json,
    String fallbackId,
  ) {
    if (json == null) {
      return StudentProfileMeta(
        id: fallbackId,
        updatedAt: DateTime.now().toIso8601String(),
      );
    }
    return StudentProfileMeta(
      id: (json['id'] as String?)?.isNotEmpty == true
          ? json['id'] as String
          : fallbackId,
      name: json['name'] as String? ?? '',
      age: json['age'] as String? ?? '',
      studentClass: json['studentClass'] as String? ?? '',
      totalStarRating: (json['totalStarRating'] as num?)?.toInt() ?? 0,
      lastStarRating: (json['lastStarRating'] as num?)?.toInt() ?? 0,
      updatedAt:
          json['updatedAt'] as String? ?? DateTime.now().toIso8601String(),
    );
  }
}

class LevelStatsSummary {
  final int totalPoints;
  final int bestScore;
  final int bestStars;
  final int lastStars;
  final int roundsCompleted;

  const LevelStatsSummary({
    required this.totalPoints,
    required this.bestScore,
    required this.bestStars,
    required this.lastStars,
    required this.roundsCompleted,
  });

  Map<String, dynamic> toJson() => {
        'totalPoints': totalPoints,
        'bestScore': bestScore,
        'bestStars': bestStars,
        'lastStars': lastStars,
        'roundsCompleted': roundsCompleted,
      };
}

class StudentProfileRecord {
  final String id;
  final String name;
  final String age;
  final String studentClass;
  final int cumulativePoints;
  final int totalStarRating;
  final int bestStarRating;
  final int lastStarRating;
  final int bestLevelPoints;
  final int roundsPlayed;
  final Map<String, LevelStatsSummary> levels;
  final String updatedAt;

  const StudentProfileRecord({
    required this.id,
    required this.name,
    required this.age,
    required this.studentClass,
    required this.cumulativePoints,
    required this.totalStarRating,
    required this.bestStarRating,
    required this.lastStarRating,
    required this.bestLevelPoints,
    required this.roundsPlayed,
    required this.levels,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'age': age,
        'studentClass': studentClass,
        'cumulativePoints': cumulativePoints,
        'totalStarRating': totalStarRating,
        'bestStarRating': bestStarRating,
        'lastStarRating': lastStarRating,
        'bestLevelPoints': bestLevelPoints,
        'roundsPlayed': roundsPlayed,
        'levels': levels.map((k, v) => MapEntry(k, v.toJson())),
        'updatedAt': updatedAt,
      };
}

class RoundSummaryData {
  final DifficultyLevel level;
  final int score;
  final int levelTotalPoints;
  final List<WordItem> wordsCompleted;
  final int mistakes;
  final int bestStreak;
  final int starsEarned;
  final bool levelMasteredNow;

  const RoundSummaryData({
    required this.level,
    required this.score,
    required this.levelTotalPoints,
    required this.wordsCompleted,
    required this.mistakes,
    required this.bestStreak,
    required this.starsEarned,
    required this.levelMasteredNow,
  });
}
