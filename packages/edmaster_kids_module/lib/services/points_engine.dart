import 'dart:convert';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';

const int kMaxSidePoints = 50;
const int kMaxLetterPoints = 100;
const int kMaxNumberPoints = 50;

class PointUpdateResult {
  final int previousPoints;
  final int newPoints;
  final int delta;
  final bool wasResetFromMax;
  final bool reachedMax;

  const PointUpdateResult({
    required this.previousPoints,
    required this.newPoints,
    required this.delta,
    required this.wasResetFromMax,
    required this.reachedMax,
  });
}

int getPointsForStars(int stars) {
  if (stars >= 5) return 30;
  if (stars == 4) return 15;
  if (stars == 3) return 5;
  if (stars == 2) return -5;
  return -10;
}

/// Exact EdMaster KIDS scoring engine:
/// - 5★ = +30, 4★ = +15, 3★ = +5, 2★ = -5, 1★ = -10 (max 50 per side / number)
/// - Replaying after reaching 50 resets directly to the new star score
/// - While negative, positive stars always add full points to climb back to 0
/// - While 0..49, repeating 3★ stays at 5; upgrading 3★ -> 4★ adds +10 (to 15);
///   5★ climbs to 30, and another 5★ reaches the 50-point cap.
PointUpdateResult calculateNextSidePoints(int currentPoints, int stars) {
  final starPts = getPointsForStars(stars);

  if (currentPoints >= kMaxSidePoints) {
    return PointUpdateResult(
      previousPoints: currentPoints,
      newPoints: starPts,
      delta: starPts - currentPoints,
      wasResetFromMax: true,
      reachedMax: false,
    );
  }

  if (starPts < 0) {
    final next = currentPoints + starPts;
    return PointUpdateResult(
      previousPoints: currentPoints,
      newPoints: next,
      delta: starPts,
      wasResetFromMax: false,
      reachedMax: false,
    );
  }

  if (currentPoints < 0) {
    final next = math.min(kMaxSidePoints, currentPoints + starPts);
    return PointUpdateResult(
      previousPoints: currentPoints,
      newPoints: next,
      delta: next - currentPoints,
      wasResetFromMax: false,
      reachedMax: next >= kMaxSidePoints,
    );
  }

  int next = currentPoints;
  if (stars >= 5) {
    next =
        currentPoints < 30 ? 30 : math.min(kMaxSidePoints, currentPoints + 20);
  } else {
    next = math.max(currentPoints, starPts);
  }

  return PointUpdateResult(
    previousPoints: currentPoints,
    newPoints: next,
    delta: next - currentPoints,
    wasResetFromMax: false,
    reachedMax: next >= kMaxSidePoints,
  );
}

class LetterProgress {
  final String letter;
  bool unlocked;
  bool upperCompleted;
  int upperStars;
  int upperAccuracy;
  int upperPoints;
  bool lowerCompleted;
  int lowerStars;
  int lowerAccuracy;
  int lowerPoints;
  List<String> wordsLearned;
  int attempts;

  LetterProgress({
    required this.letter,
    this.unlocked = false,
    this.upperCompleted = false,
    this.upperStars = 0,
    this.upperAccuracy = 0,
    this.upperPoints = 0,
    this.lowerCompleted = false,
    this.lowerStars = 0,
    this.lowerAccuracy = 0,
    this.lowerPoints = 0,
    List<String>? wordsLearned,
    this.attempts = 0,
  }) : wordsLearned = wordsLearned ?? [];

  int get totalPoints => upperPoints + lowerPoints;
  int get totalStars => upperStars + lowerStars;

  Map<String, dynamic> toJson() => {
        'letter': letter,
        'unlocked': unlocked,
        'upperCompleted': upperCompleted,
        'upperStars': upperStars,
        'upperAccuracy': upperAccuracy,
        'upperPoints': upperPoints,
        'lowerCompleted': lowerCompleted,
        'lowerStars': lowerStars,
        'lowerAccuracy': lowerAccuracy,
        'lowerPoints': lowerPoints,
        'wordsLearned': wordsLearned,
        'attempts': attempts,
      };

