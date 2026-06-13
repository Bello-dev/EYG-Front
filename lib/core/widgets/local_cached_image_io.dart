import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/service_locator.dart';

class LocalCachedImage extends ConsumerStatefulWidget {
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
  ConsumerState<LocalCachedImage> createState() => _LocalCachedImageState();
}

class _LocalCachedImageState extends ConsumerState<LocalCachedImage> {
  String? _localPath;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(covariant LocalCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.cacheKey != widget.cacheKey) {
      _localPath = null;
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    final url = widget.url.trim();
    if (url.isEmpty || kIsWeb) return;

    setState(() => _loading = true);
    try {
      final service = ref.read(mediaCacheServiceProvider);
      final cachedPath = await service.getCachedNetworkAssetPath(
        cacheKey: widget.cacheKey,
        remoteUrl: url,
      );
      if (!mounted) return;
      if (cachedPath != null) {
        setState(() {
          _localPath = cachedPath;
          _loading = false;
        });
        return;
      }

      final downloadedPath = await service.getOrDownloadNetworkAsset(
        cacheKey: widget.cacheKey,
        remoteUrl: url,
        contentType: 'IMAGE',
      );
      if (!mounted) return;
      setState(() {
        _localPath = downloadedPath;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fallback = widget.fallback ?? _defaultFallback(context);
    final url = widget.url.trim();

    if (url.isEmpty) return fallback;
    if (kIsWeb) {
      return Image.network(
        url,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    final localPath = _localPath;
    if (localPath != null) {
      final localFile = File(localPath);
      if (localFile.existsSync() && localFile.lengthSync() > 0) {
        return Image.file(
          localFile,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          errorBuilder: (_, _, _) => fallback,
        );
      }
    }

    if (_loading) return fallback;
    return fallback;
  }

  Widget _defaultFallback(BuildContext context) => Container(
    width: widget.width,
    height: widget.height,
    color: Colors.grey.shade200,
    alignment: Alignment.center,
    child: const Icon(Icons.image, size: 32, color: Colors.grey),
  );
}
