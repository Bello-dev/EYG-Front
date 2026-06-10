import 'package:dio/dio.dart';

import '../core/models/paginated_result.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/auth/model/user_model.dart';
import '../features/mentees/model/mentee_model.dart';
import '../features/mentorship/model/mentor_model.dart';
import '../features/mentorship/model/mentor_status_model.dart';
import '../features/mentorship/model/session_model.dart';
import '../features/mentorship/model/supervision_link_model.dart';

/// Mentor Repository
///
/// Handles mentor profile, mentees, supervision links,
/// and mock stubs for mentor browsing & sessions (pending backend endpoints).
class MentorRepository {
  MentorRepository({required ApiClient apiClient}) : _apiClient = apiClient;
  final ApiClient _apiClient;

  // ============================================
  // MENTOR PROFILE
  // ============================================

  /// Get my mentor profile (GET /mentors/profile/)
  Future<UserModel> getMyProfile() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.mentorProfile);
      return _userFromMentorProfile(response.data as Map<String, dynamic>);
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

  /// Update my mentor profile (PATCH /mentors/profile/update/)
  Future<UserModel> updateMyProfile(Map<String, dynamic> data) async {
    try {
      final response = await _apiClient.patch(
        ApiEndpoints.updateMentorProfile,
        data: data,
      );
      return _userFromMentorProfile(response.data as Map<String, dynamic>);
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
  // ONBOARDING & CERTIFICATION STATUS
  // ============================================

  /// Certified mentors available during onboarding (GET /mentors/onboarding/mentor-candidates/)
  Future<List<MentorCandidateModel>> getOnboardingMentorCandidates({
    String? query,
    String? locality,
    int limit = 20,
  }) async {
    try {
      final params = <String, dynamic>{'limit': limit};
      if (query != null && query.isNotEmpty) params['query'] = query;
      if (locality != null && locality.isNotEmpty) {
        params['locality'] = locality;
      }

      final response = await _apiClient.get(
        ApiEndpoints.onboardingMentorCandidates,
        queryParameters: params,
      );

      final list = response.data as List<dynamic>;
      return list
          .map(
            (e) => MentorCandidateModel.fromJson(e as Map<String, dynamic>),
          )
          .toList();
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

  /// Current user's mentor certification status (GET /mentors/status/)
  Future<MentorStatusModel> getMentorStatus() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.mentorStatus);
      return MentorStatusModel.fromJson(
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

  // ============================================
  // MENTEES
  // ============================================

  /// List my mentees (GET /mentors/mentees/)
  Future<PaginatedResult<MenteeModel>> getMentees({
    int page = 1,
    int pageSize = 20,
    String? search,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'page_size': pageSize,
      };
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }

      final response = await _apiClient.get(
        ApiEndpoints.mentees,
        queryParameters: queryParams,
      );

      if (response.data is List) {
        final items = (response.data as List<dynamic>)
            .map((e) => MenteeModel.fromJson(e as Map<String, dynamic>))
            .toList();

        return PaginatedResult<MenteeModel>(
          items: items,
          totalCount: items.length,
          hasNextPage: false,
          hasPreviousPage: false,
        );
      }

      final data = response.data as Map<String, dynamic>;
      return PaginatedResult.fromJson(data, MenteeModel.fromJson);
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

  /// Add a new mentee (POST /mentors/mentees/add/)
  Future<MenteeModel> addMentee({
    required String fullName,
    int? age,
    String? phone,
    String? email,
    required String schoolStatus,
    String? schoolName,
    String? grade,
    String? notes,
  }) async {
    try {
      final splitName = fullName
          .trim()
          .split(RegExp(r'\s+'))
          .where((p) => p.isNotEmpty)
          .toList();
      if (splitName.length < 2) {
        throw const ValidationException(
          message: 'Please enter first and last name.',
          fieldErrors: {
            'full_name': ['Please provide at least two names.'],
          },
        );
      }
      final firstName = splitName.isEmpty ? fullName.trim() : splitName.first;
      final lastName = splitName.length > 1
          ? splitName.sublist(1).join(' ')
          : '';

      final body = <String, dynamic>{
        'first_name': firstName,
        'last_name': lastName,
        'school_status': schoolStatus,
        'force_create': false,
      };
      if (age != null) body['estimated_age'] = age;
      if (phone != null) body['personal_phone'] = phone;
      if (email != null) body['email'] = email;
      if (schoolName != null) body['school_name'] = schoolName;
      if (grade != null) body['grade'] = grade;
      if (notes != null) body['notes'] = notes;

      final response = await _apiClient.post(
        ApiEndpoints.addMentee,
        data: body,
      );

      return MenteeModel.fromJson(response.data as Map<String, dynamic>);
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

  /// Get mentee detail (GET /mentors/mentees/{id}/)
  Future<MenteeModel> getMenteeDetail(String menteeId) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.menteeDetail(menteeId),
      );
      return MenteeModel.fromJson(response.data as Map<String, dynamic>);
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

  /// Update mentee (PATCH /mentors/mentees/{id}/update/)
  Future<MenteeModel> updateMentee(
    String menteeId,
    Map<String, dynamic> data,
  ) async {
    try {
      final payload = <String, dynamic>{};
      if (data.containsKey('full_name') || data.containsKey('fullName')) {
        final fullName = (data['full_name'] ?? data['fullName'] ?? '')
            .toString()
            .trim();
        final splitName = fullName.split(RegExp(r'\s+'));
        payload['first_name'] = splitName.isEmpty ? fullName : splitName.first;
        payload['last_name'] = splitName.length > 1
            ? splitName.sublist(1).join(' ')
            : '';
      }

      if (data.containsKey('age') || data.containsKey('estimated_age')) {
        payload['estimated_age'] = data['estimated_age'] ?? data['age'];
      }

      if (data.containsKey('phone') || data.containsKey('personal_phone')) {
        payload['personal_phone'] = data['personal_phone'] ?? data['phone'];
      }

      if (data.containsKey('school_name') || data.containsKey('schoolName')) {
        payload['school_name'] = data['school_name'] ?? data['schoolName'];
      }

      if (data.containsKey('school_status') ||
          data.containsKey('schoolStatus')) {
        payload['school_status'] =
            data['school_status'] ?? data['schoolStatus'];
      }

      if (data.containsKey('email')) {
        payload['email'] = data['email'];
      }

      if (data.containsKey('grade')) {
        payload['grade'] = data['grade'];
      }

      if (data.containsKey('notes')) {
        payload['notes'] = data['notes'];
      }

      final response = await _apiClient.patch(
        ApiEndpoints.updateMentee(menteeId),
        data: payload,
      );
      return MenteeModel.fromJson(response.data as Map<String, dynamic>);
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
  // SUPERVISION LINKS
  // ============================================

  /// List my supervision links (GET /mentors/links/)
  Future<List<SupervisionLinkModel>> getSupervisionLinks() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.supervisionLinks);

      // Response could be a list or a paginated object
      if (response.data is List) {
        return (response.data as List<dynamic>)
            .map(
              (e) => SupervisionLinkModel.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      }

      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('results')) {
        return (data['results'] as List<dynamic>)
            .map(
              (e) => SupervisionLinkModel.fromJson(e as Map<String, dynamic>),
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

  /// Create supervision link (POST /mentors/links/create/)
  /// Requires SECTOR_CHIEF+ role.
  Future<SupervisionLinkModel> createSupervisionLink({
    required String mentorId,
    required String parentMentorId,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.createSupervisionLink,
        data: {'mentor': mentorId, 'parent_mentor': parentMentorId},
      );
      return SupervisionLinkModel.fromJson(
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

  /// Delete supervision link (DELETE /mentors/links/{id}/delete/)
  /// Requires SECTOR_CHIEF+ role.
  Future<void> deleteSupervisionLink(String linkId) async {
    try {
      await _apiClient.delete(ApiEndpoints.deleteSupervisionLink(linkId));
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
  // MENTOR BROWSING (MOCK — pending backend endpoint)
  // ============================================

  /// Browse / search all mentors.
  ///
  /// TODO: Replace mock with real API call once backend adds
  /// GET /mentors/ (or equivalent listing endpoint).
  Future<PaginatedResult<MentorModel>> getMentors({
    int page = 1,
    int pageSize = 20,
    String? searchQuery,
    List<String>? expertise,
    bool? availableOnly,
  }) async {
    // Mock: return empty paginated result
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return const PaginatedResult<MentorModel>(
      items: [],
      totalCount: 0,
      hasNextPage: false,
      hasPreviousPage: false,
    );
  }

  /// Get a single mentor's public profile by ID.
  ///
  /// TODO: Replace mock with real API call once backend adds
  /// GET /mentors/{id}/ endpoint.
  Future<MentorModel> getMentorDetail(String mentorId) async {
    // Mock: return a placeholder mentor
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final placeholder = UserModel(
      id: mentorId,
      phone: '',
      displayName: 'Mentor $mentorId',
      role: UserRole.mentor,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    return MentorModel(user: placeholder);
  }

  // ============================================
  // SESSIONS (MOCK — pending backend endpoint)
  // ============================================

  /// List user's mentorship sessions.
  ///
  /// TODO: Replace mock with real API call once backend adds
  /// GET /sessions/ (or equivalent) endpoint.
  Future<PaginatedResult<SessionModel>> getSessions({
    int page = 1,
    int pageSize = 20,
    SessionStatus? status,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return const PaginatedResult<SessionModel>(
      items: [],
      totalCount: 0,
      hasNextPage: false,
      hasPreviousPage: false,
    );
  }

  /// Book a mentorship session with a mentor.
  ///
  /// TODO: Replace mock with real API call once backend adds
  /// POST /sessions/ (or equivalent) endpoint.
  Future<SessionModel> bookSession({
    required String mentorId,
    required String title,
    required DateTime scheduledAt,
    int durationMinutes = 60,
    String? description,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final now = DateTime.now();
    return SessionModel(
      id: 'mock-session-${now.millisecondsSinceEpoch}',
      mentorId: mentorId,
      menteeId: 'current-user',
      title: title,
      description: description,
      scheduledAt: scheduledAt,
      durationMinutes: durationMinutes,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Cancel a scheduled session.
  ///
  /// TODO: Replace mock with real API call once backend adds
  /// POST /sessions/{id}/cancel/ (or equivalent) endpoint.
  Future<void> cancelSession(String sessionId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    // Mock: no-op
  }

  /// Rate a completed session.
  ///
  /// TODO: Replace mock with real API call once backend adds
  /// POST /sessions/{id}/rate/ (or equivalent) endpoint.
  Future<void> rateSession({
    required String sessionId,
    required int rating,
    String? feedback,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    // Mock: no-op
  }

  UserModel _userFromMentorProfile(Map<String, dynamic> data) {
    final user = data['user'];
    if (user is Map<String, dynamic>) {
      final profileBio = data['bio'] as String?;
      final parsed = UserModel.fromJson(user);
      return profileBio == null || profileBio.isEmpty
          ? parsed
          : parsed.copyWith(bio: profileBio);
    }
    return UserModel.fromJson(data);
  }
}
