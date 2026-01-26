import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/mentorship/model/mentor_model.dart';
import '../features/mentorship/model/session_model.dart';

/// Mentor Repository
///
/// Handles mentor-related operations with Django backend.
class MentorRepository {
  final ApiClient _apiClient;

  MentorRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  // ============================================
  // MENTORS
  // ============================================

  /// Get list of mentors with optional filters
  Future<PaginatedResult<MentorModel>> getMentors({
    int page = 1,
    int pageSize = 20,
    String? searchQuery,
    List<String>? expertise,
    bool? availableOnly,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'page_size': pageSize,
      };

      if (searchQuery != null && searchQuery.isNotEmpty) {
        queryParams['search'] = searchQuery;
      }
      if (expertise != null && expertise.isNotEmpty) {
        queryParams['expertise'] = expertise.join(',');
      }
      if (availableOnly == true) {
        queryParams['available'] = 'true';
      }

      final response = await _apiClient.get(
        ApiEndpoints.mentors,
        queryParameters: queryParams,
      );

      final data = response.data as Map<String, dynamic>;
      final results = (data['results'] as List<dynamic>)
          .map((e) => MentorModel.fromJson(e as Map<String, dynamic>))
          .toList();

      return PaginatedResult(
        items: results,
        totalCount: data['count'] as int,
        hasNextPage: data['next'] != null,
        hasPreviousPage: data['previous'] != null,
      );
    } on ApiException {
      rethrow;
    }
  }

  /// Get mentor detail by ID
  Future<MentorModel> getMentorDetail(String mentorId) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.mentorDetail(mentorId),
      );

      return MentorModel.fromJson(response.data as Map<String, dynamic>);
    } on ApiException {
      rethrow;
    }
  }

  // ============================================
  // SESSIONS
  // ============================================

  /// Get user's sessions
  Future<PaginatedResult<SessionModel>> getSessions({
    int page = 1,
    SessionStatus? status,
  }) async {
    try {
      final queryParams = <String, dynamic>{'page': page};
      if (status != null) {
        queryParams['status'] = status.value;
      }

      final response = await _apiClient.get(
        ApiEndpoints.sessions,
        queryParameters: queryParams,
      );

      final data = response.data as Map<String, dynamic>;
      final results = (data['results'] as List<dynamic>)
          .map((e) => SessionModel.fromJson(e as Map<String, dynamic>))
          .toList();

      return PaginatedResult(
        items: results,
        totalCount: data['count'] as int,
        hasNextPage: data['next'] != null,
        hasPreviousPage: data['previous'] != null,
      );
    } on ApiException {
      rethrow;
    }
  }

  /// Book a new session
  Future<SessionModel> bookSession({
    required String mentorId,
    required String title,
    required DateTime scheduledAt,
    int durationMinutes = 60,
    String? description,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.bookSession,
        data: {
          'mentor_id': mentorId,
          'title': title,
          'scheduled_at': scheduledAt.toIso8601String(),
          'duration_minutes': durationMinutes,
          'description': description,
        },
      );

      return SessionModel.fromJson(response.data as Map<String, dynamic>);
    } on ApiException {
      rethrow;
    }
  }

  /// Cancel a session
  Future<void> cancelSession(String sessionId) async {
    try {
      await _apiClient.post(ApiEndpoints.cancelSession(sessionId));
    } on ApiException {
      rethrow;
    }
  }

  /// Rate a completed session
  Future<void> rateSession({
    required String sessionId,
    required int rating,
    String? feedback,
  }) async {
    try {
      await _apiClient.post(
        ApiEndpoints.rateSession(sessionId),
        data: {
          'rating': rating,
          'feedback': feedback,
        },
      );
    } on ApiException {
      rethrow;
    }
  }
}

/// Paginated result wrapper
class PaginatedResult<T> {
  final List<T> items;
  final int totalCount;
  final bool hasNextPage;
  final bool hasPreviousPage;

  const PaginatedResult({
    required this.items,
    required this.totalCount,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });
}
