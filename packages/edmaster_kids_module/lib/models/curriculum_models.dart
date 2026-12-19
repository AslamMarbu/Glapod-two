import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const String kPackageName = 'edmaster_kids_module';

Color parseHexColor(String hex, {Color fallback = const Color(0xFF0EA5E9)}) {
  final cleaned = hex.replaceFirst('#', '').trim();
  if (cleaned.length == 6) {
    final val = int.tryParse('FF$cleaned', radix: 16);
    if (val != null) return Color(val);
  }
  return fallback;
}

String toRomanNumeral(int num) {
  const table = <MapEntry<int, String>>[
    MapEntry(100, 'C'),
    MapEntry(90, 'XC'),
    MapEntry(50, 'L'),
    MapEntry(40, 'XL'),
    MapEntry(10, 'X'),
    MapEntry(9, 'IX'),
    MapEntry(5, 'V'),
    MapEntry(4, 'IV'),
    MapEntry(1, 'I'),
  ];
  var rem = num.clamp(1, 100);
  final buf = StringBuffer();
  for (final entry in table) {
    while (rem >= entry.key) {
      buf.write(entry.value);
      rem -= entry.key;
    }
  }
  return buf.toString();
}

class TracePoint {
  final double x;
  final double y;

  const TracePoint(this.x, this.y);

  factory TracePoint.fromJson(Map<String, dynamic> json) => TracePoint(
        (json['x'] as num).toDouble(),
        (json['y'] as num).toDouble(),
      );
}

class StrokeSpec {
  final String id;
  final String hint;
  final List<TracePoint> points;

  const StrokeSpec({
    required this.id,
    required this.hint,
    required this.points,
  });

