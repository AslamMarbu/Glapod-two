import 'package:flutter/material.dart';
import '../models/parapop_models.dart';

/// Package-safe asset image loader:
/// Automatically loads from `package: parapop_game` when imported as a Flutter package,
/// and seamlessly falls back to the root `assets/` path when run standalone or copied directly.
class ParaPopAssetImage extends StatelessWidget {
  final String assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final FilterQuality filterQuality;
  final Widget Function(BuildContext, Object, StackTrace?)? fallbackBuilder;

  const ParaPopAssetImage({
    super.key,
    required this.assetPath,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.filterQuality = FilterQuality.medium,
    this.fallbackBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      package: kParaPopPackageName,
      width: width,
      height: height,
      fit: fit,
      filterQuality: filterQuality,
      errorBuilder: (ctx, err, stack) {
        return Image.asset(
          assetPath,
          width: width,
          height: height,
          fit: fit,
          filterQuality: filterQuality,
          errorBuilder: fallbackBuilder ?? (_, __, ___) => const SizedBox.shrink(),
        );
      },
    );
  }
}
