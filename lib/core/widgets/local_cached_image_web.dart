import 'dart:async';

import 'package:flutter/material.dart';

class LocalCachedImage extends StatefulWidget {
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
  State<LocalCachedImage> createState() => _LocalCachedImageState();
}

class _LocalCachedImageState extends State<LocalCachedImage> {
  static const _maxRetryAttempts = 4;

  int _retryAttempt = 0;
  Timer? _retryTimer;

  @override
  void didUpdateWidget(covariant LocalCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.cacheKey != widget.cacheKey) {
      _retryTimer?.cancel();
      _retryAttempt = 0;
    }
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cleanUrl = widget.url.trim();
    final fallbackWidget = widget.fallback ?? _defaultFallback(context);
    if (cleanUrl.isEmpty) return fallbackWidget;

    return Image.network(
      cleanUrl,
      key: ValueKey('${widget.cacheKey}-web-$_retryAttempt'),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      // Profile assets are hosted on R2. Rendering them as HTML elements keeps
      // them visible even when the bucket does not expose CORS response headers.
      webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
      errorBuilder: (_, _, _) {
        _scheduleRetry();
        return fallbackWidget;
      },
    );
  }

  void _scheduleRetry() {
    if (_retryAttempt >= _maxRetryAttempts || _retryTimer?.isActive == true) {
      return;
    }
    final delay = Duration(seconds: 1 << _retryAttempt);
    _retryAttempt += 1;
    _retryTimer = Timer(delay, () {
      if (mounted) setState(() {});
    });
  }

  Widget _defaultFallback(BuildContext context) => Container(
    width: widget.width,
    height: widget.height,
    color: Colors.grey.shade200,
    alignment: Alignment.center,
    child: const Icon(Icons.image, size: 32, color: Colors.grey),
  );
}
