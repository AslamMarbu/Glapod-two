import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/curriculum_models.dart';

/// Exact Flutter port of WordArtwork.tsx:
/// - Renders the 6 high-res storybook JPG photos (cow, cup, queen, quill, quilt, yolk)
/// - Renders all 33 bespoke colorful vector SVG illustrations (angel, frog, unicorn, robot, etc.)
/// - Falls back to crisp large emoji for the remaining unambiguous kid words (apple, ball, cat...)
class WordArtworkWidget extends StatelessWidget {
  final String word;
  final String emoji;
  final double size;

  const WordArtworkWidget({
    super.key,
    required this.word,
    required this.emoji,
    this.size = 112,
  });

  static const Set<String> _photoKeys = {
    'cow',
    'cup',
    'queen',
    'quill',
    'quilt',
    'yolk',
  };

  static const Set<String> _svgKeys = {
    'angel',
    'deer',
    'frog',
    'igloo',
    'island',
    'nest',
    'quail',
    'question',
    'robot',
    'sea',
    'ufo',
    'ukulele',
    'umbrella',
    'unicorn',
    'uniform',
    'van',
    'vase',
    'violet',
    'vulture',
    'water',
    'window',
    'xenops',
    'xerus',
    'xmas',
    'xray',
    'xylophone',
    'yak',
    'yam',
    'yawn',
    'yoga',
    'zigzag',
    'zinnia',
    'zip',
  };

  String get _key => word.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  @override
  Widget build(BuildContext context) {
    final key = _key;

    if (_photoKeys.contains(key)) {
      return RepaintBoundary(
        child: ClipOval(
          child: SizedBox(
            width: size,
            height: size,
            child: EdMasterAssetImage(
              'assets/images/words/$key.jpg',
              key: ValueKey('photo_$key'),
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          ),
        ),
      );
    }

    if (_svgKeys.contains(key)) {
      return RepaintBoundary(
        child: SizedBox(
          width: size,
          height: size,
          child: _BundledSvgGraphic(
            key: ValueKey('svg_$key'),
            assetPath: 'assets/images/words/$key.svg',
            size: size,
            fallbackEmoji: emoji,
          ),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Text(
          emoji,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: size * 0.68, height: 1.05),
        ),
      ),
    );
  }
}

class _BundledSvgGraphic extends StatefulWidget {
  final String assetPath;
  final double size;
  final String fallbackEmoji;

  const _BundledSvgGraphic({
    super.key,
    required this.assetPath,
    required this.size,
    required this.fallbackEmoji,
  });

  @override
  State<_BundledSvgGraphic> createState() => _BundledSvgGraphicState();
}

class _BundledSvgGraphicState extends State<_BundledSvgGraphic> {
  static final Map<String, String> _svgCache = {};
  String? _svgData;

  @override
  void initState() {
    super.initState();
    // Synchronous cache lookup prevents any 1-frame flash/flicker on rebuilds!
    _svgData = _svgCache[widget.assetPath];
    if (_svgData == null) {
      _load();
    }
  }

  @override
  void didUpdateWidget(covariant _BundledSvgGraphic oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath) {
      final cached = _svgCache[widget.assetPath];
      if (cached != null) {
        _svgData = cached;
      } else {
        _load();
      }
    }
  }

  Future<void> _load() async {
    final targetPath = widget.assetPath;
    final cached = _svgCache[targetPath];
    if (cached != null) {
      if (mounted && widget.assetPath == targetPath) {
        setState(() => _svgData = cached);
      }
      return;
    }
    try {
      final raw = await loadEdMasterAssetString(targetPath);
      _svgCache[targetPath] = raw;
      if (mounted && widget.assetPath == targetPath) {
        setState(() => _svgData = raw);
      }
    } catch (_) {
      if (mounted && widget.assetPath == targetPath) {
        setState(() => _svgData = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _svgData;
    if (data == null) {
      return Center(
        child: Text(
          widget.fallbackEmoji,
          style: TextStyle(fontSize: widget.size * 0.65, height: 1.05),
        ),
      );
    }
    return SvgPicture.string(
      data,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
    );
  }
}
