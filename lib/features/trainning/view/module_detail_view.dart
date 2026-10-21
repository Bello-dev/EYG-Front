import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/neo/neo_page.dart';
import 'package:video_player/video_player.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo_shapes.dart';
import '../../../core/platform/ios_webkit.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';
import '../services/module_media_source.dart';
import '../training_completion.dart';
import '../ui/audio_module/audio_lesson_player.dart';
import '../ui/audio_module/audio_lesson_tip.dart';
import '../ui/primary_cta_bar.dart';
import '../ui/progress_pill.dart';
import '../ui/text_module/text_article_reader.dart';
import '../ui/text_module/text_module_completion.dart';
import '../ui/video_lesson_tip.dart';
import '../widgets/pdf_download_tile.dart';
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
  DateTime? _moduleOpenedAt;
  int _lastPlaybackPositionSaveSecond = 0;
  bool _isPreparingInlineContent = false;
  bool _completionSubmissionInFlight = false;
  Timer? _accessPollTimer;
  TextModuleCompletionTracker? _textCompletionTracker;
  double _textReadingProgress = 0;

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
    });

    _textCompletionTracker = TextModuleCompletionTracker(
      scrollController: _scrollController,
      minimumDwellSeconds: 20,
      elapsedSeconds: _rawElapsedModuleSeconds,
      onComplete: ({required scrollPercent, required timeSpentSeconds}) {
        final course = ref.read(trainingProvider).selectedCourse;
        final module = _findModule(course, widget.moduleId, widget.sectionId);
        if (module == null || module.type != 'TEXT_ARTICLE') {
          return;
        }
        unawaited(
          _onContentCompleted(
            module,
            scrollPercent: scrollPercent,
            timeSpentSeconds: timeSpentSeconds,
          ),
        );
      },
    )..attach();
    _scrollController.addListener(_updateTextReadingProgress);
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
    _textCompletionTracker?.detach();
    _scrollController
      ..removeListener(_updateTextReadingProgress)
      ..dispose();
    _accessPollTimer?.cancel();
    super.dispose();
  }

  void _updateTextReadingProgress() {
    final course = ref.read(trainingProvider).selectedCourse;
    final module = _findModule(course, widget.moduleId, widget.sectionId);
    if (module?.type != 'TEXT_ARTICLE') {
      return;
    }
    final progress = _textCompletionTracker?.readingProgress() ?? 0;
    if ((progress - _textReadingProgress).abs() > 0.001) {
      setState(() => _textReadingProgress = progress);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final course = state.selectedCourse;
    final section = _findSection(course, widget.sectionId, widget.moduleId);
    final module = _findModule(course, widget.moduleId, widget.sectionId);

    if (module != null && _preparedModuleId != module.id) {
      _preparedModuleId = module.id;
      _textReadingProgress = 0;
      _textCompletionTracker?.reset();
      Future.microtask(() => _prepareInlineContent(module));
    }

    if (state.isLoading && course == null) {
      return const Scaffold(body: CourseDetailSkeleton());
    }

    if (state.errorMessage != null && course == null) {
      return Scaffold(
        appBar: NeoAppBar(
          eyebrow: tr('formation_map.eyebrow'),
          title: Text(tr('training.module_fallback')),
          fallbackRoute: RoutePaths.courseDetailPath(widget.courseId),
        ),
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
        (savedProgress?.isCompleted ?? false);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: NeoAppBar(
        eyebrow: tr('training.lesson'),
        title: Text(activeModule.title),
        onBack: () => context.go(RoutePaths.courseDetailPath(widget.courseId)),
      ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.background,
          gradient: isIosWebKitBrowser
              ? null
              : const LinearGradient(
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
            if (activeModule.type == 'TEXT_ARTICLE')
              TextReadingProgressBar(progress: _textReadingProgress),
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
                  ? () => unawaited(
                      _handleNextAction(
                        state: state,
                        activeModule: activeModule,
                        section: section,
                      ),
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

  Future<void> _handleNextAction({
    required TrainingState state,
    required ModuleModel activeModule,
    required SectionModel? section,
  }) async {
    if (_nextActionGoesToQuiz(state, activeModule, section)) {
      unawaited(
        context.push(
          RoutePaths.quizPath(widget.courseId, sectionId: section!.id),
        ),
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
    unawaited(
      context.push(
        RoutePaths.moduleDetailPath(
          widget.courseId,
          next['moduleId']!,
          sectionId: next['sectionId'],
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
                        label: _moduleReadyLabel(module.type),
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
                            label: _moduleReadyLabel(module.type),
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
                          if (sectionTitle != null &&
                              sectionTitle.trim().isNotEmpty)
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
      return TextArticleReader(
        markdown: text,
        onLinkLaunchFailed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('training.module_link_open_failed'))),
          );
        },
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
    final controller = _videoController;
    if (module.usesSignedEmbed &&
        (controller == null || !controller.value.isInitialized)) {
      return _buildSignedVideoInline(module);
    }

    if (controller == null || !controller.value.isInitialized) {
      return _buildContentError(module, tr('training.module_video_init_error'));
    }

    return SecureVideoPlayer(
      title: module.title,
      controller: controller,
      onProgress:
          ({
            required positionSeconds,
            durationSeconds,
            required timeSpentSeconds,
          }) => _savePlaybackPositionPeriodically(
            module,
            position: Duration(seconds: positionSeconds),
            durationSeconds: durationSeconds,
            timeSpentSeconds: timeSpentSeconds,
          ),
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
          onProgress:
              ({
                required positionSeconds,
                durationSeconds,
                required timeSpentSeconds,
              }) => _savePlaybackPositionPeriodically(
                module,
                position: Duration(seconds: positionSeconds),
                durationSeconds: durationSeconds,
                timeSpentSeconds: timeSpentSeconds,
              ),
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
        PdfDownloadTile(
          courseId: widget.courseId,
          module: module,
          onOpened: () {
            unawaited(_completePdfModule(module));
          },
        ),
      ],
    );
  }

  Future<void> _completePdfModule(ModuleModel module) async {
    if (_completionSubmissionInFlight) return;

    final existing = ref.read(trainingProvider).progressByModuleId[module.id];
    if (existing?.isCompleted ?? false) return;

    _completionSubmissionInFlight = true;
    var completedNow = false;
    try {
      completedNow = await ref
          .read(trainingProvider.notifier)
          .markModuleComplete(courseId: widget.courseId, moduleId: module.id);
    } finally {
      _completionSubmissionInFlight = false;
      if (mounted) setState(() {});
    }

    if (!mounted || !completedNow) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('training.module_completed'))));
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

  Widget _buildAudioInline(ModuleModel module) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.pageHorizontalPadding,
        ),
        child: AudioLessonPlayer(
          position: _audioPosition,
          duration: _audioDuration,
          isPlaying: _audioPlayer?.playing ?? false,
          onSeek: (value) {
            _audioPlayer?.seek(Duration(milliseconds: value.toInt()));
          },
          onPlayPause: () async {
            final player = _audioPlayer;
            if (player == null) return;
            if (player.playing) {
              await player.pause();
            } else {
              await player.play();
            }
            if (mounted) setState(() {});
          },
          onRestart: () => _audioPlayer?.seek(Duration.zero),
        ),
      ),
      const SizedBox(height: 12),
      Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.pageHorizontalPadding,
        ),
        child: const AudioLessonTip(),
      ),
    ],
  );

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
        _contentError = tr(playableModule.unavailableContentMessageKey);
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

    if (playableModule.type == 'PDF_DOC') {
      if (mounted) {
        setState(() {
          _isPreparingInlineContent = false;
        });
      }
      _scheduleAccessPoll(playableModule);
      return;
    }

    try {
      final savedProgress = _moduleProgress;
      String? localMediaPath;
      if (!kIsWeb &&
          (playableModule.type == 'VIDEO_MP4' ||
              playableModule.type == 'AUDIO_MP3')) {
        final downloadUrl = playableModule.offlineResourceUrl ?? resourceUrl;
        if (downloadUrl == null || downloadUrl.isEmpty) {
          throw StateError('Missing offline media URL');
        }
        final mediaCache = ref.read(mediaCacheServiceProvider);
        localMediaPath =
            await mediaCache.getCachedModuleAssetPath(playableModule) ??
            await mediaCache.getOrDownloadModuleAsset(
              courseId: widget.courseId,
              module: playableModule,
              remoteUrl: downloadUrl,
            );
      }

      if (playableModule.type == 'VIDEO_MP4') {
        final controller = createModuleVideoController(
          remoteUrl: resourceUrl!,
          localPath: localMediaPath,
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
        await setModuleAudioSource(
          player: player,
          remoteUrl: resourceUrl!,
          localPath: localMediaPath,
        );
        final savedPosition = savedProgress?.lastPositionSeconds ?? 0;
        if (savedPosition > 0) {
          await player.seek(Duration(seconds: savedPosition));
        }
        _audioPositionSub = player.positionStream.listen((position) {
          if (!mounted) return;
          setState(() {
            _audioPosition = position;
          });
          _savePlaybackPositionPeriodically(
            playableModule,
            position: position,
            durationSeconds: _audioDuration.inSeconds,
          );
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
              final durationSeconds = _audioDuration.inSeconds;
              if (durationSeconds <= 0) return;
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

    _scheduleAccessPoll(playableModule);
  }

  void _scheduleAccessPoll(ModuleModel module) {
    _accessPollTimer?.cancel();
    final shouldPoll =
        (module.type == 'VIDEO_MP4' || module.type == 'PDF_DOC') &&
        !module.isAssetReady &&
        !module.hasFile;
    if (!shouldPoll) {
      return;
    }
    _accessPollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (!mounted || _preparedModuleId != module.id) return;
      try {
        final refreshed = await ref
            .read(trainingProvider.notifier)
            .refreshModuleAccess(
              courseId: widget.courseId,
              module: _preparedModule ?? module,
            );
        if (!mounted || _preparedModuleId != module.id) return;
        setState(() => _preparedModule = refreshed);
        if (refreshed.isAssetReady && refreshed.hasFile) {
          _accessPollTimer?.cancel();
          await _prepareInlineContent(refreshed);
        }
      } catch (_) {}
    });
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
        _savePlaybackPositionPeriodically(
          module,
          position: pos,
          durationSeconds: controller.value.duration.inSeconds,
        );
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
    if (_completionSubmissionInFlight) {
      final progress = ref.read(trainingProvider).progressByModuleId[module.id];
      return progress?.isCompleted ?? false;
    }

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
        (resolvedDuration == null ||
            resolvedDuration <= 0 ||
            resolvedPosition == null ||
            resolvedPosition <= 0)) {
      return false;
    }

    _completionSubmissionInFlight = true;
    var completedNow = false;
    try {
      completedNow = await ref
          .read(trainingProvider.notifier)
          .saveModuleProgress(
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
      _completionSubmissionInFlight = false;
      if (mounted) setState(() {});
    }

    if (!mounted) return completedNow;
    if (completedNow) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('training.module_completed'))));
    } else if (isTimedMedia) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(trainingProvider).errorMessage ??
                tr('training.module_video_completion_pending'),
          ),
        ),
      );
    }
    return completedNow;
  }

  void _savePlaybackPositionPeriodically(
    ModuleModel module, {
    required Duration position,
    int? durationSeconds,
    int? timeSpentSeconds,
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
            durationSeconds: durationSeconds != null && durationSeconds > 0
                ? durationSeconds
                : null,
            timeSpentSeconds: timeSpentSeconds ?? _elapsedModuleSeconds(),
          ),
    );
  }

  int _elapsedModuleSeconds({int minimum = 1}) {
    final openedAt = _moduleOpenedAt;
    if (openedAt == null) {
      return minimum;
    }
    final elapsed = DateTime.now().difference(openedAt).inSeconds;
    return elapsed < minimum ? minimum : elapsed;
  }

  int _rawElapsedModuleSeconds() {
    final openedAt = _moduleOpenedAt;
    if (openedAt == null) {
      return 0;
    }
    return DateTime.now().difference(openedAt).inSeconds;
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
        return AppColors.orange;
      case 'AUDIO_MP3':
        return AppColors.purple;
      case 'PDF_DOC':
        return AppColors.equality;
      case 'TEXT_ARTICLE':
        return AppColors.integrity;
      default:
        return AppColors.primary;
    }
  }

  String _moduleReadyLabel(String type) {
    if (type == 'TEXT_ARTICLE') {
      return tr('training.module_ready_to_read');
    }
    return tr('training.module_ready');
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
        shape: const NeoLedgeBorder(
          side: BorderSide(color: Color(0xFFE5EAF2), width: 2),
          depth: 3,
        ),
      ),
      child: const Icon(Icons.arrow_back_rounded),
    ),
  );
}
