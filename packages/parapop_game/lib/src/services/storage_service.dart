import 'package:shared_preferences/shared_preferences.dart';
import '../models/parapop_models.dart';

class PlayerProgress {
  final int totalCoins;
  final List<String> unlockedStickers;
  final String? equippedStickerId;
  final Set<String> masteredWords;
  final Map<ParaPopLevel, int> roundIndexByLevel;
  final bool soundEnabled;
  final bool tutorialSeen;

  const PlayerProgress({
    this.totalCoins = 0,
    this.unlockedStickers = const [],
    this.equippedStickerId,
    this.masteredWords = const {},
    this.roundIndexByLevel = const {
      ParaPopLevel.beginner: 0,
      ParaPopLevel.intermediate: 0,
      ParaPopLevel.expert: 0,
    },
    this.soundEnabled = true,
    this.tutorialSeen = false,
  });

  PlayerProgress copyWith({
    int? totalCoins,
    List<String>? unlockedStickers,
    String? equippedStickerId,
    bool clearEquipped = false,
    Set<String>? masteredWords,
    Map<ParaPopLevel, int>? roundIndexByLevel,
    bool? soundEnabled,
    bool? tutorialSeen,
  }) {
    return PlayerProgress(
      totalCoins: totalCoins ?? this.totalCoins,
      unlockedStickers: unlockedStickers ?? this.unlockedStickers,
      equippedStickerId: clearEquipped ? null : (equippedStickerId ?? this.equippedStickerId),
      masteredWords: masteredWords ?? this.masteredWords,
      roundIndexByLevel: roundIndexByLevel ?? this.roundIndexByLevel,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      tutorialSeen: tutorialSeen ?? this.tutorialSeen,
    );
  }
}

class ParaPopStorageService {
  static const _kCoins = 'parapop_total_coins';
  static const _kStickers = 'parapop_unlocked_stickers';
  static const _kEquipped = 'parapop_equipped_sticker';
  static const _kMastered = 'parapop_mastered_words';
  static const _kSound = 'parapop_sound_enabled';
  static const _kTutorial = 'parapop_tutorial_seen';
  static const _kRoundPrefix = 'parapop_round_';

  Future<PlayerProgress> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return PlayerProgress(
        totalCoins: prefs.getInt(_kCoins) ?? 0,
        unlockedStickers: prefs.getStringList(_kStickers) ?? const [],
        equippedStickerId: prefs.getString(_kEquipped),
        masteredWords: (prefs.getStringList(_kMastered) ?? const []).toSet(),
        roundIndexByLevel: {
          ParaPopLevel.beginner: prefs.getInt('${_kRoundPrefix}beginner') ?? 0,
          ParaPopLevel.intermediate: prefs.getInt('${_kRoundPrefix}intermediate') ?? 0,
          ParaPopLevel.expert: prefs.getInt('${_kRoundPrefix}expert') ?? 0,
        },
        soundEnabled: prefs.getBool(_kSound) ?? true,
        tutorialSeen: prefs.getBool(_kTutorial) ?? false,
      );
    } catch (_) {
      return const PlayerProgress();
    }
  }

  Future<void> save(PlayerProgress progress) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kCoins, progress.totalCoins);
      await prefs.setStringList(_kStickers, progress.unlockedStickers);
      if (progress.equippedStickerId != null) {
        await prefs.setString(_kEquipped, progress.equippedStickerId!);
      } else {
        await prefs.remove(_kEquipped);
      }
      await prefs.setStringList(_kMastered, progress.masteredWords.toList());
      await prefs.setBool(_kSound, progress.soundEnabled);
      await prefs.setBool(_kTutorial, progress.tutorialSeen);
      for (final entry in progress.roundIndexByLevel.entries) {
        await prefs.setInt('$_kRoundPrefix${entry.key.name}', entry.value);
      }
    } catch (_) {
      // Ignore storage write errors on restricted environments
    }
  }
}
