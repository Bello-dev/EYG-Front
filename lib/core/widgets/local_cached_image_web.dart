import 'package:flutter/material.dart';

class LocalCachedImage extends StatelessWidget {
  const LocalCachedImage({
    super.key,
    required this.url,
    required this.cacheKey,
    this.width,
    this.height,
    this.fit,
    this.fallback,
  });

  final String url;
  final String cacheKey;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final cleanUrl = url.trim();
    final fallbackWidget = fallback ?? _defaultFallback(context);
    if (cleanUrl.isEmpty) return fallbackWidget;

    return Image.network(
      cleanUrl,
      width: width,
      height: height,
      fit: fit,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      errorBuilder: (_, _, _) => fallbackWidget,
    );
  }

  Widget _defaultFallback(BuildContext context) => Container(
    width: width,
    height: height,
    color: Colors.grey.shade200,
    alignment: Alignment.center,
    child: const Icon(Icons.image, size: 32, color: Colors.grey),
  );
}
