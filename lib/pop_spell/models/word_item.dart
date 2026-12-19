class WordItem {
  final String word;
  final String emoji;
  final String hint;

  const WordItem({
    required this.word,
    required this.emoji,
    required this.hint,
  });

  Map<String, dynamic> toJson() => {
        'word': word,
        'emoji': emoji,
        'hint': hint,
      };

  factory WordItem.fromJson(Map<String, dynamic> json) => WordItem(
        word: (json['word'] as String? ?? '').toUpperCase().trim(),
        emoji: json['emoji'] as String? ?? '✨',
        hint: json['hint'] as String? ?? '',
      );
}
