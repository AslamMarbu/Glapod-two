import '../models/difficulty_level.dart';
import '../models/word_item.dart';
import 'advanced_words.dart';
import 'beginner_words_a.dart';
import 'beginner_words_b.dart';
import 'intermediate_words.dart';

/// Shared parser matching the React data files: deduplicates, enforces length
/// bounds, and guarantees hints never leak the target word itself.
List<WordItem> parseCuratedWords({
  required List<String> rawBlocks,
  required int minLength,
  required int maxLength,
  required int limit,
}) {
  final validWordRegex = RegExp(r'^[A-Z]+$');
  final seen = <String>{};
  final result = <WordItem>[];

  for (final block in rawBlocks) {
    for (final rawLine in block.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final parts = line.split('|');
      if (parts.length < 3) continue;

      final word = parts[0].trim().toUpperCase();
      final emoji = parts[1].trim().isNotEmpty ? parts[1].trim() : '✨';
      final hint = parts[2].trim();

      if (hint.isEmpty || hint == 'SkipCheck') continue;
      if (word.length < minLength || word.length > maxLength) continue;
      if (!validWordRegex.hasMatch(word)) continue;
      if (hint.toUpperCase().contains(word)) continue;
      if (seen.contains(word)) continue;

      seen.add(word);
      result.add(WordItem(word: word, emoji: emoji, hint: hint));
      if (result.length >= limit) return result;
    }
  }
  return result;
}

/// Complete 2,500-word bank (1,500 Beginner + 500 Intermediate + 500 Advanced),
/// matching 1-to-1 with the original PopSpell WORD_BANK.
class PopSpellWordBank {
  static final List<WordItem> beginner = List.unmodifiable(
    parseCuratedWords(
      rawBlocks: const [kRawBeginnerPartA, kRawBeginnerPartB],
      minLength: 3,
      maxLength: 4,
      limit: 1500,
    ),
  );

  static final List<WordItem> intermediate = List.unmodifiable(
    parseCuratedWords(
      rawBlocks: const [kRawIntermediateWords],
      minLength: 5,
      maxLength: 6,
      limit: 500,
    ),
  );

  static final List<WordItem> advanced = List.unmodifiable(
    parseCuratedWords(
      rawBlocks: const [kRawAdvancedWords],
      minLength: 7,
      maxLength: 10,
      limit: 500,
    ),
  );

  static List<WordItem> forLevel(DifficultyLevel level) {
    switch (level) {
      case DifficultyLevel.beginner:
        return beginner;
      case DifficultyLevel.intermediate:
        return intermediate;
      case DifficultyLevel.advanced:
        return advanced;
    }
  }
}
