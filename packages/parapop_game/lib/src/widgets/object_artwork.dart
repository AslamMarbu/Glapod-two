import 'package:flutter/material.dart';
import '../models/parapop_models.dart';
import 'parapop_asset_image.dart';

/// Renders the studio 3D WebP icon under assets/icons/ when available,
/// with automatic graceful fallback to a clear large emoji.
class ObjectArtwork extends StatelessWidget {
  final WordItem item;
  final double size;

  const ObjectArtwork({
    super.key,
    required this.item,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    final asset = item.imageAsset;
    if (asset != null && asset.isNotEmpty) {
      return SizedBox(
        width: size,
        height: size,
        child: ParaPopAssetImage(
          assetPath: asset,
          width: size,
          height: size,
          fit: BoxFit.contain,
          fallbackBuilder: (_, __, ___) => _emojiFallback(),
        ),
      );
    }
    return _emojiFallback();
  }

  Widget _emojiFallback() {
    return Text(
      item.emoji,
      style: TextStyle(fontSize: size * 0.72, height: 1.0),
      textAlign: TextAlign.center,
    );
  }
}
