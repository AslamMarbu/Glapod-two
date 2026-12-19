import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../data/word_bank.dart';
import '../models/difficulty_level.dart';
import '../models/player_progress.dart';
import '../models/word_item.dart';

class PickedWordsResult {
  final List<WordItem> words;
  final bool cycleExhausted;

  const PickedWordsResult({
    required this.words,
    required this.cycleExhausted,
  });
}

/// Persistent student progress & history storage using SharedPreferences,
/// isolated per optional `studentId` for multi-student EdMaster accounts.
class PopSpellStorage {
  static const String _baseProgressKey = 'popspell_progress_v1';
  static const String _baseProfileMetaKey = 'popspell_profile_meta_v1';
  static const String _profileRegistryKey = 'popspell_profiles_registry_v1';

  final math.Random _rng = math.Random();

  String _progressKey(String? studentId) {
    final clean = studentId?.trim() ?? '';
    return clean.isNotEmpty ? '${_baseProgressKey}_$clean' : _baseProgressKey;
  }

  String _profileMetaKey(String? studentId) {
    final clean = studentId?.trim() ?? '';
    return clean.isNotEmpty
        ? '${_baseProfileMetaKey}_$clean'
        : _baseProfileMetaKey;
  }

  String _generateProfileId() {
    final ts = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final rand = _rng.nextInt(1 << 30).toRadixString(36);
    return 'stu_${ts}_$rand';
  }

  Future<PlayerProgress> loadProgress({String? studentId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_progressKey(studentId));
      if (raw == null || raw.isEmpty) return PlayerProgress.empty();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return PlayerProgress.fromJson(decoded);
    } catch (_) {
      return PlayerProgress.empty();
    }
  }

  Future<void> saveProgress(
    PlayerProgress progress, {
    String? studentId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _progressKey(studentId),
        jsonEncode(progress.toJson()),
      );
    } catch (_) {
      // Ignore storage write errors
    }
  }

  StudentProfileMeta createEmptyProfileMeta({String? studentId}) {
    final clean = studentId?.trim() ?? '';
    return StudentProfileMeta(
      id: clean.isNotEmpty ? clean : _generateProfileId(),
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  Future<StudentProfileMeta> loadProfileMeta({String? studentId}) async {
    final fallback = createEmptyProfileMeta(studentId: studentId);
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _profileMetaKey(studentId);
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) {
        await prefs.setString(key, jsonEncode(fallback.toJson()));
        return fallback;
      }
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return StudentProfileMeta.fromJson(decoded, fallback.id);
    } catch (_) {
      return fallback;
    }
  }

  Future<void> saveProfileMeta(
    StudentProfileMeta meta, {
    String? studentId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _profileMetaKey(studentId),
        jsonEncode(meta.toJson()),
      );
    } catch (_) {
      // Ignore storage write errors
    }
  }

  StudentProfileRecord buildSnapshot(
    StudentProfileMeta meta,
    PlayerProgress progress,
  ) {
    return StudentProfileRecord(
      id: meta.id,
      name: meta.name.trim(),
      age: meta.age.trim(),
      studentClass: meta.studentClass.trim(),
      cumulativePoints: progress.cumulativePoints,
      totalStarRating: meta.totalStarRating,
      bestStarRating: progress.bestStarRating,
      lastStarRating: meta.lastStarRating,
      bestLevelPoints: progress.bestLevelPoints,
      roundsPlayed: progress.roundsPlayed,
      levels: {
        'beginner': LevelStatsSummary(
          totalPoints: progress.beginner.totalPoints,
          bestScore: progress.beginner.bestScore,
          bestStars: progress.beginner.bestStars,
          lastStars: progress.beginner.lastStars,
          roundsCompleted: progress.beginner.roundsCompleted,
        ),
        'intermediate': LevelStatsSummary(
          totalPoints: progress.intermediate.totalPoints,
          bestScore: progress.intermediate.bestScore,
          bestStars: progress.intermediate.bestStars,
          lastStars: progress.intermediate.lastStars,
          roundsCompleted: progress.intermediate.roundsCompleted,
        ),
        'advanced': LevelStatsSummary(
          totalPoints: progress.advanced.totalPoints,
          bestScore: progress.advanced.bestScore,
          bestStars: progress.advanced.bestStars,
          lastStars: progress.advanced.lastStars,
          roundsCompleted: progress.advanced.roundsCompleted,
        ),
      },
      updatedAt: meta.updatedAt.isNotEmpty
          ? meta.updatedAt
          : DateTime.now().toIso8601String(),
    );
  }

  Future<void> _saveToLocalRegistry(StudentProfileRecord record) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_profileRegistryKey);
      final Map<String, dynamic> registry = raw != null && raw.isNotEmpty
          ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
          : {};
      registry[record.id] = record.toJson();
      await prefs.setString(_profileRegistryKey, jsonEncode(registry));
    } catch (_) {}
  }

  Future<bool> syncProfileToServer(
    StudentProfileRecord record, {
    String? backendApiBaseUrl,
  }) async {
    await _saveToLocalRegistry(record);
    final base = (backendApiBaseUrl ?? '').trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) return false;
    try {
      final res = await http
          .post(
            Uri.parse('$base/api/profiles'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(record.toJson()),
          )
          .timeout(const Duration(seconds: 5));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  List<T> _shuffle<T>(List<T> items) {
    final list = List<T>.from(items);
    for (int i = list.length - 1; i > 0; i--) {
      final j = _rng.nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
    return list;
  }

  /// Picks up to [count] unique, never-before-used words for the given [level].
  PickedWordsResult pickNonRepeatingWords(
    DifficultyLevel level,
    PlayerProgress progress,
    int count,
  ) {
    final pool = PopSpellWordBank.forLevel(level);
    final usedSet = progress.forLevel(level).usedWords.toSet();
    final unused = pool.where((item) => !usedSet.contains(item.word)).toList();

    if (unused.isEmpty) {
      return const PickedWordsResult(words: [], cycleExhausted: true);
    }

    final shuffled = _shuffle(unused);
    final takeCount = math.min(count, shuffled.length);
    return PickedWordsResult(
      words: shuffled.sublist(0, takeCount),
      cycleExhausted: false,
    );
  }

  Future<PlayerProgress> resetLevelWordCycle(
    PlayerProgress progress,
    DifficultyLevel level, {
    String? studentId,
  }) async {
    final updated = progress.updateLevel(
      level,
      progress.forLevel(level).copyWith(usedWords: const []),
    );
    await saveProgress(updated, studentId: studentId);
    return updated;
  }
}