  factory StrokeSpec.fromJson(Map<String, dynamic> json) => StrokeSpec(
        id: json['id']?.toString() ?? 's',
        hint: json['hint']?.toString() ?? 'Follow the guide',
        points: (json['points'] as List<dynamic>? ?? [])
            .map((e) => TracePoint.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class WordItem {
  final String word;
  final String emoji;
  final String clue;
  final Color accent;

  const WordItem({
    required this.word,
    required this.emoji,
    required this.clue,
    required this.accent,
  });

  factory WordItem.fromJson(Map<String, dynamic> json) => WordItem(
        word: json['word']?.toString() ?? '',
        emoji: json['emoji']?.toString() ?? '⭐',
        clue: json['clue']?.toString() ?? '',
        accent: parseHexColor(json['accent']?.toString() ?? '#0EA5E9'),
      );
}

class LetterCurriculum {
  final String letter;
  final String lower;
  final String phonicsExample;
  final Color color;
  final List<StrokeSpec> upperStrokes;
  final List<StrokeSpec> lowerStrokes;
  final List<WordItem> words;

  const LetterCurriculum({
    required this.letter,
    required this.lower,
    required this.phonicsExample,
    required this.color,
    required this.upperStrokes,
    required this.lowerStrokes,
    required this.words,
  });

  factory LetterCurriculum.fromJson(Map<String, dynamic> json) =>
      LetterCurriculum(
        letter: json['letter']?.toString() ?? 'A',
        lower: json['lower']?.toString() ?? 'a',
        phonicsExample: json['phonicsExample']?.toString() ?? 'Ant',
        color: parseHexColor(json['color']?.toString() ?? '#E11D48'),
        upperStrokes: (json['upperStrokes'] as List<dynamic>? ?? [])
            .map((e) => StrokeSpec.fromJson(e as Map<String, dynamic>))
            .toList(),
        lowerStrokes: (json['lowerStrokes'] as List<dynamic>? ?? [])
            .map((e) => StrokeSpec.fromJson(e as Map<String, dynamic>))
            .toList(),
        words: (json['words'] as List<dynamic>? ?? [])
            .map((e) => WordItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class NumberCurriculum {
  final int num;
  final String label;
  final String word;
  final String displayWord;
  final String roman;
  final Color color;
  final int tens;
  final int ones;
  final int digitCount;
  final List<StrokeSpec> strokes;

  const NumberCurriculum({
    required this.num,
    required this.label,
    required this.word,
    required this.displayWord,
    required this.roman,
    required this.color,
    required this.tens,
    required this.ones,
    required this.digitCount,
    required this.strokes,
  });

  factory NumberCurriculum.fromJson(Map<String, dynamic> json) {
    final n = int.tryParse(json['num']?.toString() ?? '') ?? 0;

    return NumberCurriculum(
      num: n,
      label: json['label']?.toString() ?? '$n',
      word: json['word']?.toString() ?? '$n',
      displayWord: json['displayWord']?.toString() ?? '$n',
      roman: json['roman']?.toString() ?? toRomanNumeral(n),
      color: parseHexColor(json['color']?.toString() ?? '#0EA5E9'),
      tens: int.tryParse(json['tens']?.toString() ?? '') ?? (n ~/ 10),
      ones: int.tryParse(json['ones']?.toString() ?? '') ?? (n % 10),
      digitCount:
          int.tryParse(json['digitCount']?.toString() ?? '') ?? '$n'.length,
      strokes: (json['strokes'] as List<dynamic>? ?? [])
          .map((e) => StrokeSpec.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

bool _edMasterAssetModeDetected = false;
bool _edMasterUsePackagePrefix = false;

/// Detects once at startup whether assets live under packages/edmaster_kids_module/
/// (when imported as a package) or directly under assets/ (when run standalone).
/// Eliminates repeated failed rootBundle lookups and image flicker!
Future<void> detectEdMasterAssetMode() async {
  if (_edMasterAssetModeDetected) return;
  try {
    await rootBundle
        .load('packages/$kPackageName/assets/curriculum/alphabet_a_to_z.json');
    _edMasterUsePackagePrefix = true;
  } catch (_) {
    _edMasterUsePackagePrefix = false;
  }
  _edMasterAssetModeDetected = true;
}

bool get edMasterUsePackagePrefix => _edMasterUsePackagePrefix;

String get edMasterAudioCachePrefix =>
    _edMasterUsePackagePrefix ? 'packages/$kPackageName/assets/' : 'assets/';

Future<String> loadEdMasterAssetString(String relativePath) async {
  if (!_edMasterAssetModeDetected) {
    await detectEdMasterAssetMode();
  }
  if (_edMasterUsePackagePrefix) {
    try {
      return await rootBundle
          .loadString('packages/$kPackageName/$relativePath');
    } catch (_) {
      return rootBundle.loadString(relativePath);
    }
  }
  try {
    return await rootBundle.loadString(relativePath);
  } catch (_) {
    return rootBundle.loadString('packages/$kPackageName/$relativePath');
  }
}

Future<ByteData> loadEdMasterAssetBytes(String relativePath) async {
  if (!_edMasterAssetModeDetected) {
    await detectEdMasterAssetMode();
  }
  if (_edMasterUsePackagePrefix) {
    try {
      return await rootBundle.load('packages/$kPackageName/$relativePath');
    } catch (_) {
      return rootBundle.load(relativePath);
    }
  }
  try {
    return await rootBundle.load(relativePath);
  } catch (_) {
    return rootBundle.load('packages/$kPackageName/$relativePath');
  }
}

/// Loads bundled images seamlessly with ZERO flicker (gaplessPlayback + detected mode).
class EdMasterAssetImage extends StatelessWidget {
  final String assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;

  const EdMasterAssetImage(
    this.assetPath, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    final usePkg = _edMasterUsePackagePrefix;
    return Image.asset(
      assetPath,
      package: usePkg ? kPackageName : null,
      width: width,
      height: height,
      fit: fit,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => Image.asset(
        assetPath,
        package: usePkg ? null : kPackageName,
        width: width,
        height: height,
        fit: fit,
        gaplessPlayback: true,
      ),
    );
  }
}

class CurriculumRepository {
  static Future<List<LetterCurriculum>> loadAlphabet() async {
    await detectEdMasterAssetMode();
    final raw = await loadEdMasterAssetString(
      'assets/curriculum/alphabet_a_to_z.json',
    );
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => LetterCurriculum.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<NumberCurriculum>> loadNumbers() async {
    await detectEdMasterAssetMode();
    final raw = await loadEdMasterAssetString(
      'assets/curriculum/numbers_1_to_100.json',
    );
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => NumberCurriculum.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
