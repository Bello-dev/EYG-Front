import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/trainning/model/training_models.dart';

/// Training Repository.
class TrainingRepository {
  TrainingRepository({required ApiClient apiClient}) : _apiClient = apiClient;
  final ApiClient _apiClient;

  // ============================================
  // COURSES
  // ============================================

  /// List published courses.
  Future<List<CourseModel>> getCourses() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.courses);

      if (response.data is List<dynamic>) {
        return (response.data as List<dynamic>)
            .map((item) => CourseModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('results')) {
        return (data['results'] as List<dynamic>)
            .map((item) => CourseModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      return const [];
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Get course detail with modules + quiz (GET /training/courses/{id}/)
  Future<CourseModel> getCourseDetail(String courseId) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.courseDetail(courseId),
      );
      return CourseModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Fetch a short-lived secure access payload for a module asset.
  Future<ModuleModel> refreshModuleAccess({
    required String courseId,
    required ModuleModel module,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.moduleAccess(courseId, module.id),
      );
      final access = response.data as Map<String, dynamic>;
      final merged = <String, dynamic>{...module.toJson(), ...access};
      return ModuleModel.fromJson(merged);
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  // ============================================
  // QUIZ
  // ============================================

  /// Check final quiz unlock status.
  Future<FinalQuizUnlockResult> canUnlockFinalQuiz(String courseId) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.canUnlockFinalQuiz(courseId),
      );
      return FinalQuizUnlockResult.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Retrieve the current progress for a single module.
  Future<ModuleProgressModel> getModuleProgress({
    required String courseId,
    required String moduleId,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.moduleProgress(courseId, moduleId),
      );
      return ModuleProgressModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// List all progress records for the current course.
  Future<List<ModuleProgressModel>> listModuleProgress(String courseId) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.listModuleProgress(courseId),
      );

      if (response.data is List<dynamic>) {
        return (response.data as List<dynamic>)
            .map(
              (item) =>
                  ModuleProgressModel.fromJson(item as Map<String, dynamic>),
            )
            .toList();
      }

      final data = response.data as Map<String, dynamic>;
      final results = data['results'];
      if (results is List<dynamic>) {
        return results
            .map(
              (item) =>
                  ModuleProgressModel.fromJson(item as Map<String, dynamic>),
            )
            .toList();
      }

      return const [];
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Save module position immediately when a learner opens or reads a module.
  Future<ModuleProgressModel> saveModulePosition({
    required String courseId,
    required String moduleId,
    int? positionSeconds,
    int? scrollPercent,
    List<int>? pagesViewed,
    int? timeSpentSeconds,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (positionSeconds != null) data['position_seconds'] = positionSeconds;
      if (scrollPercent != null) data['scroll_percent'] = scrollPercent;
      if (pagesViewed != null && pagesViewed.isNotEmpty) {
        data['pages_viewed'] = pagesViewed;
      }
      if (timeSpentSeconds != null) {
        data['time_spent_seconds'] = timeSpentSeconds;
      }

      final response = await _apiClient.post(
        ApiEndpoints.saveModulePosition(courseId, moduleId),
        data: data,
      );
      return ModuleProgressModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Update module progress with content-type specific values.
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
  }) async {
    try {
      final data = <String, dynamic>{};
      if (lastPositionSeconds != null) {
        data['last_position_seconds'] = lastPositionSeconds;
      }
      if (timeSpentSeconds != null) {
        data['time_spent_seconds'] = timeSpentSeconds;
      }
      if (durationSeconds != null) data['duration_seconds'] = durationSeconds;
      if (lastPageViewed != null) data['last_page_viewed'] = lastPageViewed;
      if (totalPages != null) data['total_pages'] = totalPages;
      if (pagesViewed != null && pagesViewed.isNotEmpty) {
        data['pages_viewed'] = pagesViewed;
      }
      if (scrollPercent != null) data['scroll_percent'] = scrollPercent;

      final response = await _apiClient.post(
        ApiEndpoints.updateModuleProgress(courseId, moduleId),
        data: data,
      );
      return ModuleProgressModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Submit section quiz answers.
  ///
  /// [answers] maps question UUID -> selected option letter.
  Future<QuizAttemptModel> submitSectionQuiz({
    required String courseId,
    required Map<String, String> answers,
    String? sectionId,
    String? quizId,
  }) async {
    try {
      final data = <String, dynamic>{'answers': answers};
      if (sectionId != null) data['section_id'] = sectionId;
      if (quizId != null) data['quiz_id'] = quizId;

      final response = await _apiClient.post(
        ApiEndpoints.sectionQuiz(courseId),
        data: data,
      );

      return QuizAttemptModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Fetch final quiz questions (GET /training/courses/{courseId}/final-quiz/).
  Future<QuizModel> getFinalQuiz(String courseId) async {
    try {
      final response = await _apiClient.get(ApiEndpoints.finalQuiz(courseId));
      return QuizModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Submit final quiz answers.
  Future<QuizAttemptModel> submitFinalQuiz({
    required String courseId,
    required Map<String, String> answers,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.finalQuiz(courseId),
        data: {'answers': answers},
      );

      return QuizAttemptModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  // ============================================
  // CERTIFICATES
  // ============================================

  /// List my certificates (GET /training/certificates/)
  Future<List<CertificateModel>> getCertificates() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.certificates);

      if (response.data is List) {
        return (response.data as List<dynamic>)
            .map(
              (item) => CertificateModel.fromJson(item as Map<String, dynamic>),
            )
            .toList();
      }

      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('results')) {
        return (data['results'] as List<dynamic>)
            .map(
              (item) => CertificateModel.fromJson(item as Map<String, dynamic>),
            )
            .toList();
      }

      return [];
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }

  /// Retrieve progress tracking for a course.
  Future<ProgressTrackingModel> getProgress(String courseId) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.courseProgress(courseId),
      );
      return ProgressTrackingModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      final apiError = e.error;
      if (apiError is ApiException) throw apiError;
      throw ApiException(
        message: e.message ?? 'Network error',
        statusCode: e.response?.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString());
    }
  }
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
}
