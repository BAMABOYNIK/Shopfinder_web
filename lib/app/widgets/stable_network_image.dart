import 'package:cached_network_image/cached_network_image.dart' as cached;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A single implementation for product, shop, gallery, profile and banner
/// images. On web, prefer the normal Flutter renderer and fall back to an
/// HTML <img> when cross-origin browser decoding is blocked. No URL changes.
/// On Android/iOS, retain the existing cached_network_image implementation.
class CachedNetworkImage extends StatelessWidget {
  const CachedNetworkImage({
    super.key,
    required this.imageUrl,
    this.memCacheWidth,
    this.fit,
    this.width,
    this.height,
    this.placeholder,
    this.errorWidget,
    this.alignment = Alignment.center,
  });

  final String imageUrl;
  final int? memCacheWidth;
  final BoxFit? fit;
  final double? width;
  final double? height;
  final Widget Function(BuildContext, String)? placeholder;
  final Widget Function(BuildContext, String, dynamic)? errorWidget;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl.trim();
    if (url.isEmpty) {
      return errorWidget?.call(context, url, 'Empty image URL') ??
          const Center(child: Icon(Icons.image_not_supported_outlined));
    }

    if (!kIsWeb) {
      return cached.CachedNetworkImage(
        imageUrl: url,
        memCacheWidth: memCacheWidth,
        fit: fit,
        width: width,
        height: height,
        alignment: alignment,
        placeholder: placeholder,
        errorWidget: errorWidget,
      );
    }

    return StableNetworkImage(
      url,
      fit: fit,
      width: width,
      height: height,
      alignment: alignment,
      loadingBuilder:
          placeholder == null
              ? null
              : (context, child, progress) {
                if (progress == null) return child;
                return placeholder!(context, url);
              },
      errorBuilder:
          (context, error, stackTrace) =>
              errorWidget?.call(context, url, error) ??
              const Center(child: Icon(Icons.broken_image_outlined)),
    );
  }
}

/// Drop-in replacement for Image.network in project UI (not ImageProvider).
/// Keep the same image URL across rebuilds; gapless playback retains old pixels
/// while a new frame is loading where the framework supports it.
class StableNetworkImage extends StatelessWidget {
  const StableNetworkImage(
    this.src, {
    super.key,
    this.fit,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.errorBuilder,
    this.loadingBuilder,
    this.frameBuilder,
    this.color,
    this.colorBlendMode,
    this.repeat = ImageRepeat.noRepeat,
    this.scale = 1.0,
  });

  final String src;
  final BoxFit? fit;
  final double? width;
  final double? height;
  final Alignment alignment;
  final ImageErrorWidgetBuilder? errorBuilder;
  final ImageLoadingBuilder? loadingBuilder;
  final ImageFrameBuilder? frameBuilder;
  final Color? color;
  final BlendMode? colorBlendMode;
  final ImageRepeat repeat;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final url = src.trim();
    if (url.isEmpty) {
      return errorBuilder?.call(
            context,
            StateError('Empty image URL'),
            StackTrace.empty,
          ) ??
          const Center(child: Icon(Icons.image_not_supported_outlined));
    }

    return Image.network(
      url,
      fit: fit,
      width: width,
      height: height,
      alignment: alignment,
      color: color,
      colorBlendMode: colorBlendMode,
      repeat: repeat,
      scale: scale,
      gaplessPlayback: true,
      // Browser-specific fallback; native apps use Flutter's image decoder.
      webHtmlElementStrategy:
          kIsWeb
              ? WebHtmlElementStrategy.fallback
              : WebHtmlElementStrategy.never,
      frameBuilder: frameBuilder,
      loadingBuilder: loadingBuilder,
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Image load failed: ${error.runtimeType}');
        return errorBuilder?.call(context, error, stackTrace) ??
            const Center(child: Icon(Icons.broken_image_outlined));
      },
    );
  }
}
