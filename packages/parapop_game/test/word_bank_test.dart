import 'package:flutter_test/flutter_test.dart';
import 'package:parapop_game/parapop_game.dart';

void main() {
  test('Word bank contains 10 categories with 100 unique words each (1,000 total)', () {
    expect(kAllCategories.length, 10);
    final all = getAllWords();
    expect(all.length, 1000);
    for (final cat in kAllCategories) {
      expect(kCategoryWordBank[cat]?.length, 100);
    }
  });

  test('pickDistractors returns 3 distinct non-lookalike items', () {
    final pool = getSessionWords(ParaPopLevel.beginner, 'All');
    final target = pool.first;
    final distractors = pickDistractors(target, pool, count: 3);
    expect(distractors.length, 3);
    for (final d in distractors) {
      expect(d.word, isNot(target.word));
      expect(d.visualGroup, isNot(target.visualGroup));
    }
  });

  test('Every word is unique across all categories (no repeated spellings)', () {
    final words = getAllWords().map((w) => w.word).toList();
    expect(words.toSet().length, words.length);
  });

  test('Every word id is unique', () {
    final ids = getAllWords().map((w) => w.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('Spec lookalike rule: these words always share a visualGroup so they never appear together', () {
    String groupOf(String word) =>
        getAllWords().firstWhere((w) => w.word == word).visualGroup;
    for (final set in [
      ['CAR', 'TAXI', 'JEEP'],
      ['APPLE', 'TOMATO', 'CHERRY'],
      ['DOG', 'WOLF'],
      ['BANANA', 'CORN'],
    ]) {
      final groups = set.map(groupOf).toSet();
      expect(groups.length, 1, reason: '$set should share one visualGroup');
    }
  });

  test('All 12 trophy stickers are configured', () {
    expect(kTrophyStickers.length, 12);
  });
}
