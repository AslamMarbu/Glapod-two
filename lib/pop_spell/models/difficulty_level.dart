/// Difficulty tiers for PopSpell.
enum DifficultyLevel {
  beginner,
  intermediate,
  advanced;

  String get key => name;

  static DifficultyLevel fromKey(String raw) {
    switch (raw.toLowerCase().trim()) {
      case 'intermediate':
        return DifficultyLevel.intermediate;
      case 'advanced':
        return DifficultyLevel.advanced;
      case 'beginner':
      default:
        return DifficultyLevel.beginner;
    }
  }
}

/// Top-level screen / phase state machine matching the React PopSpellGame.
enum GamePhase {
  titleMenu,
  history,
  playing,
  paused,
  roundSummary,
  gameOver,
}

/// How the spelling tray reveals letters for the current difficulty level.
enum WordVisibilityMode {
  /// Full word always visible in the tray (Beginner).
  always,

  /// Flashes for flashDurationMs then hides; user can toggle Show Word anytime (Intermediate).
  flash,

  /// Reveals 2–4 clue positions permanently across the word (Advanced).
  partial,

  /// All unpopped letters hidden until popped.
  hidden,
}

/// Visual tone for floating mid-screen feedback banners.
enum BannerTone {
  success,
  loss,
  info,
}

class BannerMessage {
  final String text;
  final BannerTone tone;

  const BannerMessage({
    required this.text,
    required this.tone,
  });
}
