import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../../core/utils/image_url.dart';
import 'skeleton.dart';

/// Image from an [ImageSource]. Network errors fall back to [fallbackAsset],
/// then to a neutral icon placeholder.
class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.source,
    this.fallbackAsset,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final ImageSource source;
  final String? fallbackAsset;
  final double? width;
  final double? height;
  final BoxFit fit;

  Widget _neutral(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: width,
      height: height,
      color: t.soft,
      alignment: Alignment.center,
      child: Icon(Icons.image_not_supported_outlined, color: t.muted),
    );
  }

  Widget _asset(BuildContext context, String path, {String? fallback}) =>
      Image.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        excludeFromSemantics: true,
        errorBuilder: (ctx, _, _) =>
            fallback != null ? _asset(ctx, fallback) : _neutral(ctx),
      );

  Widget _fallback(BuildContext context) => fallbackAsset != null
      ? _asset(context, fallbackAsset!)
      : _neutral(context);

  @override
  Widget build(BuildContext context) {
    final url = source.networkUrl;
    if (url != null) {
      return CachedNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, _) => Skeleton(width: width, height: height),
        errorWidget: (ctx, _, _) => _fallback(ctx),
      );
    }
    final asset = source.assetPath;
    if (asset != null) {
      return _asset(context, asset, fallback: fallbackAsset);
    }
    return _fallback(context);
  }
}
