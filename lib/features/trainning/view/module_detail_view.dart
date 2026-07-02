import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:video_player/video_player.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';
import '../training_completion.dart';
import '../ui/primary_cta_bar.dart';
import '../ui/progress_pill.dart';
import '../ui/video_lesson_tip.dart';
import '../widgets/secure_pdf_reader.dart';
import '../widgets/secure_video_player.dart';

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
  ModuleModel? _preparedModule;
  ModuleProgressModel? _moduleProgress;
  String? _contentError;

  // Scroll controller to detect end of text articles
  final ScrollController _scrollController = ScrollController();

  VideoPlayerController? _videoController;
  VoidCallback? _videoListener;
  AudioPlayer? _audioPlayer;
  StreamSubscription<PlayerState>? _audioStateSub;
  StreamSubscription<Duration>? _audioPositionSub;
  StreamSubscription<Duration?>? _audioDurationSub;
  Duration _audioPosition = Duration.zero;
  Duration _audioDuration = Duration.zero;
  final Set<int> _pdfPagesViewed = <int>{};
  DateTime? _moduleOpenedAt;
  int _lastPlaybackPositionSaveSecond = 0;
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
        timeSpentSeconds: 1,
      );
      await notifier.syncModuleProgress(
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
    _audioPositionSub?.cancel();
    _audioDurationSub?.cancel();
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

    final activeModule = _preparedModule?.id == module.id
        ? _preparedModule!
        : module;
    _moduleProgress = state.progressByModuleId[activeModule.id];
    final savedProgress = _moduleProgress;
    final canContinue =
        state.completedModuleIds.contains(module.id) ||
        _localCompleted ||
        (savedProgress?.isCompleted ?? false);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(activeModule.title),
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.go(RoutePaths.courseDetailPath(widget.courseId)),
        ),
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
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(
                      module: activeModule,
                      sectionTitle: section?.title,
                    ),
                    const SizedBox(height: 16),
                    _buildModuleContent(context, activeModule),
                  ],
                ),
              ),
            ),
            PrimaryCTABar(
              label: _nextActionGoesToQuiz(state, activeModule, section)
                  ? tr('training.module_take_quiz')
                  : tr('training.module_next'),
              enabled: canContinue,
              onPressed: canContinue
                  ? () => _handleNextAction(
                        state: state,
                        activeModule: activeModule,
                        section: section,
                      )
                  : null,
              leading: _PrevMiniButton(
                onPressed: () {
                  final prev = ref
                      .read(trainingProvider.notifier)
                      .prevModuleRef(activeModule.id);
                  if (prev == null) return;
                  context.push(
                    RoutePaths.moduleDetailPath(
                      widget.courseId,
                      prev['moduleId']!,
                      sectionId: prev['sectionId'],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _nextActionGoesToQuiz(
    TrainingState state,
    ModuleModel activeModule,
    SectionModel? section,
  ) {
    if (section == null || section.quiz == null) return false;
    if (state.progress?.sectionQuizzesPassed[section.id] == true) return false;
    final currentIndex = section.modules.indexWhere(
      (module) => module.id == activeModule.id,
    );
    if (currentIndex < 0 || currentIndex != section.modules.length - 1) {
      return false;
    }
    return section.modules.every(
      (module) =>
          module.id == activeModule.id ||
          state.completedModuleIds.contains(module.id),
    );
  }

  void _handleNextAction({
    required TrainingState state,
    required ModuleModel activeModule,
    required SectionModel? section,
  }) {
    if (_nextActionGoesToQuiz(state, activeModule, section)) {
      context.push(
        RoutePaths.quizPath(widget.courseId, sectionId: section!.id),
      );
      return;
    }

    final next = ref
        .read(trainingProvider.notifier)
        .nextModuleRef(activeModule.id);
    if (next == null) {
      context.go(RoutePaths.courseDetailPath(widget.courseId));
      return;
    }
    context.push(
      RoutePaths.moduleDetailPath(
        widget.courseId,
        next['moduleId']!,
        sectionId: next['sectionId'],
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
    final compact = MediaQuery.sizeOf(context).width < 380;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
        vertical: compact ? 16 : 22,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryDeep, color.withValues(alpha: 0.92)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: compact ? -22 : -30,
            top: compact ? -28 : -38,
            child: Container(
              height: compact ? 98 : 124,
              width: compact ? 98 : 124,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!compact)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ProgressPill(
                      label: _moduleLabel(module.type),
                      icon: _moduleIcon(module.type),
                    ),
                    if (sectionTitle != null)
                      ProgressPill(
                        label: sectionTitle,
                        icon: Icons.layers_rounded,
                      ),
                    if (module.durationMinutes != null)
                      ProgressPill(
                        label: tr(
                          'training.module_estimated_minutes',
                          namedArgs: {'minutes': '${module.durationMinutes}'},
                        ),
                        icon: Icons.schedule_rounded,
                      ),
                    if (module.fileSize > 0)
                      ProgressPill(
                        label: _readableFileSize(module.fileSize),
                        icon: Icons.storage_rounded,
                      ),
                    if (module.isAssetReady)
                      ProgressPill(
                        label: tr('training.module_ready'),
                        icon: Icons.verified_rounded,
                        tone: ProgressPillTone.success,
                      ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ProgressPill(
                          label: _moduleLabel(module.type),
                          icon: _moduleIcon(module.type),
                        ),
                        if (module.isAssetReady)
                          ProgressPill(
                            label: tr('training.module_ready'),
                            icon: Icons.verified_rounded,
                            tone: ProgressPillTone.success,
                          ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (sectionTitle != null && sectionTitle.trim().isNotEmpty)
                            ProgressPill(
                              label: sectionTitle,
                              icon: Icons.layers_rounded,
                            ),
                          if (module.durationMinutes != null)
                            ProgressPill(
                              label: tr(
                                'training.module_estimated_minutes',
                                namedArgs: {
                                  'minutes': '${module.durationMinutes}',
                                },
                              ),
                              icon: Icons.schedule_rounded,
                            ),
                          if (module.fileSize > 0)
                            ProgressPill(
                              label: _readableFileSize(module.fileSize),
                              icon: Icons.storage_rounded,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              SizedBox(height: compact ? 10 : 14),
              Text(
                module.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                  fontSize: compact ? 22 : null,
                ),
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
        padding: EdgeInsets.symmetric(
          horizontal: context.pageHorizontalPadding,
          vertical: 18,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.symmetric(
            horizontal: BorderSide(
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SelectableText.rich(
              _buildMarkdownTextSpan(
                context,
                text.isNotEmpty ? text : tr('training.module_no_text'),
              ),
            ),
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
        padding: EdgeInsets.symmetric(
          horizontal: context.pageHorizontalPadding,
          vertical: 24,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.symmetric(
            horizontal: BorderSide(
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),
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
      return _buildSignedVideoInline(module);
    }

    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) {
      return _buildContentError(module, tr('training.module_video_init_error'));
    }

    return SecureVideoPlayer(
      title: module.title,
      controller: controller,
      estimatedDurationSeconds: _estimatedDurationSeconds(module),
      onCompleted: ({durationSeconds, positionSeconds, timeSpentSeconds}) =>
          _onContentCompleted(
            module,
            positionSeconds: positionSeconds,
            durationSeconds: durationSeconds,
            timeSpentSeconds: timeSpentSeconds,
          ),
    );
  }

  Widget _buildSignedVideoInline(ModuleModel module) {
    final resourceUrl = module.resourceUrl;
    if (!module.isAssetReady) {
      return _buildContentError(
        module,
        tr('training.module_secure_video_processing'),
      );
    }
    if (resourceUrl == null || resourceUrl.isEmpty) {
      return _buildContentError(module, tr('training.module_no_file_url'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SecureVideoPlayer(
          title: module.title,
          embedUrl: resourceUrl,
          estimatedDurationSeconds: _estimatedDurationSeconds(module),
          onCompleted: ({durationSeconds, positionSeconds, timeSpentSeconds}) =>
              _onContentCompleted(
                module,
                positionSeconds: positionSeconds,
                durationSeconds: durationSeconds,
                timeSpentSeconds: timeSpentSeconds,
              ),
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

  Widget _buildPdfInline(ModuleModel module) {
    final sourceUrl = module.resourceUrl;
    if (sourceUrl == null || sourceUrl.isEmpty) {
      return _buildContentError(module, tr('training.module_pdf_not_ready'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SecureContentNotice(
          title: tr('training.pdf_secure_reader_title'),
          message: tr('training.pdf_secure_reader_message'),
          icon: Icons.picture_as_pdf_rounded,
        ),
        const SizedBox(height: 12),
        SecurePdfReader(
          sourceUrl: sourceUrl,
          title: module.title,
          onPageChanged:
              ({
                required pageNumber,
                required pagesViewed,
                required totalPages,
              }) {
                _pdfPagesViewed.addAll(pagesViewed);
                if (totalPages > 0 && pageNumber == totalPages) {
                  unawaited(
                    _onContentCompleted(
                      module,
                      lastPageViewed: pageNumber,
                      totalPages: totalPages,
                      pagesViewed: _pdfPagesViewed.toList()..sort(),
                      timeSpentSeconds: _elapsedModuleSeconds(
                        minimum: totalPages * 2,
                      ),
                    ),
                  );
                }
              },
        ),
      ],
    );
  }

  Widget _buildContentError(ModuleModel module, String message) => Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(
      horizontal: context.pageHorizontalPadding,
      vertical: 16,
    ),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.symmetric(
        horizontal: BorderSide(
          color: AppColors.primary.withValues(alpha: 0.08),
        ),
      ),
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

  Widget _buildGenericFallback(ModuleModel module) {
    final hasFile = module.hasFile;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
        vertical: 16,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.symmetric(
          horizontal: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.08),
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_moduleIcon(module.type), color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              hasFile
                  ? tr('training.module_unsupported_secure_inline')
                  : tr('training.module_no_resource_url'),
              style: TextStyle(color: Colors.grey.shade700, height: 1.4),
            ),
          ),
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
      padding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
        vertical: 16,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.symmetric(
          horizontal: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.08),
          ),
        ),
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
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

  Future<void> _prepareInlineContent(ModuleModel module) async {
    if (_videoListener != null) {
      _videoController?.removeListener(_videoListener!);
      _videoListener = null;
    }
    await _videoController?.dispose();
    _videoController = null;
    await _audioStateSub?.cancel();
    _audioStateSub = null;
    await _audioPositionSub?.cancel();
    _audioPositionSub = null;
    await _audioDurationSub?.cancel();
    _audioDurationSub = null;
    await _audioPlayer?.dispose();
    _audioPlayer = null;

    setState(() {
      _contentError = null;
      _preparedModule = module;
      _pdfPagesViewed.clear();
      _audioPosition = Duration.zero;
      _audioDuration = Duration.zero;
      _moduleOpenedAt = DateTime.now();
      _lastPlaybackPositionSaveSecond = 0;
      _isPreparingInlineContent = module.type != 'TEXT_ARTICLE';
    });

    if (module.type == 'TEXT_ARTICLE') {
      return;
    }

    var playableModule = module;
    try {
      playableModule = await ref
          .read(trainingProvider.notifier)
          .refreshModuleAccess(courseId: widget.courseId, module: module);
      if (mounted && _preparedModuleId == module.id) {
        setState(() => _preparedModule = playableModule);
      }
    } catch (_) {
      // Keep the module payload from course detail as a fallback.
    }

    final resourceUrl = playableModule.resourceUrl?.trim();
    if (!playableModule.hasFile) {
      setState(() {
        _contentError = tr('training.module_no_file_url');
        _isPreparingInlineContent = false;
      });
      return;
    }

    if (playableModule.type == 'VIDEO_MP4' && playableModule.usesSignedEmbed) {
      setState(() {
        _isPreparingInlineContent = false;
      });
      return;
    }

    try {
      final savedProgress = _moduleProgress;

      if (playableModule.type == 'VIDEO_MP4') {
        final controller = VideoPlayerController.networkUrl(
          Uri.parse(resourceUrl!),
        );
        await controller.initialize();
        await controller.setLooping(false);
        final savedPosition = savedProgress?.lastPositionSeconds ?? 0;
        final duration = controller.value.duration.inSeconds;
        if (savedPosition > 0 && (duration == 0 || savedPosition < duration)) {
          await controller.seekTo(Duration(seconds: savedPosition));
        }
        _videoController = controller;
        _attachVideoProgressListener(playableModule, controller);
      } else if (playableModule.type == 'AUDIO_MP3') {
        final player = AudioPlayer();
        await player.setUrl(resourceUrl!);
        final savedPosition = savedProgress?.lastPositionSeconds ?? 0;
        if (savedPosition > 0) {
          await player.seek(Duration(seconds: savedPosition));
        }
        _audioPositionSub = player.positionStream.listen((position) {
          if (!mounted) return;
          setState(() {
            _audioPosition = position;
          });
          _savePlaybackPositionPeriodically(playableModule, position: position);
          if (_hasReachedCompletionThreshold(position, _audioDuration)) {
            final durationSeconds = _audioDuration.inSeconds > 0
                ? _audioDuration.inSeconds
                : _estimatedDurationSeconds(playableModule);
            _onContentCompleted(
              playableModule,
              positionSeconds: position.inSeconds,
              durationSeconds: durationSeconds,
              timeSpentSeconds: TrainingCompletion.effectiveTimeSpentSeconds(
                durationSeconds: durationSeconds,
                elapsedSeconds: _elapsedModuleSeconds(),
              ),
            );
          }
        });
        _audioDurationSub = player.durationStream.listen((duration) {
          if (!mounted) return;
          setState(() {
            _audioDuration = duration ?? Duration.zero;
          });
        });
        _audioPlayer = player;
        _audioStateSub = player.playerStateStream.listen((playerState) {
          try {
            final processing = playerState.processingState;
            if (processing == ProcessingState.completed) {
              final durationSeconds = _audioDuration.inSeconds > 0
                  ? _audioDuration.inSeconds
                  : _estimatedDurationSeconds(playableModule);
              _onContentCompleted(
                playableModule,
                positionSeconds: durationSeconds,
                durationSeconds: durationSeconds,
                timeSpentSeconds: TrainingCompletion.effectiveTimeSpentSeconds(
                  durationSeconds: durationSeconds,
                  elapsedSeconds: _elapsedModuleSeconds(),
                ),
              );
            }
          } catch (_) {}
        });
      }
    } catch (_) {
      _contentError = tr('training.module_load_error');
    }

    if (mounted) {
      setState(() {
        _isPreparingInlineContent = false;
      });
    }
  }

  void _attachVideoProgressListener(
    ModuleModel module,
    VideoPlayerController controller,
  ) {
    _videoListener = () {
      try {
        if (!mounted) return;
        if (!controller.value.isInitialized) return;
        final pos = controller.value.position;
        final dur = controller.value.duration;
        _savePlaybackPositionPeriodically(module, position: pos);
        if (_hasReachedCompletionThreshold(pos, dur)) {
          final durationSeconds = dur.inSeconds;
          _onContentCompleted(
            module,
            positionSeconds: pos.inSeconds,
            durationSeconds: durationSeconds,
            timeSpentSeconds: TrainingCompletion.effectiveTimeSpentSeconds(
              durationSeconds: durationSeconds,
              elapsedSeconds: _elapsedModuleSeconds(),
            ),
          );
        }
      } catch (_) {}
    };
    controller.addListener(_videoListener!);
  }

  Future<bool> _onContentCompleted(
    ModuleModel module, {
    int? positionSeconds,
    int? durationSeconds,
    int? lastPageViewed,
    int? totalPages,
    List<int>? pagesViewed,
    int? scrollPercent,
    int? timeSpentSeconds,
  }) async {
    if (_completionSubmissionInFlight) return _localCompleted;
    if (_localCompleted) return true;

    final isTimedMedia =
        module.type == 'VIDEO_MP4' || module.type == 'AUDIO_MP3';
    final resolvedDuration = TrainingCompletion.resolveMediaDurationSeconds(
      durationSeconds: durationSeconds,
      positionSeconds: positionSeconds,
    );
    final resolvedPosition = isTimedMedia
        ? (positionSeconds ?? resolvedDuration)
        : positionSeconds;
    final resolvedTimeSpent = resolvedDuration != null
        ? TrainingCompletion.effectiveTimeSpentSeconds(
            durationSeconds: resolvedDuration,
            elapsedSeconds: timeSpentSeconds ?? _elapsedModuleSeconds(),
            minimum: isTimedMedia ? 10 : 1,
          )
        : timeSpentSeconds;

    if (isTimedMedia &&
        resolvedDuration == null &&
        (resolvedPosition == null || resolvedPosition <= 0)) {
      return false;
    }

    _completionSubmissionInFlight = true;
    var completedNow = false;
    try {
      completedNow = await ref.read(trainingProvider.notifier).saveModuleProgress(
            courseId: widget.courseId,
            moduleId: module.id,
            positionSeconds: resolvedPosition,
            durationSeconds: resolvedDuration,
            lastPageViewed: lastPageViewed,
            totalPages: totalPages,
            pagesViewed: pagesViewed,
            scrollPercent: scrollPercent,
            timeSpentSeconds: resolvedTimeSpent,
          );
    } finally {
      if (mounted) {
        _completionSubmissionInFlight = false;
        _localCompleted = completedNow;
        setState(() {});
      } else {
        _completionSubmissionInFlight = false;
      }
    }
    if (!mounted || !completedNow) return completedNow;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('training.module_completed'))));
    return completedNow;
  }

  void _savePlaybackPositionPeriodically(
    ModuleModel module, {
    required Duration position,
  }) {
    final currentSecond = position.inSeconds;
    if (currentSecond <= 0 ||
        currentSecond - _lastPlaybackPositionSaveSecond < 20) {
      return;
    }
    _lastPlaybackPositionSaveSecond = currentSecond;
    unawaited(
      ref
          .read(trainingProvider.notifier)
          .saveModuleProgress(
            courseId: widget.courseId,
            moduleId: module.id,
            positionSeconds: currentSecond,
            timeSpentSeconds: _elapsedModuleSeconds(),
          ),
    );
  }

  bool _hasReachedCompletionThreshold(Duration position, Duration duration) =>
      TrainingCompletion.hasReachedVideoThresholdDuration(position, duration);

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
    final baseStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: AppColors.textPrimary,
          height: 1.6,
          fontWeight: FontWeight.w400,
        ) ??
        const TextStyle(
          color: AppColors.textPrimary,
          height: 1.6,
          fontSize: 16,
          fontWeight: FontWeight.w400,
        );
    final headingStyle =
        theme.textTheme.headlineSmall?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w800,
          height: 1.12,
        ) ??
        const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          height: 1.12,
          color: AppColors.textPrimary,
        );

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
              color: AppColors.textSecondary,
            ),
            children: [
              const TextSpan(text: '“'),
              ..._parseInlineMarkdown(
                quoteMatch.group(1) ?? '',
                baseStyle.copyWith(
                  fontStyle: FontStyle.italic,
                  color: AppColors.textSecondary,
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
          spans
            ..add(
              TextSpan(
                text: label,
                style: baseStyle.copyWith(
                  color: AppColors.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            )
            ..add(TextSpan(text: ' ($url)'));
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

class _SecureContentNotice extends StatelessWidget {
  const _SecureContentNotice({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PrevMiniButton extends StatelessWidget {
  const _PrevMiniButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    width: 52,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.zero,
        foregroundColor: AppColors.white,
        side: BorderSide(color: AppColors.white.withValues(alpha: 0.26)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: const Icon(Icons.arrow_back_rounded),
    ),
  );
}
