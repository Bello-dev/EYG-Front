import 'package:dio/dio.dart';

import '../core/models/paginated_result.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/training/model/course_model.dart';

/// Training Repository
///
/// Handles LMS / course endpoints against `/training/`.
class TrainingRepository {
  final ApiClient _apiClient;

  TrainingRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  // ============================================
  // COURSES
  // ============================================

  /// List published courses (GET /training/courses/)
  Future<PaginatedResult<CourseModel>> getCourses({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.courses,
        queryParameters: {'page': page, 'page_size': pageSize},
      );

      // Handle both paginated response (Map) and direct list response
      if (response.data is List<dynamic>) {
        // Direct list response: [{ course1 }, { course2 }, ...]
        final courses = (response.data as List<dynamic>)
            .map((e) => CourseModel.fromJson(e as Map<String, dynamic>))
            .toList();
        return PaginatedResult(
          items: courses,
          totalCount: courses.length,
          hasNextPage: false,
          hasPreviousPage: false,
        );
      } else {
        // Paginated response: { "count": ..., "results": [...] }
        final data = response.data as Map<String, dynamic>;
        return PaginatedResult.fromJson(data, CourseModel.fromJson);
      }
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

  // ============================================
  // QUIZ
  // ============================================

  /// Submit quiz answers (POST /training/courses/{id}/quiz/)
  ///
  /// [answers] maps question UUID → selected option ("A", "B", "C", or "D").
  /// Returns a map with `score`, `passed`, and optionally a new certificate.
  Future<QuizResult> submitQuiz({
    required String courseId,
    required Map<String, String> answers,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.submitQuiz(courseId),
        data: {'answers': answers},
      );

      final data = response.data as Map<String, dynamic>;
      return QuizResult(
        score: data['score'] as int? ?? 0,
        passed: data['passed'] as bool? ?? false,
        certificate: data['certificate'] != null
            ? CertificateModel.fromJson(
                data['certificate'] as Map<String, dynamic>,
              )
            : null,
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

  // ============================================
  // CERTIFICATES
  // ============================================

  /// List my certificates (GET /training/certificates/)
  Future<List<CertificateModel>> getCertificates() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.certificates);

      if (response.data is List) {
        return (response.data as List<dynamic>)
            .map((e) => CertificateModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('results')) {
        return (data['results'] as List<dynamic>)
            .map((e) => CertificateModel.fromJson(e as Map<String, dynamic>))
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
}

/// Quiz submission result
class QuizResult {
  final int score;
  final bool passed;
  final CertificateModel? certificate;

  const QuizResult({
    required this.score,
    required this.passed,
    this.certificate,
  });
}
