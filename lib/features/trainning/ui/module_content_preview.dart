import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../model/training_models.dart';
import '../widgets/secure_pdf_reader.dart';
import '../widgets/secure_video_player.dart';
import 'audio_module/audio_lesson_player.dart';
import 'text_module/text_article_reader.dart';
import 'video_lesson_tip.dart';

/// Read-only module content renderer for admin preview (no completion tracking).
class ModuleContentPreview extends ConsumerStatefulWidget {
  const ModuleContentPreview({
    super.key,
    required this.module,
    this.courseId,
  });

  final ModuleModel module;
  final String? courseId;

  @override
  ConsumerState<ModuleContentPreview> createState() =>
      _ModuleContentPreviewState();
}

class _ModuleContentPreviewState extends ConsumerState<ModuleContentPreview> {
  VideoPlayerController? _videoController;
  AudioPlayer? _audioPlayer;
  StreamSubscription<PlayerState>? _audioStateSub;
  StreamSubscription<Duration>? _audioPositionSub;
  StreamSubscription<Duration?>? _audioDurationSub;
  Duration _audioPosition = Duration.zero;
  Duration _audioDuration = Duration.zero;
  String? _pdfFilePath;
  bool _initializing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_preparePlayers());
  }

  @override
  void didUpdateWidget(covariant ModuleContentPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.module.id != widget.module.id) {
      unawaited(_disposePlayers().then((_) => _preparePlayers()));
    }
  }

  @override
  void dispose() {
    unawaited(_disposePlayers());
    super.dispose();
  }

  Future<void> _disposePlayers() async {
    await _audioStateSub?.cancel();
    await _audioPositionSub?.cancel();
    await _audioDurationSub?.cancel();
    await _audioPlayer?.dispose();
    _audioPlayer = null;
    await _videoController?.dispose();
    _videoController = null;
  }

  Future<void> _preparePlayers() async {
    final module = widget.module;
    if (module.type == 'TEXT_ARTICLE') return;

    setState(() {
      _initializing = true;
      _error = null;
      _pdfFilePath = null;
    });

    try {
      if (!module.hasFile && module.type != 'PDF_DOC') {
        if (mounted) {
          setState(
            () => _error = tr(module.unavailableContentMessageKey),
          );
        }
        return;
      }

      if (module.type == 'VIDEO_MP4' && !module.usesSignedEmbed) {
        final url = module.resourceUrl!;
        final controller = VideoPlayerController.networkUrl(Uri.parse(url));
        await controller.initialize();
        if (!mounted) {
          await controller.dispose();
          return;
        }
        setState(() => _videoController = controller);
      } else if (module.type == 'AUDIO_MP3') {
        final url = module.resourceUrl!;
        final player = AudioPlayer();
        await player.setUrl(url);
        _audioStateSub = player.playerStateStream.listen((_) {
          if (mounted) setState(() {});
        });
        _audioPositionSub = player.positionStream.listen((position) {
          if (mounted) setState(() => _audioPosition = position);
        });
        _audioDurationSub = player.durationStream.listen((duration) {
          if (mounted) {
            setState(() => _audioDuration = duration ?? Duration.zero);
          }
        });
        if (!mounted) {
          await player.dispose();
          return;
        }
        setState(() => _audioPlayer = player);
      } else if (module.type == 'PDF_DOC' && !kIsWeb) {
        final courseId = widget.courseId;
        if (courseId == null || courseId.isEmpty || !module.hasFile) {
          if (mounted) {
            setState(() => _error = tr('training.module_pdf_not_ready'));
          }
          return;
        }
        _pdfFilePath = await ref
            .read(mediaCacheServiceProvider)
            .getOrDownloadModuleAsset(
              courseId: courseId,
              module: module,
              remoteUrl: module.resourceUrl!,
            );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = tr('training.module_load_error'));
      }
    } finally {
      if (mounted) setState(() => _initializing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final module = widget.module;
    final text = module.textContent?.trim() ?? '';

    if (module.type == 'TEXT_ARTICLE') {
      return TextArticleReader(
        markdown: text.isEmpty ? tr('admin.courses_empty_text_preview') : text,
      );
    }

    if (_initializing) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return _errorBox(_error!);
    }

    switch (module.type) {
      case 'VIDEO_MP4':
        return _buildVideo(module);
      case 'AUDIO_MP3':
        return _buildAudio(module);
      case 'PDF_DOC':
        return _buildPdf(module);
      default:
        return _errorBox(tr('admin.courses_unsupported_module_type'));
    }
  }

  Widget _buildVideo(ModuleModel module) {
    if (module.usesSignedEmbed) {
      final resourceUrl = module.resourceUrl;
      if (!module.isAssetReady || resourceUrl == null || resourceUrl.isEmpty) {
        return _errorBox(tr('training.module_secure_video_processing'));
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SecureVideoPlayer(
            title: module.title,
            embedUrl: resourceUrl,
            onCompleted: ({durationSeconds, positionSeconds, timeSpentSeconds}) =>
                Future.value(true),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.pageHorizontalPadding,
            ),
            child: const VideoLessonTip(),
          ),
        ],
      );
    }

    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) {
      return _errorBox(tr('training.module_video_init_error'));
    }

    return SecureVideoPlayer(
      title: module.title,
      controller: controller,
      onCompleted: ({durationSeconds, positionSeconds, timeSpentSeconds}) =>
          Future.value(true),
    );
  }

  Widget _buildAudio(ModuleModel module) {
    final player = _audioPlayer;
    if (player == null) {
      return _errorBox(tr('training.module_no_file_url'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.pageHorizontalPadding),
          child: AudioLessonPlayer(
            position: _audioPosition,
            duration: _audioDuration,
            isPlaying: player.playing,
            onSeek: (value) => player.seek(Duration(milliseconds: value.toInt())),
            onPlayPause: () async {
              if (player.playing) {
                await player.pause();
              } else {
                await player.play();
              }
              if (mounted) setState(() {});
            },
            onRestart: () => player.seek(Duration.zero),
          ),
        ),
      ],
    );
  }

  Widget _buildPdf(ModuleModel module) {
    final sourceUrl = module.resourceUrl;
    if (!kIsWeb && _pdfFilePath == null) {
      return _errorBox(tr('training.module_pdf_not_ready'));
    }
    if (kIsWeb && (sourceUrl == null || sourceUrl.isEmpty)) {
      return _errorBox(tr('training.module_pdf_not_ready'));
    }

    return SecurePdfReader(
      filePath: kIsWeb ? null : _pdfFilePath!,
      sourceUrl: kIsWeb ? sourceUrl : null,
      title: module.title,
      onPageChanged:
          ({
            required pageNumber,
            required pagesViewed,
            required totalPages,
          }) {},
    );
  }

  Widget _errorBox(String message) => Container(
    width: double.infinity,
    margin: EdgeInsets.symmetric(horizontal: context.pageHorizontalPadding),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, color: Colors.red.shade700),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              color: Colors.red.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
