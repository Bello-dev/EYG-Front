import 'dart:async';

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';

class ModuleDetailView extends ConsumerStatefulWidget {
  const ModuleDetailView({
    required this.courseId,
    required this.moduleId,
    this.sectionId,
    super.key,
  });

  final String courseId;
  final String moduleId;
  final String? sectionId;

  @override
  ConsumerState<ModuleDetailView> createState() => _ModuleDetailViewState();
}

class _ModuleDetailViewState extends ConsumerState<ModuleDetailView> {
  String? _preparedModuleId;
  String? _contentError;

  // Scroll controller to detect end of text articles
  final ScrollController _scrollController = ScrollController();

  VideoPlayerController? _videoController;
  VoidCallback? _videoListener;
  AudioPlayer? _audioPlayer;
  StreamSubscription<PlayerState>? _audioStateSub;
  Duration _audioPosition = Duration.zero;
  Duration _audioDuration = Duration.zero;
  String? _pdfFilePath;
  final Set<int> _pdfPagesViewed = <int>{};
  DateTime? _moduleOpenedAt;
  bool _isPreparingInlineContent = false;
  bool _localCompleted = false;
  bool _completionSubmissionInFlight = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final notifier = ref.read(trainingProvider.notifier);
      final state = ref.read(trainingProvider);
      if (state.selectedCourse?.id != widget.courseId) {
        await notifier.loadCourseDetail(widget.courseId);
      }
      if (widget.sectionId != null) {
        notifier.setActiveSection(widget.sectionId!);
      }
      await notifier.saveModuleProgress(
        courseId: widget.courseId,
        moduleId: widget.moduleId,
      );
    });

    _scrollController.addListener(() {
      final course = ref.read(trainingProvider).selectedCourse;
      final module = _findModule(course, widget.moduleId, widget.sectionId);
      if (module == null) return;
      if (module.type == 'TEXT_ARTICLE' && _scrollController.hasClients) {
        final pos = _scrollController.position;
        if (pos.maxScrollExtent > 0 && pos.pixels >= pos.maxScrollExtent) {
          _onContentCompleted(
            module,
            scrollPercent: 100,
            timeSpentSeconds: _elapsedModuleSeconds(minimum: 20),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    if (_videoListener != null) {
      _videoController?.removeListener(_videoListener!);
    }
    _videoController?.dispose();
    _audioStateSub?.cancel();
    _audioPlayer?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final course = state.selectedCourse;
    final section = _findSection(course, widget.sectionId, widget.moduleId);
    final module = _findModule(course, widget.moduleId, widget.sectionId);

    if (module != null && _preparedModuleId != module.id) {
      _preparedModuleId = module.id;
      Future.microtask(() => _prepareInlineContent(module));
    }

    if (state.isLoading && course == null) {
      return const Scaffold(body: CourseDetailSkeleton());
    }

    if (state.errorMessage != null && course == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('training.module_fallback'))),
        body: ErrorStateWidget(
          message: state.errorMessage!,
          onRetry: () => ref
              .read(trainingProvider.notifier)
              .loadCourseDetail(widget.courseId),
        ),
      );
    }

    if (course == null || module == null) {
      return Scaffold(
        body: EmptyStateWidget(
          title: tr('training.module_not_found_title'),
          subtitle: tr('training.module_not_found_subtitle'),
          icon: Icons.menu_book_outlined,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(module.title),
        backgroundColor: AppColors.background,
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.background,
              AppColors.surfaceTint,
              AppColors.backgroundWarm,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: context.listPagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(module: module, sectionTitle: section?.title),
                    const SizedBox(height: 16),
                    _buildModuleContent(context, module),
                  ],
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryDeep,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryDeep.withValues(alpha: 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final prev = ref
                            .read(trainingProvider.notifier)
                            .prevModuleRef(module.id);
                        if (prev == null) return;
                        context.push(
                          RoutePaths.moduleDetailPath(
                            widget.courseId,
                            prev['moduleId']!,
                            sectionId: prev['sectionId'],
                          ),
                        );
                      },
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: Text(tr('training.module_prev')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.white,
                        side: BorderSide(
                          color: AppColors.white.withValues(alpha: 0.32),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed:
                          (state.completedModuleIds.contains(module.id) ||
                              _localCompleted)
                          ? () {
                              final next = ref
                                  .read(trainingProvider.notifier)
                                  .nextModuleRef(module.id);
                              if (next == null) return;
                              context.push(
                                RoutePaths.moduleDetailPath(
                                  widget.courseId,
                                  next['moduleId']!,
                                  sectionId: next['sectionId'],
                                ),
                              );
                            }
                          : null,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: Text(tr('training.module_next')),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.white,
                        foregroundColor: AppColors.primaryDeep,
                        disabledBackgroundColor: AppColors.white.withValues(
                          alpha: 0.18,
                        ),
                        disabledForegroundColor: AppColors.white.withValues(
                          alpha: 0.5,
                        ),
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  SectionModel? _findSection(
    CourseModel? course,
    String? sectionId,
    String moduleId,
  ) {
    if (course == null) {
      return null;
    }
    if (sectionId != null) {
      for (final section in course.sections) {
        if (section.id == sectionId) {
          return section;
        }
      }
    }
    for (final section in course.sections) {
      if (section.modules.any((module) => module.id == moduleId)) {
        return section;
      }
    }
    return null;
  }

  ModuleModel? _findModule(
    CourseModel? course,
    String moduleId,
    String? sectionId,
  ) {
    if (course == null) {
      return null;
    }
    if (sectionId != null) {
      for (final section in course.sections) {
        if (section.id == sectionId) {
          for (final module in section.modules) {
            if (module.id == moduleId) {
              return module;
            }
          }
        }
      }
    }
    for (final section in course.sections) {
      for (final module in section.modules) {
        if (module.id == moduleId) {
          return module;
        }
      }
    }
    return null;
  }

  Widget _buildHeader({
    required ModuleModel module,
    required String? sectionTitle,
  }) {
    final color = _moduleColor(module.type);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryDeep, color.withValues(alpha: 0.92)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -38,
            child: Container(
              height: 124,
              width: 124,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _moduleIcon(module.type),
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      _moduleLabel(module.type),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                module.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w900,
                  height: 1.12,
                ),
              ),
              if (sectionTitle != null) ...[
                const SizedBox(height: 9),
                Text(
                  sectionTitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (module.durationMinutes != null)
                    _MetaChip(
                      label: tr(
                        'training.module_estimated_minutes',
                        namedArgs: {
                          'minutes': '${module.durationMinutes}',
                        },
                      ),
                    ),
                  if (module.fileSize > 0)
                    _MetaChip(label: _readableFileSize(module.fileSize)),
                  if (module.isAssetReady) _MetaChip(label: tr('training.module_ready')),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModuleContent(BuildContext context, ModuleModel module) {
    final text = module.textContent?.trim() ?? '';
    if (module.type == 'TEXT_ARTICLE') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
        ),
        child: SelectableText.rich(
          _buildMarkdownTextSpan(
            context,
            text.isNotEmpty
                ? text
                : tr('training.module_no_text'),
          ),
          style: TextStyle(
            color: Colors.grey.shade800,
            height: 1.6,
            fontSize: 15,
          ),
        ),
      );
    }

    if (_contentError != null) {
      return _buildContentError(module, _contentError!);
    }

    if (_isPreparingInlineContent) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    switch (module.type) {
      case 'VIDEO_MP4':
        return _buildVideoInline(module);
      case 'AUDIO_MP3':
        return _buildAudioInline(module);
      case 'PDF_DOC':
        return _buildPdfInline(module);
      default:
        return _buildGenericFallback(module);
    }
  }

  Widget _buildVideoInline(ModuleModel module) {
    if (module.usesSignedEmbed) {
      return _buildSignedVideoAccess(module);
    }

    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) {
      return _buildContentError(module, tr('training.module_video_init_error'));
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: controller.value.aspectRatio == 0
                ? 16 / 9
                : controller.value.aspectRatio,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: VideoPlayer(controller),
            ),
          ),
          const SizedBox(height: 10),
          VideoProgressIndicator(
            controller,
            allowScrubbing: true,
            colors: VideoProgressColors(
              playedColor: AppColors.primary,
              bufferedColor: Colors.grey.shade400,
              backgroundColor: Colors.grey.shade200,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilledButton.icon(
                onPressed: () {
                  if (controller.value.isPlaying) {
                    controller.pause();
                  } else {
                    controller.play();
                  }
                  setState(() {});
                },
                icon: Icon(
                  controller.value.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
                label: Text(
                  controller.value.isPlaying
                      ? tr('training.module_pause')
                      : tr('training.module_play'),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _formatDuration(controller.value.position),
                style: TextStyle(color: Colors.grey.shade700),
              ),
              Text(
                ' / ${_formatDuration(controller.value.duration)}',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSignedVideoAccess(ModuleModel module) {
    final resourceUrl = module.resourceUrl;
    final durationSeconds = _estimatedDurationSeconds(module);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_open_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr('training.module_secure_video_title'),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            module.isAssetReady
                ? tr('training.module_secure_video_ready')
                : tr('training.module_secure_video_processing'),
            style: TextStyle(color: Colors.grey.shade700, height: 1.4),
          ),
          if (resourceUrl != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: module.isAssetReady
                  ? () async {
                      final opened = await _openExternal(resourceUrl);
                      if (!opened) return;
                      await _onContentCompleted(
                        module,
                        positionSeconds: durationSeconds,
                        durationSeconds: durationSeconds,
                        timeSpentSeconds: durationSeconds,
                      );
                    }
                  : null,
              icon: const Icon(Icons.play_circle_outline_rounded),
              label: Text(tr('training.module_open_secure_video')),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAudioInline(ModuleModel module) {
    final hasDuration = _audioDuration.inMilliseconds > 0;
    final maxMs = hasDuration ? _audioDuration.inMilliseconds.toDouble() : 1.0;
    final currentMs = _audioPosition.inMilliseconds
        .clamp(0, maxMs.toInt())
        .toDouble();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('training.module_audio_lesson'),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Slider(
            value: currentMs,
            max: maxMs,
            onChanged: hasDuration
                ? (value) {
                    _audioPlayer?.seek(Duration(milliseconds: value.toInt()));
                  }
                : null,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_formatDuration(_audioPosition)),
              Text(_formatDuration(_audioDuration)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilledButton.icon(
                onPressed: () async {
                  final player = _audioPlayer;
                  if (player == null) return;
                  if (player.playing) {
                    await player.pause();
                  } else {
                    await player.play();
                  }
                  if (mounted) {
                    setState(() {});
                  }
                },
                icon: Icon(
                  _audioPlayer?.playing == true
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
                label: Text(
                  _audioPlayer?.playing == true
                      ? tr('training.module_pause')
                      : tr('training.module_play'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _audioPlayer?.seek(Duration.zero),
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(tr('training.module_restart')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPdfInline(ModuleModel module) {
    if (_pdfFilePath == null) {
      return _buildContentError(module, tr('training.module_pdf_not_ready'));
    }

    return Container(
      width: double.infinity,
      height: 560,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: PDFView(
          filePath: _pdfFilePath,
          onRender: (pages) {
            if (!mounted || pages == null || pages <= 0) return;
            _pdfPagesViewed.add(1);
          },
          onPageChanged: (page, total) {
            if (!mounted || page == null || total == null) return;
            final pageNumber = page + 1;
            _pdfPagesViewed.add(pageNumber);
            if (total > 0 && pageNumber == total) {
              _onContentCompleted(
                module,
                lastPageViewed: pageNumber,
                totalPages: total,
                pagesViewed: _pdfPagesViewed.toList()..sort(),
                timeSpentSeconds: _elapsedModuleSeconds(minimum: total * 2),
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildContentError(ModuleModel module, String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: TextStyle(
            color: Colors.red.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (module.hasFile) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _openExternal(module.resourceUrl!),
            icon: const Icon(Icons.open_in_new_rounded),
            label: Text(tr('training.module_open_externally')),
          ),
        ],
      ],
    ),
  );

  Widget _buildGenericFallback(ModuleModel module) {
    final hasFile = module.hasFile;
    final resourceUrl = module.resourceUrl;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_moduleIcon(module.type), color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _moduleContentHint(module.type),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hasFile
                ? tr('training.module_unsupported_inline')
                : tr('training.module_no_resource_url'),
            style: TextStyle(color: Colors.grey.shade700, height: 1.4),
          ),
          if (hasFile) ...[
            const SizedBox(height: 12),
            SelectableText(
              resourceUrl!,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _openExternal(resourceUrl),
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(tr('training.module_open_resource')),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _prepareInlineContent(ModuleModel module) async {
    await _videoController?.dispose();
    _videoController = null;
    await _audioPlayer?.dispose();
    _audioPlayer = null;

    setState(() {
      _contentError = null;
      _pdfFilePath = null;
      _pdfPagesViewed.clear();
      _audioPosition = Duration.zero;
      _audioDuration = Duration.zero;
      _moduleOpenedAt = DateTime.now();
      _isPreparingInlineContent = module.type != 'TEXT_ARTICLE';
    });

    if (module.type == 'TEXT_ARTICLE') {
      return;
    }

    if (!module.hasFile) {
      setState(() {
        _contentError = tr('training.module_no_file_url');
        _isPreparingInlineContent = false;
      });
      return;
    }

    if (module.type == 'VIDEO_MP4' && module.usesSignedEmbed) {
      setState(() {
        _isPreparingInlineContent = false;
      });
      return;
    }

    try {
      final resourceUrl = module.resourceUrl!;
      final uri = Uri.parse(resourceUrl);

      if (module.type == 'VIDEO_MP4') {
        final controller = VideoPlayerController.networkUrl(uri);
        await controller.initialize();
        await controller.setLooping(false);
        _videoController = controller;
        // attach listener to detect end-of-playback
        _videoListener = () {
          try {
            if (!mounted) return;
            final c = _videoController;
            if (c == null || !c.value.isInitialized) return;
            final pos = c.value.position;
            final dur = c.value.duration;
            if (dur.inMilliseconds > 0 &&
                pos >= dur - const Duration(seconds: 1)) {
              _onContentCompleted(
                module,
                positionSeconds: dur.inSeconds,
                durationSeconds: dur.inSeconds,
                timeSpentSeconds: _elapsedModuleSeconds(),
              );
            }
          } catch (_) {}
        };
        controller.addListener(_videoListener!);
      } else if (module.type == 'AUDIO_MP3') {
        final player = AudioPlayer();
        await player.setUrl(resourceUrl);
        player.positionStream.listen((position) {
          if (!mounted) return;
          setState(() {
            _audioPosition = position;
          });
        });
        player.durationStream.listen((duration) {
          if (!mounted) return;
          setState(() {
            _audioDuration = duration ?? Duration.zero;
          });
        });
        _audioPlayer = player;
        // listen for completion events
        _audioStateSub = player.playerStateStream.listen((playerState) {
          try {
            final processing = playerState.processingState;
            if (processing == ProcessingState.completed) {
              final durationSeconds = _audioDuration.inSeconds > 0
                  ? _audioDuration.inSeconds
                  : _estimatedDurationSeconds(module);
              _onContentCompleted(
                module,
                positionSeconds: durationSeconds,
                durationSeconds: durationSeconds,
                timeSpentSeconds: _elapsedModuleSeconds(),
              );
            }
          } catch (_) {}
        });
      } else if (module.type == 'PDF_DOC') {
        final tempDir = await getTemporaryDirectory();
        final path =
            '${tempDir.path}/lms_${module.id}_${DateTime.now().millisecondsSinceEpoch}.pdf';
        await Dio().download(resourceUrl, path);
        _pdfFilePath = path;
      }
    } catch (e) {
      _contentError = tr(
        'training.module_load_error',
        namedArgs: {'error': '$e'},
      );
    }

    if (mounted) {
      setState(() {
        _isPreparingInlineContent = false;
      });
    }
  }

  Future<void> _onContentCompleted(
    ModuleModel module, {
    int? positionSeconds,
    int? durationSeconds,
    int? lastPageViewed,
    int? totalPages,
    List<int>? pagesViewed,
    int? scrollPercent,
    int? timeSpentSeconds,
  }) async {
    if (_localCompleted || _completionSubmissionInFlight) return;
    _completionSubmissionInFlight = true;
    // persist to backend and refresh state
    final completedNow = await ref
        .read(trainingProvider.notifier)
        .saveModuleProgress(
          courseId: widget.courseId,
          moduleId: module.id,
          positionSeconds: positionSeconds,
          durationSeconds: durationSeconds,
          lastPageViewed: lastPageViewed,
          totalPages: totalPages,
          pagesViewed: pagesViewed,
          scrollPercent: scrollPercent,
          timeSpentSeconds: timeSpentSeconds,
        );
    if (!mounted) return;
    _completionSubmissionInFlight = false;
    if (completedNow) {
      _localCompleted = true;
    }
    setState(() {});
    if (completedNow) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('training.module_completed'))));
    }
  }

  Future<bool> _openExternal(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('training.module_invalid_url'))));
      return false;
    }

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('training.module_open_failed'))),
      );
    }
    return opened;
  }

  int _estimatedDurationSeconds(ModuleModel module) {
    final minutes = module.durationMinutes;
    if (minutes != null && minutes > 0) {
      return minutes * 60;
    }
    return 10 * 60;
  }

  int _elapsedModuleSeconds({int minimum = 1}) {
    final openedAt = _moduleOpenedAt;
    if (openedAt == null) {
      return minimum;
    }
    final elapsed = DateTime.now().difference(openedAt).inSeconds;
    return elapsed < minimum ? minimum : elapsed;
  }

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String _moduleLabel(String type) {
    switch (type) {
      case 'VIDEO_MP4':
        return tr('training.module_type_video_lesson');
      case 'AUDIO_MP3':
        return tr('training.module_type_audio_lesson');
      case 'PDF_DOC':
        return tr('training.module_type_pdf_handout');
      case 'TEXT_ARTICLE':
        return tr('training.module_type_text_lesson');
      default:
        return type;
    }
  }

  String _moduleContentHint(String type) {
    switch (type) {
      case 'VIDEO_MP4':
        return tr('training.module_hint_video');
      case 'AUDIO_MP3':
        return tr('training.module_hint_audio');
      case 'PDF_DOC':
        return tr('training.module_hint_pdf');
      default:
        return tr('training.module_hint_default');
    }
  }

  IconData _moduleIcon(String type) {
    switch (type) {
      case 'VIDEO_MP4':
        return Icons.ondemand_video_rounded;
      case 'AUDIO_MP3':
        return Icons.headphones_rounded;
      case 'PDF_DOC':
        return Icons.picture_as_pdf_rounded;
      case 'TEXT_ARTICLE':
        return Icons.article_rounded;
      default:
        return Icons.menu_book_rounded;
    }
  }

  Color _moduleColor(String type) {
    switch (type) {
      case 'VIDEO_MP4':
        return Colors.red.shade600;
      case 'AUDIO_MP3':
        return Colors.deepPurple.shade500;
      case 'PDF_DOC':
        return Colors.orange.shade700;
      case 'TEXT_ARTICLE':
        return AppColors.integrity;
      default:
        return AppColors.primary;
    }
  }

  String _readableFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    final kb = bytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(1)} KB';
    }
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} MB';
  }

  TextSpan _buildMarkdownTextSpan(BuildContext context, String markdown) {
    final theme = Theme.of(context);
    final baseStyle = TextStyle(
      color: Colors.grey.shade800,
      height: 1.6,
      fontSize: 15,
    );
    final headingStyle =
        theme.textTheme.titleLarge?.copyWith(
          color: Colors.grey.shade900,
          fontWeight: FontWeight.w700,
        ) ??
        const TextStyle(fontSize: 20, fontWeight: FontWeight.w700);

    final spans = <InlineSpan>[];
    final lines = markdown.replaceAll('\r\n', '\n').split('\n');

    for (var index = 0; index < lines.length; index++) {
      final line = lines[index];
      if (line.trim().isEmpty) {
        spans.add(const TextSpan(text: '\n'));
        continue;
      }

      final headingMatch = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(line);
      if (headingMatch != null) {
        final level = headingMatch.group(1)!.length;
        final content = headingMatch.group(2) ?? '';
        spans.add(
          TextSpan(
            text: '',
            style: headingStyle.copyWith(
              fontSize: [22.0, 20.0, 18.0, 17.0, 16.0, 15.0][level - 1],
            ),
            children: [
              TextSpan(text: content, style: headingStyle),
              const TextSpan(text: '\n'),
            ],
          ),
        );
        continue;
      }

      final bulletMatch = RegExp(r'^([-*+])\s+(.*)$').firstMatch(line);
      if (bulletMatch != null) {
        spans.add(
          TextSpan(
            children: [
              const TextSpan(text: '• '),
              ..._parseInlineMarkdown(
                bulletMatch.group(2) ?? '',
                baseStyle,
                theme,
              ),
              const TextSpan(text: '\n'),
            ],
            style: baseStyle,
          ),
        );
        continue;
      }

      final orderedMatch = RegExp(r'^(\d+)\.\s+(.*)$').firstMatch(line);
      if (orderedMatch != null) {
        spans.add(
          TextSpan(
            children: [
              TextSpan(text: '${orderedMatch.group(1)}. '),
              ..._parseInlineMarkdown(
                orderedMatch.group(2) ?? '',
                baseStyle,
                theme,
              ),
              const TextSpan(text: '\n'),
            ],
            style: baseStyle,
          ),
        );
        continue;
      }

      final quoteMatch = RegExp(r'^>\s+(.*)$').firstMatch(line);
      if (quoteMatch != null) {
        spans.add(
          TextSpan(
            style: baseStyle.copyWith(
              fontStyle: FontStyle.italic,
              color: Colors.grey.shade700,
            ),
            children: [
              const TextSpan(text: '“'),
              ..._parseInlineMarkdown(
                quoteMatch.group(1) ?? '',
                baseStyle.copyWith(
                  fontStyle: FontStyle.italic,
                  color: Colors.grey.shade700,
                ),
                theme,
              ),
              const TextSpan(text: '”\n'),
            ],
          ),
        );
        continue;
      }

      spans.addAll([
        ..._parseInlineMarkdown(line, baseStyle, theme),
        const TextSpan(text: '\n'),
      ]);

      if (index != lines.length - 1) {
        spans.add(const TextSpan(text: '\n'));
      }
    }

    return TextSpan(style: baseStyle, children: spans);
  }

  List<InlineSpan> _parseInlineMarkdown(
    String text,
    TextStyle baseStyle,
    ThemeData theme,
  ) {
    final spans = <InlineSpan>[];
    var remaining = text;

    while (remaining.isNotEmpty) {
      final codeIndex = remaining.indexOf('`');
      final strongIndex = remaining.indexOf('**');
      final linkIndex = remaining.indexOf('[');
      final italicIndex = remaining.indexOf('*');

      final candidates = <int>[
        if (codeIndex >= 0) codeIndex,
        if (strongIndex >= 0) strongIndex,
        if (linkIndex >= 0) linkIndex,
        if (italicIndex >= 0) italicIndex,
      ];

      if (candidates.isEmpty) {
        spans.add(TextSpan(text: remaining));
        break;
      }

      final nextIndex = candidates.reduce((a, b) => a < b ? a : b);
      if (nextIndex > 0) {
        spans.add(TextSpan(text: remaining.substring(0, nextIndex)));
        remaining = remaining.substring(nextIndex);
        continue;
      }

      if (remaining.startsWith('**')) {
        final endIndex = remaining.indexOf('**', 2);
        if (endIndex > 2) {
          spans.add(
            TextSpan(
              text: remaining.substring(2, endIndex),
              style: baseStyle.copyWith(fontWeight: FontWeight.w700),
            ),
          );
          remaining = remaining.substring(endIndex + 2);
          continue;
        }
      }

      if (remaining.startsWith('`')) {
        final endIndex = remaining.indexOf('`', 1);
        if (endIndex > 1) {
          spans.add(
            TextSpan(
              text: remaining.substring(1, endIndex),
              style: baseStyle.copyWith(
                fontFamily: 'monospace',
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
          );
          remaining = remaining.substring(endIndex + 1);
          continue;
        }
      }

      if (remaining.startsWith('[')) {
        final closeBracket = remaining.indexOf(']');
        final openParen = closeBracket >= 0
            ? remaining.indexOf('(', closeBracket)
            : -1;
        final closeParen = openParen >= 0
            ? remaining.indexOf(')', openParen)
            : -1;
        if (closeBracket > 0 &&
            openParen == closeBracket + 1 &&
            closeParen > openParen) {
          final label = remaining.substring(1, closeBracket);
          final url = remaining.substring(openParen + 1, closeParen);
          spans.add(
            TextSpan(
              text: label,
              style: baseStyle.copyWith(
                color: AppColors.primary,
                decoration: TextDecoration.underline,
              ),
            ),
          );
          spans.add(TextSpan(text: ' ($url)'));
          remaining = remaining.substring(closeParen + 1);
          continue;
        }
      }

      if (remaining.startsWith('*')) {
        final endIndex = remaining.indexOf('*', 1);
        if (endIndex > 1) {
          spans.add(
            TextSpan(
              text: remaining.substring(1, endIndex),
              style: baseStyle.copyWith(fontStyle: FontStyle.italic),
            ),
          );
          remaining = remaining.substring(endIndex + 1);
          continue;
        }
      }

      spans.add(TextSpan(text: remaining[0]));
      remaining = remaining.substring(1);
    }

    return spans;
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
    ),
  );
}
