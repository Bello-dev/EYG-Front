import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;

import '../core/database/app_database.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/trainning/model/training_models.dart';
import '../features/trainning/training_completion.dart';

/// Training repository with local-first reads and offline write queueing.
class TrainingRepository {
  TrainingRepository({
    required ApiClient apiClient,
    AppDatabase? database,
    Connectivity? connectivity,
  }) : _apiClient = apiClient,
       _database = database,
       _connectivity = connectivity ?? Connectivity();

  final ApiClient _apiClient;
  final AppDatabase? _database;
  final Connectivity _connectivity;

  // ============================================
  // COURSES
  // ============================================

  Future<List<CourseModel>> getCourses() async {
    final cached = await _readCachedCourses();
    if (!await _hasNetwork() && cached.isNotEmpty) return cached;

    try {
      final response = await _apiClient.get(ApiEndpoints.courses);
      final courses = _readListPayload(
        response.data,
      ).map(CourseModel.fromJson).toList();
      await _cacheCourses(courses);
      return courses;
    } on Object catch (error) {
      if (cached.isNotEmpty && _canUseCache(error)) return cached;
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  Future<CourseModel> getCourseDetail(String courseId) async {
    final cached = await _readCachedCourseDetail(courseId);
    if (!await _hasNetwork() && cached != null) return cached;

    try {
      final response = await _apiClient.get(
        ApiEndpoints.courseDetail(courseId),
      );
      final course = CourseModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      await _cacheCourseDetail(course);
      return course;
    } on Object catch (error) {
      if (cached != null && _canUseCache(error)) return cached;
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  Future<ModuleModel> refreshModuleAccess({
    required String courseId,
    required ModuleModel module,
  }) async {
    if (!await _hasNetwork()) return module;

    try {
      final response = await _apiClient.get(
        ApiEndpoints.moduleAccess(courseId, module.id),
      );
      final access = response.data as Map<String, dynamic>;
      final merged = <String, dynamic>{...module.toJson(), ...access};
      final refreshed = ModuleModel.fromJson(merged);
      await _mergeModuleIntoCachedCourse(courseId, refreshed);
      return refreshed;
    } on Object catch (error) {
      if (_canUseCache(error)) return module;
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  // ============================================
  // QUIZ
  // ============================================

  Future<FinalQuizUnlockResult> canUnlockFinalQuiz(String courseId) async {
    final cached = await _readCachedFinalQuizUnlock(courseId);
    if (!await _hasNetwork() && cached != null) return cached;

    try {
      final response = await _apiClient.get(
        ApiEndpoints.canUnlockFinalQuiz(courseId),
      );
      final result = FinalQuizUnlockResult.fromJson(
        response.data as Map<String, dynamic>,
      );
      await _cacheFinalQuizUnlock(courseId, result);
      return result;
    } on Object catch (error) {
      if (cached != null && _canUseCache(error)) return cached;
      final progress = await _readCachedCourseProgress(courseId);
      if (progress != null && _canUseCache(error)) {
        return FinalQuizUnlockResult(
          canUnlock: progress.finalQuizUnlocked,
          unlockReason: null,
          globalProgressPercent: progress.progressPercent,
          minRequired: 0,
          allSectionQuizzesPassed: progress.sectionQuizzesPassed.values.every(
            (passed) => passed,
          ),
        );
      }
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  Future<ModuleProgressModel> getModuleProgress({
    required String courseId,
    required String moduleId,
  }) async {
    final cached = await _readCachedModuleProgress(moduleId);
    if (!await _hasNetwork() && cached != null) return cached;

    try {
      final response = await _apiClient.get(
        ApiEndpoints.moduleProgress(courseId, moduleId),
      );
      final progress = ModuleProgressModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      final mergedProgress = await _mergeWithCachedCompletedProgress(progress);
      await _cacheModuleProgress(courseId, mergedProgress, dirty: false);
      return mergedProgress;
    } on Object catch (error) {
      if (cached != null && _canUseCache(error)) return cached;
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  Future<List<ModuleProgressModel>> listModuleProgress(String courseId) async {
    final cached = await _readCachedModuleProgresses(courseId);
    if (!await _hasNetwork() && cached.isNotEmpty) return cached;

    try {
      final response = await _apiClient.get(
        ApiEndpoints.listModuleProgress(courseId),
      );
      final progresses = _readListPayload(
        response.data,
      ).map(ModuleProgressModel.fromJson).toList();
      final mergedProgresses = <ModuleProgressModel>[];
      for (final progress in progresses) {
        mergedProgresses.add(await _mergeWithCachedCompletedProgress(progress));
      }
      await _cacheModuleProgresses(courseId, mergedProgresses);
      return mergedProgresses;
    } on Object catch (error) {
      if (cached.isNotEmpty && _canUseCache(error)) return cached;
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  Future<ModuleProgressModel> saveModulePosition({
    required String courseId,
    required String moduleId,
    int? positionSeconds,
    int? scrollPercent,
    List<int>? pagesViewed,
    int? timeSpentSeconds,
  }) {
    final payload = <String, dynamic>{};
    if (positionSeconds != null) payload['position_seconds'] = positionSeconds;
    if (scrollPercent != null) payload['scroll_percent'] = scrollPercent;
    if (pagesViewed != null && pagesViewed.isNotEmpty) {
      payload['pages_viewed'] = pagesViewed;
    }
    if (timeSpentSeconds != null) {
      payload['time_spent_seconds'] = timeSpentSeconds;
    }
    return _saveProgress(
      endpoint: ApiEndpoints.saveModulePosition(courseId, moduleId),
      courseId: courseId,
      moduleId: moduleId,
      payload: payload,
      positionSeconds: positionSeconds,
      scrollPercent: scrollPercent,
      pagesViewed: pagesViewed,
      timeSpentSeconds: timeSpentSeconds,
    );
  }

  Future<ModuleProgressModel> recalculateModuleProgress({
    required String courseId,
    required String moduleId,
  }) async {
    try {
      if (!await _hasNetwork()) throw const NetworkException();
      final response = await _apiClient.post(
        ApiEndpoints.recalculateModuleProgress(courseId, moduleId),
      );
      final progress = ModuleProgressModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      final mergedProgress = await _mergeWithCachedCompletedProgress(progress);
      await _cacheModuleProgress(courseId, mergedProgress, dirty: false);
      return mergedProgress;
    } on Object catch (error) {
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  Future<ModuleProgressModel> markModuleComplete({
    required String courseId,
    required String moduleId,
  }) async {
    try {
      if (!await _hasNetwork()) throw const NetworkException();
      final response = await _apiClient.post(
        ApiEndpoints.markModuleComplete(courseId, moduleId),
        data: const <String, dynamic>{},
      );
      final progress = ModuleProgressModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      await _cacheModuleProgress(courseId, progress, dirty: false);
      await _deriveCourseProgress(courseId, persist: true);
      return progress;
    } on Object catch (error) {
      if (!_canQueue(error)) {
        throw _toApiException(error, fallbackMessage: 'Network error');
      }
      final progress = await _saveLocalProgress(
        courseId: courseId,
        moduleId: moduleId,
        forceComplete: true,
      );
      await _enqueue(
        endpoint: ApiEndpoints.markModuleComplete(courseId, moduleId),
        method: 'POST',
        payload: const <String, dynamic>{},
      );
      return progress;
    }
  }

  Future<ModuleProgressModel> updateModuleProgress({
    required String courseId,
    required String moduleId,
    int? lastPositionSeconds,
    int? timeSpentSeconds,
    int? durationSeconds,
    int? lastPageViewed,
    int? totalPages,
    List<int>? pagesViewed,
    int? scrollPercent,
  }) {
    final payload = <String, dynamic>{};
    if (lastPositionSeconds != null) {
      payload['last_position_seconds'] = lastPositionSeconds;
    }
    if (timeSpentSeconds != null) {
      payload['time_spent_seconds'] = timeSpentSeconds;
    }
    if (durationSeconds != null) payload['duration_seconds'] = durationSeconds;
    if (lastPageViewed != null) payload['last_page_viewed'] = lastPageViewed;
    if (totalPages != null) payload['total_pages'] = totalPages;
    if (pagesViewed != null && pagesViewed.isNotEmpty) {
      payload['pages_viewed'] = pagesViewed;
    }
    if (scrollPercent != null) payload['scroll_percent'] = scrollPercent;
    return _saveProgress(
      endpoint: ApiEndpoints.updateModuleProgress(courseId, moduleId),
      courseId: courseId,
      moduleId: moduleId,
      payload: payload,
      positionSeconds: lastPositionSeconds,
      durationSeconds: durationSeconds,
      lastPageViewed: lastPageViewed,
      totalPages: totalPages,
      pagesViewed: pagesViewed,
      scrollPercent: scrollPercent,
      timeSpentSeconds: timeSpentSeconds,
    );
  }

  Future<QuizAttemptModel> submitSectionQuiz({
    required String courseId,
    required Map<String, String> answers,
    String? sectionId,
    String? quizId,
  }) async {
    final payload = <String, dynamic>{'answers': answers};
    if (sectionId != null) payload['section_id'] = sectionId;
    if (quizId != null) payload['quiz_id'] = quizId;

    try {
      if (!await _hasNetwork()) throw const NetworkException();
      final response = await _apiClient.post(
        ApiEndpoints.sectionQuiz(courseId),
        data: payload,
      );
      final attempt = QuizAttemptModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      await _cacheQuizAttempt(attempt);
      return attempt;
    } on Object catch (error) {
      if (!_canQueue(error)) {
        throw _toApiException(error, fallbackMessage: 'Network error');
      }
      final attempt = _pendingAttempt(
        courseId: courseId,
        quizId: quizId,
        sectionId: sectionId,
        answers: answers,
      );
      await _cacheQuizAttempt(attempt);
      await _enqueue(
        endpoint: ApiEndpoints.sectionQuiz(courseId),
        method: 'POST',
        payload: payload,
      );
      return attempt;
    }
  }

  Future<QuizModel> getFinalQuiz(String courseId) async {
    final cached = await _readCachedFinalQuiz(courseId);
    if (!await _hasNetwork() && cached != null) return cached;

    try {
      final response = await _apiClient.get(ApiEndpoints.finalQuiz(courseId));
      final quiz = QuizModel.fromJson(response.data as Map<String, dynamic>);
      await _cacheFinalQuiz(courseId, quiz);
      return quiz;
    } on Object catch (error) {
      if (cached != null && _canUseCache(error)) return cached;
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  Future<QuizAttemptModel> submitFinalQuiz({
    required String courseId,
    required Map<String, String> answers,
  }) async {
    final payload = {'answers': answers};
    try {
      if (!await _hasNetwork()) throw const NetworkException();
      final response = await _apiClient.post(
        ApiEndpoints.finalQuiz(courseId),
        data: payload,
      );
      final attempt = QuizAttemptModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      await _cacheQuizAttempt(attempt);
      return attempt;
    } on Object catch (error) {
      if (!_canQueue(error)) {
        throw _toApiException(error, fallbackMessage: 'Network error');
      }
      final attempt = _pendingAttempt(
        courseId: courseId,
        quizId: 'final-$courseId',
        answers: answers,
      );
      await _cacheQuizAttempt(attempt);
      await _enqueue(
        endpoint: ApiEndpoints.finalQuiz(courseId),
        method: 'POST',
        payload: payload,
      );
      return attempt;
    }
  }

  // ============================================
  // CERTIFICATES AND PROGRESS
  // ============================================

  Future<List<CertificateModel>> getCertificates() async {
    final cached = await _readCachedCertificates();
    if (!await _hasNetwork() && cached.isNotEmpty) return cached;

    try {
      final response = await _apiClient.get(ApiEndpoints.certificates);
      final certificates = _readListPayload(
        response.data,
      ).map(CertificateModel.fromJson).toList();
      await _cacheCertificates(certificates);
      return certificates;
    } on Object catch (error) {
      if (cached.isNotEmpty && _canUseCache(error)) return cached;
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  Future<ProgressTrackingModel> getProgress(String courseId) async {
    final cached = await _readCachedCourseProgress(courseId);
    if (!await _hasNetwork() && cached != null) return cached;

    try {
      final response = await _apiClient.get(
        ApiEndpoints.courseProgress(courseId),
      );
      final progress = ProgressTrackingModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      await _cacheCourseProgress(progress, dirty: false);
      return progress;
    } on Object catch (error) {
      if (cached != null && _canUseCache(error)) return cached;
      final derived = await _deriveCourseProgress(courseId);
      if (derived != null && _canUseCache(error)) return derived;
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  Future<ProgressTrackingModel> resetCourseProgress(String courseId) async {
    if (!await _hasNetwork()) throw const NetworkException();

    try {
      final response = await _apiClient.post(
        ApiEndpoints.resetCourseProgress(courseId),
      );
      final progress = ProgressTrackingModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      await _cacheCourseProgress(progress, dirty: false);

      final listResponse = await _apiClient.get(
        ApiEndpoints.listModuleProgress(courseId),
      );
      final progresses = _readListPayload(
        listResponse.data,
      ).map(ModuleProgressModel.fromJson).toList();
      await _cacheModuleProgresses(courseId, progresses);

      return progress;
    } on Object catch (error) {
      throw _toApiException(error, fallbackMessage: 'Network error');
    }
  }

  // ============================================
  // LOCAL PROGRESS MERGE
  // ============================================

  Future<ModuleProgressModel> _saveProgress({
    required String endpoint,
    required String courseId,
    required String moduleId,
    required Map<String, dynamic> payload,
    int? positionSeconds,
    int? durationSeconds,
    int? lastPageViewed,
    int? totalPages,
    List<int>? pagesViewed,
    int? scrollPercent,
    int? timeSpentSeconds,
  }) async {
    try {
      if (!await _hasNetwork()) throw const NetworkException();
      final response = await _apiClient.post(endpoint, data: payload);
      final progress = ModuleProgressModel.fromJson(
        response.data as Map<String, dynamic>,
      );
      final mergedProgress = await _mergeWithCachedCompletedProgress(progress);
      await _cacheModuleProgress(courseId, mergedProgress, dirty: false);
      return mergedProgress;
    } on Object catch (error) {
      if (!_canQueue(error)) {
        throw _toApiException(error, fallbackMessage: 'Network error');
      }
      final progress = await _saveLocalProgress(
        courseId: courseId,
        moduleId: moduleId,
        positionSeconds: positionSeconds,
        durationSeconds: durationSeconds,
        lastPageViewed: lastPageViewed,
        totalPages: totalPages,
        pagesViewed: pagesViewed,
        scrollPercent: scrollPercent,
        timeSpentSeconds: timeSpentSeconds,
      );
      await _enqueue(endpoint: endpoint, method: 'POST', payload: payload);
      return progress;
    }
  }

  Future<ModuleProgressModel> _saveLocalProgress({
    required String courseId,
    required String moduleId,
    int? positionSeconds,
    int? durationSeconds,
    int? lastPageViewed,
    int? totalPages,
    List<int>? pagesViewed,
    int? scrollPercent,
    int? timeSpentSeconds,
    bool forceComplete = false,
  }) async {
    final now = DateTime.now();
    final existing = await _readCachedModuleProgress(moduleId);
    final course = await _readCachedCourseDetail(courseId);
    final module = _findModule(course, moduleId);
    final mergedPages = <int>{
      ...?existing?.pagesViewed,
      ...?pagesViewed,
      if (lastPageViewed != null && lastPageViewed > 0) lastPageViewed,
    }.toList()..sort();
    final mergedDuration = _maxInt(existing?.durationSeconds, durationSeconds);
    final mergedPosition = _maxInt(
      existing?.lastPositionSeconds,
      positionSeconds,
    );
    final mergedLastPage = _maxInt(existing?.lastPageViewed, lastPageViewed);
    final mergedTotalPages = _maxInt(existing?.totalPages, totalPages);
    final mergedScroll = _maxDouble(
      existing?.scrollPercent,
      scrollPercent?.toDouble(),
    );
    final mergedSpent = _maxInt(existing?.timeSpentSeconds, timeSpentSeconds);
    final completed =
        forceComplete ||
        existing?.isCompleted == true ||
        _isContentComplete(
          moduleType: module?.type ?? existing?.moduleType ?? '',
          positionSeconds: mergedPosition,
          durationSeconds: mergedDuration,
          lastPageViewed: mergedLastPage,
          totalPages: mergedTotalPages,
          pagesViewed: mergedPages,
          scrollPercent: mergedScroll,
        );
    final progress = ModuleProgressModel(
      id: existing?.id ?? 'local-$moduleId',
      moduleId: moduleId,
      moduleTitle: module?.title ?? existing?.moduleTitle ?? '',
      moduleType: module?.type ?? existing?.moduleType ?? '',
      isCompleted: completed,
      completionStatus: completed ? 'completed' : 'in_progress',
      lastPositionSeconds: mergedPosition,
      durationSeconds: mergedDuration,
      timeSpentSeconds: mergedSpent,
      lastPageViewed: mergedLastPage,
      totalPages: mergedTotalPages,
      pagesViewed: mergedPages,
      scrollPercent: mergedScroll,
      firstAccessedAt: existing?.firstAccessedAt ?? now,
      lastAccessedAt: now,
    );
    await _cacheModuleProgress(courseId, progress, dirty: true);
    await _deriveCourseProgress(courseId, persist: true);
    return progress;
  }

  bool _isContentComplete({
    required String moduleType,
    required int positionSeconds,
    required int durationSeconds,
    required int lastPageViewed,
    required int totalPages,
    required List<int> pagesViewed,
    required double scrollPercent,
  }) {
    if (moduleType == 'TEXT_ARTICLE') return scrollPercent >= 100;
    if (moduleType == 'PDF_DOC') {
      return totalPages > 0 &&
          (lastPageViewed >= totalPages || pagesViewed.length >= totalPages);
    }
    if (moduleType == 'VIDEO_MP4' || moduleType == 'AUDIO_MP3') {
      return TrainingCompletion.hasReachedVideoThreshold(
        positionSeconds,
        durationSeconds,
      );
    }
    return false;
  }

  Future<ModuleProgressModel> _mergeWithCachedCompletedProgress(
    ModuleProgressModel incoming,
  ) async {
    // Server wins when it reports incomplete (e.g. dev reset).
    if (!incoming.isCompleted) return incoming;

    final cached = await _readCachedModuleProgress(incoming.moduleId);
    if (cached?.isCompleted != true) return incoming;

    final pagesViewed = <int>{
      ...cached!.pagesViewed,
      ...incoming.pagesViewed,
    }.toList()..sort();

    return ModuleProgressModel(
      id: incoming.id.isNotEmpty ? incoming.id : cached.id,
      moduleId: incoming.moduleId,
      moduleTitle: incoming.moduleTitle.isNotEmpty
          ? incoming.moduleTitle
          : cached.moduleTitle,
      moduleType: incoming.moduleType.isNotEmpty
          ? incoming.moduleType
          : cached.moduleType,
      isCompleted: true,
      completionStatus: 'completed',
      lastPositionSeconds: _maxInt(
        cached.lastPositionSeconds,
        incoming.lastPositionSeconds,
      ),
      durationSeconds: _maxInt(
        cached.durationSeconds,
        incoming.durationSeconds,
      ),
      timeSpentSeconds: _maxInt(
        cached.timeSpentSeconds,
        incoming.timeSpentSeconds,
      ),
      lastPageViewed: _maxInt(cached.lastPageViewed, incoming.lastPageViewed),
      totalPages: _maxInt(cached.totalPages, incoming.totalPages),
      pagesViewed: pagesViewed,
      scrollPercent: _maxDouble(cached.scrollPercent, incoming.scrollPercent),
      firstAccessedAt: _earliestDate(
        cached.firstAccessedAt,
        incoming.firstAccessedAt,
      ),
      lastAccessedAt: _latestDate(
        cached.lastAccessedAt,
        incoming.lastAccessedAt,
      ),
    );
  }

  DateTime? _earliestDate(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.isBefore(b) ? a : b;
  }

  DateTime? _latestDate(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.isAfter(b) ? a : b;
  }

  Future<ProgressTrackingModel?> _deriveCourseProgress(
    String courseId, {
    bool persist = false,
  }) async {
    final course = await _readCachedCourseDetail(courseId);
    if (course == null) return null;
    final moduleProgresses = await _readCachedModuleProgresses(courseId);
    final completedIds = moduleProgresses
        .where((progress) => progress.isCompleted)
        .map((progress) => progress.moduleId)
        .toSet();
    final totalModules = course.sections.fold<int>(
      0,
      (count, section) => count + section.modules.length,
    );
    final completedModules = completedIds.length.clamp(0, totalModules);
    final previous = await _readCachedCourseProgress(courseId);
    final sectionProgress = <String, int>{};
    final sectionNames = <String, String>{};
    for (final section in course.sections) {
      sectionNames[section.id] = section.title;
      if (section.modules.isEmpty) {
        sectionProgress[section.id] = 100;
        continue;
      }
      final sectionCompleted = section.modules
          .where((module) => completedIds.contains(module.id))
          .length;
      sectionProgress[section.id] =
          ((sectionCompleted / section.modules.length) * 100).round();
    }
    final progressPercent = totalModules == 0
        ? 0.0
        : (completedModules / totalModules) * 100;
    final sectionQuizzesPassed = previous?.sectionQuizzesPassed ?? const {};
    final allRequiredQuizzesPassed =
        sectionQuizzesPassed.isEmpty ||
        sectionQuizzesPassed.values.every((passed) => passed);
    final progress = ProgressTrackingModel(
      courseId: courseId,
      totalModules: totalModules,
      completedModules: completedModules,
      progressPercent: progressPercent,
      sectionProgress: sectionProgress,
      sectionQuizzesPassed: sectionQuizzesPassed,
      sectionNames: sectionNames,
      finalQuizUnlocked:
          progressPercent >= course.minGlobalProgress &&
          allRequiredQuizzesPassed,
      finalQuizPassed: previous?.finalQuizPassed ?? false,
      lastUpdated: DateTime.now(),
    );
    if (persist) await _cacheCourseProgress(progress, dirty: true);
    return progress;
  }

  // ============================================
  // CACHE HELPERS
  // ============================================

  Future<List<CourseModel>> _readCachedCourses() async {
    final db = _database;
    if (db == null) return const [];
    final rows = await db.getCachedCourses();
    return rows
        .map((row) => CourseModel.fromJson(_decode(row.rawJson)))
        .toList();
  }

  Future<void> _cacheCourses(List<CourseModel> courses) async {
    final db = _database;
    if (db == null) return;
    await db.replaceCachedCourses(
      courses
          .map(
            (course) => CachedCoursesCompanion.insert(
              courseId: course.id,
              title: course.title,
              rawJson: jsonEncode(course.toJson()),
              cachedAt: Value(DateTime.now()),
            ),
          )
          .toList(),
    );
  }

  Future<CourseModel?> _readCachedCourseDetail(String courseId) async {
    final row = await _database?.getCachedCourseDetail(courseId);
    if (row == null) return null;
    return CourseModel.fromJson(_decode(row.rawJson));
  }

  Future<void> _cacheCourseDetail(CourseModel course) async {
    await _database?.upsertCachedCourseDetail(
      CachedCourseDetailsCompanion.insert(
        courseId: course.id,
        rawJson: jsonEncode(course.toJson()),
        cachedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _mergeModuleIntoCachedCourse(
    String courseId,
    ModuleModel module,
  ) async {
    final course = await _readCachedCourseDetail(courseId);
    if (course == null) return;
    final updatedSections = [
      for (final section in course.sections)
        SectionModel(
          id: section.id,
          title: section.title,
          description: section.description,
          orderIndex: section.orderIndex,
          moduleCount: section.moduleCount,
          quiz: section.quiz,
          modules: [
            for (final item in section.modules)
              if (item.id == module.id) module else item,
          ],
        ),
    ];
    await _cacheCourseDetail(
      CourseModel(
        id: course.id,
        title: course.title,
        description: course.description,
        minGlobalProgress: course.minGlobalProgress,
        minPassScore: course.minPassScore,
        rewardGerms: course.rewardGerms,
        isCertificationCourse: course.isCertificationCourse,
        isPublished: course.isPublished,
        sectionCount: course.sectionCount,
        moduleCount: course.moduleCount,
        sections: updatedSections,
        createdAt: course.createdAt,
      ),
    );
  }

  Future<ProgressTrackingModel?> _readCachedCourseProgress(
    String courseId,
  ) async {
    final row = await _database?.getCachedCourseProgress(courseId);
    if (row == null) return null;
    return ProgressTrackingModel.fromJson(_decode(row.rawJson));
  }

  Future<void> _cacheCourseProgress(
    ProgressTrackingModel progress, {
    required bool dirty,
  }) async {
    await _database?.upsertCachedCourseProgress(
      CachedCourseProgressesCompanion.insert(
        courseId: progress.courseId,
        rawJson: jsonEncode(progress.toJson()),
        dirty: Value(dirty),
        cachedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<ModuleProgressModel>> _readCachedModuleProgresses(
    String courseId,
  ) async {
    final rows = await _database?.getCachedModuleProgresses(courseId);
    if (rows == null) return const [];
    return rows
        .map((row) => ModuleProgressModel.fromJson(_decode(row.rawJson)))
        .toList();
  }

  Future<ModuleProgressModel?> _readCachedModuleProgress(
    String moduleId,
  ) async {
    final row = await _database?.getCachedModuleProgress(moduleId);
    if (row == null) return null;
    return ModuleProgressModel.fromJson(_decode(row.rawJson));
  }

  Future<void> _cacheModuleProgress(
    String courseId,
    ModuleProgressModel progress, {
    required bool dirty,
  }) async {
    await _database?.upsertCachedModuleProgress(
      CachedModuleProgressesCompanion.insert(
        moduleId: progress.moduleId,
        courseId: courseId,
        rawJson: jsonEncode(progress.toJson()),
        dirty: Value(dirty),
        cachedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> _cacheModuleProgresses(
    String courseId,
    List<ModuleProgressModel> progresses,
  ) async {
    final db = _database;
    if (db == null) return;
    await db.replaceCachedModuleProgresses(
      courseId,
      progresses
          .map(
            (progress) => CachedModuleProgressesCompanion.insert(
              moduleId: progress.moduleId,
              courseId: courseId,
              rawJson: jsonEncode(progress.toJson()),
              cachedAt: Value(DateTime.now()),
            ),
          )
          .toList(),
    );
  }

  Future<QuizModel?> _readCachedFinalQuiz(String courseId) async {
    final row = await _database?.getCachedFinalQuiz(courseId);
    if (row == null) return null;
    return QuizModel.fromJson(_decode(row.rawJson));
  }

  Future<void> _cacheFinalQuiz(String courseId, QuizModel quiz) async {
    await _database?.upsertCachedFinalQuiz(
      CachedFinalQuizzesCompanion.insert(
        courseId: courseId,
        rawJson: jsonEncode(quiz.toJson()),
        cachedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<FinalQuizUnlockResult?> _readCachedFinalQuizUnlock(
    String courseId,
  ) async {
    final row = await _database?.getCachedFinalQuizUnlock(courseId);
    if (row == null) return null;
    return FinalQuizUnlockResult.fromJson(_decode(row.rawJson));
  }

  Future<void> _cacheFinalQuizUnlock(
    String courseId,
    FinalQuizUnlockResult unlock,
  ) async {
    await _database?.upsertCachedFinalQuizUnlock(
      CachedFinalQuizUnlocksCompanion.insert(
        courseId: courseId,
        rawJson: jsonEncode(unlock.toJson()),
        cachedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<QuizAttemptModel>> getCachedQuizAttempts(String courseId) async {
    final rows = await _database?.getCachedQuizAttempts(courseId);
    if (rows == null) return const [];
    return rows
        .map((row) => QuizAttemptModel.fromJson(_decode(row.rawJson)))
        .toList();
  }

  Future<QuizAttemptModel?> getLatestCachedQuizAttempt({
    required String courseId,
    String? sectionId,
  }) async {
    final row = await _database?.getLatestCachedQuizAttempt(
      courseId: courseId,
      sectionId: sectionId,
    );
    if (row == null) return null;
    return QuizAttemptModel.fromJson(_decode(row.rawJson));
  }

  Future<void> _cacheQuizAttempt(QuizAttemptModel attempt) async {
    await _database?.upsertCachedQuizAttempt(
      CachedQuizAttemptsCompanion.insert(
        attemptId: attempt.id,
        courseId: attempt.courseId,
        quizId: attempt.quizId,
        sectionId: Value(attempt.sectionId),
        rawJson: jsonEncode(attempt.toJson()),
        pendingSync: Value(attempt.pendingSync),
        cachedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<CertificateModel>> _readCachedCertificates() async {
    final rows = await _database?.getCachedCertificates();
    if (rows == null) return const [];
    return rows
        .map((row) => CertificateModel.fromJson(_decode(row.rawJson)))
        .toList();
  }

  Future<void> _cacheCertificates(List<CertificateModel> certificates) async {
    final db = _database;
    if (db == null) return;
    await db.replaceCachedCertificates(
      certificates
          .map(
            (certificate) => CachedCertificatesCompanion.insert(
              certificateId: certificate.id,
              rawJson: jsonEncode(certificate.toJson()),
              cachedAt: Value(DateTime.now()),
            ),
          )
          .toList(),
    );
  }

  Future<void> _enqueue({
    required String endpoint,
    required String method,
    required Map<String, dynamic> payload,
  }) async {
    await _database?.addToSyncQueue(
      SyncQueueCompanion.insert(
        endpoint: endpoint,
        method: Value(method),
        payload: jsonEncode(payload),
      ),
    );
  }

  // ============================================
  // UTILS
  // ============================================

  Future<bool> _hasNetwork() async {
    final results = await _connectivity.checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }

  bool _canUseCache(Object error) {
    final exception = _extractApiException(error);
    return exception == null ||
        exception is NetworkException ||
        exception is TimeoutException ||
        exception is ServerException;
  }

  bool _canQueue(Object error) => _canUseCache(error);

  ApiException? _extractApiException(Object error) {
    if (error is ApiException) return error;
    if (error is DioException && error.error is ApiException) {
      return error.error! as ApiException;
    }
    return null;
  }

  ApiException _toApiException(
    Object error, {
    required String fallbackMessage,
  }) {
    final exception = _extractApiException(error);
    if (exception != null) return exception;
    if (error is DioException) {
      return ApiException(
        message: error.message ?? fallbackMessage,
        statusCode: error.response?.statusCode,
      );
    }
    return ApiException(message: error.toString());
  }

  Map<String, dynamic> _decode(String rawJson) =>
      jsonDecode(rawJson) as Map<String, dynamic>;

  List<Map<String, dynamic>> _readListPayload(dynamic data) {
    if (data is List<dynamic>) {
      return data.cast<Map<String, dynamic>>();
    }
    if (data is Map<String, dynamic> && data['results'] is List<dynamic>) {
      return (data['results'] as List<dynamic>).cast<Map<String, dynamic>>();
    }
    return const [];
  }

  ModuleModel? _findModule(CourseModel? course, String moduleId) {
    if (course == null) return null;
    for (final section in course.sections) {
      for (final module in section.modules) {
        if (module.id == moduleId) return module;
      }
    }
    return null;
  }

  int _maxInt(int? left, int? right) {
    final l = left ?? 0;
    final r = right ?? 0;
    return l > r ? l : r;
  }

  double _maxDouble(double? left, double? right) {
    final l = left ?? 0;
    final r = right ?? 0;
    return l > r ? l : r;
  }

  QuizAttemptModel _pendingAttempt({
    required String courseId,
    required String? quizId,
    required Map<String, String> answers,
    String? sectionId,
  }) => QuizAttemptModel(
    id: 'pending-${DateTime.now().millisecondsSinceEpoch}',
    quizId: quizId ?? '',
    sectionId: sectionId,
    courseId: courseId,
    scorePercent: 0,
    passed: false,
    answers: answers,
    createdAt: DateTime.now(),
    pendingSync: true,
  );
}

class FinalQuizUnlockResult {
  const FinalQuizUnlockResult({
    required this.canUnlock,
    required this.unlockReason,
    required this.globalProgressPercent,
    required this.minRequired,
    required this.allSectionQuizzesPassed,
  });

  factory FinalQuizUnlockResult.fromJson(Map<String, dynamic> json) {
    final details = json['details'] as Map<String, dynamic>? ?? const {};
    return FinalQuizUnlockResult(
      canUnlock:
          json['can_unlock'] as bool? ?? json['canUnlock'] as bool? ?? false,
      unlockReason:
          json['unlock_reason'] as String? ?? json['unlockReason'] as String?,
      globalProgressPercent:
          (details['global_progress_percent'] as num?)?.toDouble() ??
          (details['globalProgressPercent'] as num?)?.toDouble() ??
          0,
      minRequired:
          (details['min_required'] as num?)?.toDouble() ??
          (details['minRequired'] as num?)?.toDouble() ??
          0,
      allSectionQuizzesPassed:
          details['all_section_quizzes_passed'] as bool? ??
          details['allSectionQuizzesPassed'] as bool? ??
          false,
    );
  }

  final bool canUnlock;
  final String? unlockReason;
  final double globalProgressPercent;
  final double minRequired;
  final bool allSectionQuizzesPassed;

  Map<String, dynamic> toJson() => {
    'can_unlock': canUnlock,
    'unlock_reason': unlockReason,
    'details': {
      'global_progress_percent': globalProgressPercent,
      'min_required': minRequired,
      'all_section_quizzes_passed': allSectionQuizzesPassed,
    },
  };
}