  factory LetterProgress.fromJson(Map<String, dynamic> json) => LetterProgress(
        letter: json['letter']?.toString() ?? 'A',
        unlocked: json['unlocked'] == true,
        upperCompleted: json['upperCompleted'] == true,
        upperStars: (json['upperStars'] as num?)?.toInt() ?? 0,
        upperAccuracy: (json['upperAccuracy'] as num?)?.toInt() ?? 0,
        upperPoints: (json['upperPoints'] as num?)?.toInt() ?? 0,
        lowerCompleted: json['lowerCompleted'] == true,
        lowerStars: (json['lowerStars'] as num?)?.toInt() ?? 0,
        lowerAccuracy: (json['lowerAccuracy'] as num?)?.toInt() ?? 0,
        lowerPoints: (json['lowerPoints'] as num?)?.toInt() ?? 0,
        wordsLearned: (json['wordsLearned'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      );
}

class NumberProgress {
  final int num;
  bool unlocked;
  bool completed;
  int stars;
  int accuracy;
  int points;
  int attempts;

  NumberProgress({
    required this.num,
    this.unlocked = false,
    this.completed = false,
    this.stars = 0,
    this.accuracy = 0,
    this.points = 0,
    this.attempts = 0,
  });

  Map<String, dynamic> toJson() => {
        'num': num,
        'unlocked': unlocked,
        'completed': completed,
        'stars': stars,
        'accuracy': accuracy,
        'points': points,
        'attempts': attempts,
      };

  factory NumberProgress.fromJson(Map<String, dynamic> json) => NumberProgress(
        num: double.tryParse(json['num']?.toString() ?? '')?.toInt() ?? 0,
        unlocked: json['unlocked'] == true,
        completed: json['completed'] == true,
        stars: double.tryParse(json['stars']?.toString() ?? '')?.toInt() ?? 0,
        accuracy:
            double.tryParse(json['accuracy']?.toString() ?? '')?.toInt() ?? 0,
        points: double.tryParse(json['points']?.toString() ?? '')?.toInt() ?? 0,
        attempts:
            double.tryParse(json['attempts']?.toString() ?? '')?.toInt() ?? 0,
      );
}

class EdMasterProgressStore {
  static const String _storageKey = 'edmaster_kids_flutter_progress_v1';

  String childName;
  String resumeLetter;
  int resumeNumber;
  bool hasSeenRules;
  bool voiceEnabled;
  final Map<String, LetterProgress> letters;
  final Map<int, NumberProgress> numbers;

  EdMasterProgressStore({
    this.childName = 'Little Star',
    this.resumeLetter = 'A',
    this.resumeNumber = 1,
    this.hasSeenRules = false,
    this.voiceEnabled = true,
    required this.letters,
    required this.numbers,
  });

  factory EdMasterProgressStore.initial({String childName = 'Little Star'}) {
    final letters = <String, LetterProgress>{};
    for (int i = 0; i < 26; i++) {
      final ch = String.fromCharCode(65 + i);
      letters[ch] = LetterProgress(letter: ch, unlocked: i == 0);
    }
    final numbers = <int, NumberProgress>{};
    for (int n = 1; n <= 100; n++) {
      numbers[n] = NumberProgress(num: n, unlocked: n == 1);
    }
    return EdMasterProgressStore(
      childName: childName,
      letters: letters,
      numbers: numbers,
    );
  }

  int get totalLetterPoints =>
      letters.values.fold(0, (sum, lp) => sum + lp.totalPoints);

  int get totalLetterStars =>
      letters.values.fold(0, (sum, lp) => sum + lp.totalStars);

  int get totalNumberPoints =>
      numbers.values.fold(0, (sum, np) => sum + np.points);

  int get totalNumberStars =>
      numbers.values.fold(0, (sum, np) => sum + np.stars);

  int get unlockedLettersCount =>
      letters.values.where((lp) => lp.unlocked).length;

  int get unlockedNumbersCount =>
      numbers.values.where((np) => np.unlocked).length;

  bool get hasStarted =>
      letters.values.any((l) => l.attempts > 0 || l.wordsLearned.isNotEmpty) ||
      numbers.values.any((n) => n.attempts > 0);

  LetterProgress? get bestLetter {
    final active = letters.values.where((l) => l.attempts > 0).toList();
    if (active.isEmpty) return null;
    active.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));
    return active.first;
  }

  NumberProgress? get bestNumber {
    final active = numbers.values.where((n) => n.attempts > 0).toList();
    if (active.isEmpty) return null;
    active.sort((a, b) => b.points.compareTo(a.points));
    return active.first;
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'childName': childName,
      'resumeLetter': resumeLetter,
      'resumeNumber': resumeNumber,
      'hasSeenRules': hasSeenRules,
      'voiceEnabled': voiceEnabled,
      'letters': letters.map((k, v) => MapEntry(k, v.toJson())),
      'numbers': numbers.map((k, v) => MapEntry('$k', v.toJson())),
    };
    await prefs.setString(_storageKey, jsonEncode(payload));
  }

  static Future<EdMasterProgressStore> load({
    String defaultName = 'Little Star',
  }) async {
    final base = EdMasterProgressStore.initial(childName: defaultName);
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return base;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      base.childName = map['childName']?.toString() ?? defaultName;
      base.resumeLetter = map['resumeLetter']?.toString() ?? 'A';
      base.resumeNumber = (map['resumeNumber'] as num?)?.toInt() ?? 1;
      base.hasSeenRules = map['hasSeenRules'] == true;
      base.voiceEnabled = map['voiceEnabled'] != false;

      final savedLetters = map['letters'] as Map<String, dynamic>? ?? {};
      for (final entry in savedLetters.entries) {
        if (base.letters.containsKey(entry.key)) {
          base.letters[entry.key] =
              LetterProgress.fromJson(entry.value as Map<String, dynamic>);
        }
      }
      base.letters['A']?.unlocked = true;

      final savedNums = map['numbers'] as Map<String, dynamic>? ?? {};
      for (final entry in savedNums.entries) {
        final key = int.tryParse(entry.key);
        if (key != null && base.numbers.containsKey(key)) {
          base.numbers[key] =
              NumberProgress.fromJson(entry.value as Map<String, dynamic>);
        }
      }
      base.numbers[1]?.unlocked = true;
    } catch (_) {
      // Return fresh initial store on malformed cache
    }
    return base;
  }
}
