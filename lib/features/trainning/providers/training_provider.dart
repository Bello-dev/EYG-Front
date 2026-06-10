import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../repositories/training_repository.dart';
import '../model/training_models.dart';

class TrainingState {
  const TrainingState({
    this.isLoading = false,
    this.errorMessage,
    this.courses = const [],
    this.selectedCourse,
    this.progress,
    this.finalUnlockResult,
    this.certificates = const [],
    this.lastQuizAttempt,
    this.lastQuizWasFinal = false,
    this.viewedModuleIds = const {},
    this.moduleProgresses = const [],
    this.activeSectionId,
  });
  final bool isLoading;
  final String? errorMessage;
  final List<CourseModel> courses;
  final CourseModel? selectedCourse;
  final ProgressTrackingModel? progress;
  final FinalQuizUnlockResult? finalUnlockResult;
  final List<CertificateModel> certificates;
  final QuizAttemptModel? lastQuizAttempt;
  final bool lastQuizWasFinal;
  final Set<String> viewedModuleIds;
  final List<ModuleProgressModel> moduleProgresses;
  final String? activeSectionId;

  TrainingState copyWith({
    bool? isLoading,
    Object? errorMessage = _unset,
    List<CourseModel>? courses,
    Object? selectedCourse = _unset,
    Object? progress = _unset,
    Object? finalUnlockResult = _unset,
    List<CertificateModel>? certificates,
    Object? lastQuizAttempt = _unset,
    bool? lastQuizWasFinal,
    Set<String>? viewedModuleIds,
    List<ModuleProgressModel>? moduleProgresses,
    Object? activeSectionId = _unset,
  }) => TrainingState(
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage == _unset
        ? this.errorMessage
        : errorMessage as String?,
    courses: courses ?? this.courses,
    selectedCourse: selectedCourse == _unset
        ? this.selectedCourse
        : selectedCourse as CourseModel?,
    progress: progress == _unset
        ? this.progress
        : progress as ProgressTrackingModel?,
    finalUnlockResult: finalUnlockResult == _unset
        ? this.finalUnlockResult
        : finalUnlockResult as FinalQuizUnlockResult?,
    certificates: certificates ?? this.certificates,
    lastQuizAttempt: lastQuizAttempt == _unset
        ? this.lastQuizAttempt
        : lastQuizAttempt as QuizAttemptModel?,
    lastQuizWasFinal: lastQuizWasFinal ?? this.lastQuizWasFinal,
    viewedModuleIds: viewedModuleIds ?? this.viewedModuleIds,
    moduleProgresses: moduleProgresses ?? this.moduleProgresses,
    activeSectionId: activeSectionId == _unset
        ? this.activeSectionId
        : activeSectionId as String?,
  );

  bool get courseCompleted => progress?.finalQuizPassed ?? false;

  int? get finalCourseScore => lastQuizWasFinal && lastQuizAttempt != null
      ? lastQuizAttempt!.scorePercent
      : null;

  List<SectionModel> get sections => selectedCourse?.sections ?? const [];

  Set<String> get completedModuleIds => moduleProgresses
      .where((progress) => progress.isCompleted)
      .map((progress) => progress.moduleId)
      .toSet();

  Set<String> get completedSectionIds =>
      progress?.sectionQuizzesPassed.entries
          .where((entry) => entry.value)
          .map((entry) => entry.key)
          .toSet() ??
      const {};

  Map<String, int> get sectionScores => progress?.sectionProgress ?? const {};
}

const _unset = Object();

class TrainingNotifier extends StateNotifier<TrainingState> {
  TrainingNotifier(this._repository, this._ref) : super(const TrainingState());

  final TrainingRepository _repository;
  final Ref _ref;

  bool sectionModulesComplete(SectionModel section) {
    if (section.modules.isEmpty) {
      return true;
    }
    return section.modules.every(
      (module) => state.completedModuleIds.contains(module.id),
    );
  }

  /// Returns a map with `sectionId` and `moduleId` for the next module
  /// in reading order, or `null` when current is the last.
  Map<String, String>? nextModuleRef(String moduleId) {
    final course = state.selectedCourse;
    if (course == null) return null;
    final flat = <Map<String, String>>[];
    for (final section in course.sections) {
      for (final module in section.modules) {
        flat.add({'sectionId': section.id, 'moduleId': module.id});
      }
    }
    final idx = flat.indexWhere((m) => m['moduleId'] == moduleId);
    if (idx == -1 || idx + 1 >= flat.length) return null;
    return flat[idx + 1];
  }

