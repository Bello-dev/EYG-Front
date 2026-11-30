import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/neo/neo_shapes.dart';
import 'package:omundu/core/services/public_downloads.dart';
import 'package:omundu/core/theme/app_colors.dart';

import '../model/training_models.dart';
import '../services/pdf_download_open.dart';

class PdfDownloadTile extends ConsumerStatefulWidget {
  const PdfDownloadTile({
    required this.courseId,
    required this.module,
    this.onOpened,
    super.key,
  });

  final String courseId;
  final ModuleModel module;
  final VoidCallback? onOpened;

  @override
  ConsumerState<PdfDownloadTile> createState() => _PdfDownloadTileState();
}

class _PdfDownloadTileState extends ConsumerState<PdfDownloadTile> {
  bool _downloading = false;
  bool _ready = false;
  bool _savedToDownloads = false;
  double _progress = 0;
  String? _localPath;

  String get _displayFileName {
    final original = widget.module.originalFilename?.trim();
    if (original != null && original.isNotEmpty) {
      return original;
    }
    final title = widget.module.title.trim();
    return title.isEmpty ? 'document.pdf' : '$title.pdf';
  }

  String? get _formattedSize {
    final bytes = widget.module.fileSize;
    if (bytes <= 0) return null;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  void initState() {
    super.initState();
    _preparePdf();
  }

  @override
  void didUpdateWidget(covariant PdfDownloadTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.module.id != widget.module.id ||
        oldWidget.module.fileHash != widget.module.fileHash) {
      _preparePdf();
    }
  }

  Future<void> _preparePdf() async {
    if (_downloading) return;

    final mediaCache = ref.read(mediaCacheServiceProvider);

    try {
      final cached = await mediaCache.getCachedModuleAssetPath(widget.module);
      if (cached != null) {
        if (!mounted) return;
        setState(() {
          _localPath = cached;
          _ready = true;
          _downloading = false;
          _progress = 0;
        });
        return;
      }

      final remoteUrl = widget.module.resourceUrl?.trim();
      if (remoteUrl == null || remoteUrl.isEmpty) {
        if (!mounted) return;
        setState(() {
          _ready = false;
          _localPath = null;
        });
        return;
      }

      setState(() {
        _downloading = true;
        _ready = false;
        _progress = 0;
        _localPath = null;
      });

      final path = await mediaCache.getOrDownloadModuleAsset(
        courseId: widget.courseId,
        module: widget.module,
        remoteUrl: remoteUrl,
        onProgress: (value) {
          if (!mounted) return;
          setState(() => _progress = value);
        },
      );

      if (!mounted) return;
      setState(() {
        _localPath = path;
        _ready = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _ready = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('training.pdf_download_failed'))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _downloading = false;
          _progress = 0;
        });
      }
    }
  }

  Future<void> _openLocalPdf() async {
    final localPath = _localPath;
    if (localPath == null || localPath.isEmpty) {
      await _preparePdf();
      return;
    }

    if (!_ready || _downloading) return;

    try {
      var opened = false;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        opened = await openLocalPdf(localPath);
      } else if (!kIsWeb && !_savedToDownloads) {
        final saved = await saveFileToDownloads(
          path: localPath,
          filename: '${widget.module.title}.pdf',
          mimeType: DownloadMime.pdf,
        );
        _savedToDownloads = true;
        opened = saved.opened;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                tr(
                  'training.saved_to',
                  namedArgs: {'location': saved.location},
                ),
              ),
            ),
          );
        }
      } else {
        opened = await openLocalPdf(localPath);
      }
      if (!mounted) return;
      if (opened) {
        widget.onOpened?.call();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('training.pdf_open_chooser_hint'))),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('training.pdf_open_failed'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sizeLabel = _formattedSize;
    final statusText = _downloading
        ? tr('training.pdf_downloading')
        : _ready
        ? tr('training.pdf_open_hint')
        : tr('training.pdf_download_failed');

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.pageHorizontalPadding),
      child: Material(
        color: const Color(0xFFFFFCF5),
        shape: const NeoLedgeBorder(
          side: BorderSide(color: Color(0xFFE5EAF2), width: 2),
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
        child: InkWell(
          onTap: _ready && !_downloading ? _openLocalPdf : null,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: AppColors.primaryDark,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.module.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _displayFileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          if (sizeLabel != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              sizeLabel,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(
                      _downloading
                          ? Icons.hourglass_top_rounded
                          : _ready
                          ? Icons.open_in_new_rounded
                          : Icons.download_rounded,
                      color: AppColors.primaryDark,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  statusText,
                  style: TextStyle(
                    color: _downloading || _ready
                        ? AppColors.primaryDark
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                if (_downloading) ...[
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: _progress > 0 ? _progress.clamp(0, 1) : null,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