  /// Returns a map with `sectionId` and `moduleId` for the previous module
  /// in reading order, or `null` when current is the first.
  Map<String, String>? prevModuleRef(String moduleId) {
    final course = state.selectedCourse;
    if (course == null) return null;
    final flat = <Map<String, String>>[];
    for (final section in course.sections) {
      for (final module in section.modules) {
        flat.add({'sectionId': section.id, 'moduleId': module.id});
      }
    }
    final idx = flat.indexWhere((m) => m['moduleId'] == moduleId);
    if (idx <= 0) return null;
    return flat[idx - 1];
  }

  Future<void> loadCourses() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final courses = await _repository.getCourses();
      state = state.copyWith(courses: courses, isLoading: false);
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> loadCourseDetail(String courseId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final results = await Future.wait([
        _repository.getCourseDetail(courseId),
        _repository.getProgress(courseId),
        _repository.canUnlockFinalQuiz(courseId),
        _repository.listModuleProgress(courseId),
      ]);

      final course = results[0] as CourseModel;
      final progress = results[1] as ProgressTrackingModel;
      final unlock = results[2] as FinalQuizUnlockResult;
      final moduleProgresses = results[3] as List<ModuleProgressModel>;

      state = state.copyWith(
        selectedCourse: course,
        progress: progress,
        finalUnlockResult: unlock,
        moduleProgresses: moduleProgresses,
        viewedModuleIds: moduleProgresses
            .map((progress) => progress.moduleId)
            .toSet(),
        activeSectionId: course.sections.isNotEmpty
            ? state.activeSectionId ?? course.sections.first.id
            : null,
        courses: state.courses,
        isLoading: false,
      );
      await loadCertificates();
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void markModuleViewed(String moduleId) {
    final updated = {...state.viewedModuleIds, moduleId};
    state = state.copyWith(viewedModuleIds: updated);
  }

  Future<bool> saveModuleProgress({
    required String courseId,
    required String moduleId,
    int? positionSeconds,
    int? durationSeconds,
    int? lastPageViewed,
    int? totalPages,
    int? scrollPercent,
    List<int>? pagesViewed,
    int? timeSpentSeconds,
  }) async {
    try {
      final shouldUseStrictProgress =
          durationSeconds != null ||
          lastPageViewed != null ||
          totalPages != null ||
          (scrollPercent != null && timeSpentSeconds != null);

      final progress = shouldUseStrictProgress
          ? await _repository.updateModuleProgress(
              courseId: courseId,
              moduleId: moduleId,
              lastPositionSeconds: positionSeconds,
              durationSeconds: durationSeconds,
              lastPageViewed: lastPageViewed,
              totalPages: totalPages,
              scrollPercent: scrollPercent,
              pagesViewed: pagesViewed,
              timeSpentSeconds: timeSpentSeconds,
            )
          : await _repository.saveModulePosition(
              courseId: courseId,
              moduleId: moduleId,
              positionSeconds: positionSeconds,
              scrollPercent: scrollPercent,
              pagesViewed: pagesViewed,
              timeSpentSeconds: timeSpentSeconds,
            );

      final updatedProgresses = [
        for (final item in state.moduleProgresses)
          if (item.moduleId != moduleId) item,
        progress,
      ];
      state = state.copyWith(
        moduleProgresses: updatedProgresses,
        viewedModuleIds: {...state.viewedModuleIds, moduleId},
      );
      await refreshCourseState(courseId);
      return progress.isCompleted;
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> completeModule({
    required String courseId,
    required String moduleId,
  }) => saveModuleProgress(courseId: courseId, moduleId: moduleId);

  void setActiveSection(String sectionId) {
    state = state.copyWith(activeSectionId: sectionId, errorMessage: null);
  }

  Future<void> refreshCourseState(String courseId) async {
    await loadCourseDetail(courseId);
  }

  /// Load final quiz questions (GET /training/courses/{courseId}/final-quiz/).
  /// This endpoint returns quiz questions only if unlock conditions are met.
  Future<QuizModel?> loadFinalQuiz(String courseId) async {
    try {
      final quiz = await _repository.getFinalQuiz(courseId);
      return quiz;
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return null;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return null;
    }
  }

  Future<QuizAttemptModel?> submitSectionQuiz({
    required String courseId,
    required String sectionId,
    required String quizId,
    required Map<String, String> answers,
  }) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      lastQuizWasFinal: false,
    );

    try {
      final attempt = await _repository.submitSectionQuiz(
        courseId: courseId,
        sectionId: sectionId,
        quizId: quizId,
        answers: answers,
      );
      state = state.copyWith(lastQuizAttempt: attempt, isLoading: false);
      await refreshCourseState(courseId);
      return attempt;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<QuizAttemptModel?> submitFinalQuiz({
    required String courseId,
    required Map<String, String> answers,
  }) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      lastQuizWasFinal: true,
    );

    try {
      final attempt = await _repository.submitFinalQuiz(
        courseId: courseId,
        answers: answers,
      );
      state = state.copyWith(lastQuizAttempt: attempt, isLoading: false);
      await refreshCourseState(courseId);
      await loadCertificates();
      await _ref.refresh(currentUserProvider.future).then((user) => user);
      return attempt;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<void> loadCertificates() async {
    try {
      final certificates = await _repository.getCertificates();
      state = state.copyWith(certificates: certificates);
    } catch (_) {
      // Keep the current certificates if the API is unavailable.
    }
  }

  void clearQuizResult() {
    state = state.copyWith(
      lastQuizAttempt: null,
      lastQuizWasFinal: false,
      errorMessage: null,
    );
  }

  /// **DEBUG ONLY**: Auto-complete all modules and quizzes for rapid testing.
  /// Completes all modules by setting max progress, then auto-answers all quizzes.
  Future<void> testCompleteAllModulesForCertification({
    required String courseId,
    void Function(String)? onProgress,
  }) async {
    try {
      final course = state.selectedCourse;
      if (course == null) {
        onProgress?.call('❌ Error: Course not loaded');
        return;
      }

      // Step 1: Complete all modules
      var moduleIndex = 0;
      for (final section in course.sections) {
        for (final module in section.modules) {
          moduleIndex++;
          onProgress?.call(
            '📚 Completing module $moduleIndex/${course.moduleCount}: ${module.title}',
          );

          // Set max progress based on module type
          var posSeconds = 0;
          var scrollPercent = 0;
          var pagesViewed = <int>[];

          if (module.type == 'VIDEO_MP4' || module.type == 'AUDIO_MP3') {
            // For video/audio: set position to near end (98%+)
            posSeconds = ((module.durationMinutes ?? 10) * 60 * 98) ~/ 100;
          } else if (module.type == 'PDF_DOC') {
            // For PDF: mark all pages as viewed
            pagesViewed = List.generate(20, (i) => i);
          } else if (module.type == 'TEXT_ARTICLE') {
            // For text: set scroll to 100% + time spent
            scrollPercent = 100;
          }

          await saveModuleProgress(
            courseId: courseId,
            moduleId: module.id,
            positionSeconds: posSeconds,
            scrollPercent: scrollPercent,
            pagesViewed: pagesViewed.isNotEmpty ? pagesViewed : null,
            timeSpentSeconds: 60,
          );
        }
      }

      onProgress?.call('✅ All modules completed!');

      // Step 2: Auto-answer all section quizzes
      var sectionIndex = 0;
      for (final section in course.sections) {
        sectionIndex++;
        if (section.quiz != null) {
          onProgress?.call('🧠 Auto-answering section $sectionIndex quiz...');
          try {
            final answers = <String, String>{};
            for (final question in section.quiz!.questions) {
              // Answer with first option (A) — backend usually accepts any valid option
              answers[question.id] = 'A';
            }
            await submitSectionQuiz(
              courseId: courseId,
              sectionId: section.id,
              quizId: section.quiz!.id,
              answers: answers,
            );
            onProgress?.call('✅ Section $sectionIndex quiz passed!');
          } catch (e) {
            onProgress?.call('⚠️ Section $sectionIndex quiz failed: $e');
          }
        }
      }

      onProgress?.call('🎓 Ready for final quiz! Refresh to proceed.');
    } catch (e) {
      onProgress?.call('❌ Error during test completion: $e');
      state = state.copyWith(
        errorMessage: tr(
          'training.test_completion_failed',
          namedArgs: {'error': '$e'},
        ),
      );
    }
  }
}

final trainingProvider = StateNotifierProvider<TrainingNotifier, TrainingState>(
  (ref) => TrainingNotifier(ref.watch(trainingRepositoryProvider), ref),
);
