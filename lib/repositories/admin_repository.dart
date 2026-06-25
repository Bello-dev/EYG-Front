/// Repository for admin dashboard API calls
library;

import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/network/api_endpoints.dart';
import '../features/admin/model/admin_models.dart';
import '../features/auth/model/user_model.dart';

class AdminRepository {
  AdminRepository(this._dio);
  final Dio _dio;
  final Dio _externalUploadDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(minutes: 20),
      receiveTimeout: const Duration(minutes: 5),
      responseType: ResponseType.plain,
    ),
  );

  /// Get week overview statistics
  Future<WeekOverviewModel> getWeekOverview({DateTime? weekStartDate}) async {
    final response = await _dio.get(ApiEndpoints.dashboardStats);
    final data = response.data as Map<String, dynamic>;

    SessionAnalyticsModel? sessionAnalytics;
    try {
      sessionAnalytics = await getSessionAnalytics(weeks: 1);
    } catch (_) {
      sessionAnalytics = null;
    }

    final now = DateTime.now();
    final requestedDate = weekStartDate ?? now;
    final normalized = DateTime(
      requestedDate.year,
      requestedDate.month,
      requestedDate.day,
    );
    final weekStart = normalized.subtract(
      Duration(days: normalized.weekday - DateTime.monday),
    );
    final weekEnd = weekStart.add(const Duration(days: 6));

    final totalReports = (data['total_reports'] as int?) ?? 0;
    final approvedReports = (data['approved_reports'] as int?) ?? 0;
    final flaggedReports = (data['flagged_reports'] as int?) ?? 0;
    final processingReports = (totalReports - approvedReports - flaggedReports)
        .clamp(0, totalReports);

    final sessionTotal = sessionAnalytics?.totalSessions ?? 0;
    final attendanceRate = sessionAnalytics?.attendanceRate ?? 0.0;
    final present = (sessionTotal * attendanceRate).round();

    return WeekOverviewModel.fromJson({
      'week_start_date': weekStart.toIso8601String(),
      'week_end': weekEnd.toIso8601String(),
      'reports': {
        'total': totalReports,
        'approved': approvedReports,
        'flagged': flaggedReports,
        'processing': processingReports,
      },
      'sessions': {
        'total': sessionTotal,
        'present': present,
        'absent': sessionTotal - present,
        'excused': 0,
        'total_time_minutes': sessionAnalytics?.byWeek.isNotEmpty == true
            ? (sessionAnalytics!.byWeek.first.totalHours * 60).round()
            : 0,
      },
      'risks': {
        'total': (data['pending_risks'] as int?) ?? 0,
        'pending': (data['pending_risks'] as int?) ?? 0,
        'resolved': 0,
        'by_type': <String, int>{},
        'by_severity': <String, int>{},
      },
    });
  }

  Future<List<MentorStatsModel>> getMentorsStats({
    String? searchQuery,
    String? certificationFilter,
    String? sortBy,
  }) async {
    final params = <String, dynamic>{};
    if (searchQuery != null) params['search'] = searchQuery;
    if (certificationFilter != null) params['certified'] = certificationFilter;
    if (sortBy != null) params['sort_by'] = sortBy;

    final response = await _dio.get(
      ApiEndpoints.dashboardMentors,
      queryParameters: params,
    );

    final list = response.data as List<dynamic>;
    return list.map((m) => MentorStatsModel.fromJson(m)).toList();
  }

  Future<MentorStatsModel> getMentorDetail(String mentorId) async {
    final response = await _dio.get(
      ApiEndpoints.dashboardMentorStats(mentorId),
    );
    return MentorStatsModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<MenteeStatsModel>> getMenteesStats({
    String? schoolStatusFilter,
    String? riskFilter,
    String? sortBy,
  }) async {
    final params = <String, dynamic>{};
    if (schoolStatusFilter != null) {
      params['school_status'] = schoolStatusFilter;
    }
    if (riskFilter != null) params['risk_status'] = riskFilter;
    if (sortBy != null) params['sort_by'] = sortBy;

    final response = await _dio.get(
      ApiEndpoints.dashboardMentees,
      queryParameters: params,
    );

    final list = response.data as List<dynamic>;
    return list.map((m) => MenteeStatsModel.fromJson(m)).toList();
  }

  Future<List<RiskFlagModel>> getRiskFlags({
    String? typeFilter,
    String? severityFilter,
    String? statusFilter,
  }) async {
    final params = <String, dynamic>{'status': statusFilter ?? 'all'};
    if (typeFilter != null && typeFilter.isNotEmpty) {
      params['type'] = typeFilter;
    }

    final response = await _dio.get(
      ApiEndpoints.dashboardRisks,
      queryParameters: params,
    );
    final list = response.data as List<dynamic>;

    return list
        .map((entry) => RiskFlagModel.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<PerformanceTrendModel> getPerformanceTrends({int days = 28}) async {
    final response = await _dio.get(
      ApiEndpoints.dashboardTrends,
      queryParameters: {'days': days},
    );

    return PerformanceTrendModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<SessionAnalyticsModel> getSessionAnalytics({
    String? mentorId,
    int? weeks,
  }) async {
    final params = <String, dynamic>{};
    if (mentorId != null) params['mentor_id'] = mentorId;
    if (weeks != null) params['weeks'] = weeks;

    final response = await _dio.get(
      ApiEndpoints.dashboardSessions,
      queryParameters: params,
    );

    return SessionAnalyticsModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<AdminAnalyticsModel> getAnalytics() async {
    final response = await _dio.get(ApiEndpoints.dashboardAnalytics);
    return AdminAnalyticsModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<AdminUserModel>> getAdminUsers({
    String? search,
    UserRole? role,
    String? status,
  }) async {
    final params = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (role != null) params['role'] = role.value;
    if (status != null && status.isNotEmpty) params['status'] = status;

    final response = await _dio.get(
      ApiEndpoints.adminUsers,
      queryParameters: params,
    );
    final data = response.data;
    final list = data is Map<String, dynamic>
        ? (data['results'] as List<dynamic>? ?? <dynamic>[])
        : (data as List<dynamic>? ?? <dynamic>[]);
    return list
        .map((entry) => AdminUserModel.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<AdminUserModel> createAdminUser({
    required String phoneNumber,
    required String displayName,
    required UserRole role,
    String? email,
    String? firstName,
    String? lastName,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminUsers,
      data: {
        'phone_number': phoneNumber,
        'display_name': displayName,
        'role': role.value,
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (firstName != null) 'first_name': firstName.trim(),
        if (lastName != null) 'last_name': lastName.trim(),
        'profile_complete': displayName.trim().isNotEmpty,
      },
    );
    return AdminUserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AdminUserModel> updateAdminUser(
    String userId, {
    String? phoneNumber,
    String? email,
    String? displayName,
    String? firstName,
    String? lastName,
    UserRole? role,
    bool? isBanned,
    bool? isActive,
    bool? profileComplete,
  }) async {
    final data = <String, dynamic>{};
    if (phoneNumber != null) data['phone_number'] = phoneNumber.trim();
    if (email != null) data['email'] = email.trim();
    if (displayName != null) data['display_name'] = displayName.trim();
    if (firstName != null) data['first_name'] = firstName.trim();
    if (lastName != null) data['last_name'] = lastName.trim();
    if (role != null) data['role'] = role.value;
    if (isBanned != null) data['is_banned'] = isBanned;
    if (isActive != null) data['is_active'] = isActive;
    if (profileComplete != null) data['profile_complete'] = profileComplete;

    final response = await _dio.patch(
      ApiEndpoints.adminUserDetail(userId),
      data: data,
    );
    return AdminUserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteAdminUser(String userId) async {
    await _dio.delete(ApiEndpoints.adminUserDetail(userId));
  }

  Future<List<AdminCourseModel>> getAdminCourses({
    String? search,
    String? status,
  }) async {
    final params = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (status != null && status.isNotEmpty) params['status'] = status;

    final response = await _dio.get(
      ApiEndpoints.adminCourses,
      queryParameters: params,
    );
    final list = response.data as List<dynamic>;
    return list
        .map(
          (entry) => AdminCourseModel.fromJson(entry as Map<String, dynamic>),
        )
        .toList();
  }

  Future<AdminCourseModel> getAdminCourse(String courseId) async {
    final response = await _dio.get(ApiEndpoints.adminCourseDetail(courseId));
    return AdminCourseModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AdminCourseModel> createAdminCourse({
    required String title,
    required String description,
    required int minGlobalProgress,
    required int minPassScore,
    required int rewardGerms,
    required bool isCertificationCourse,
    required bool requiredForMentorCertification,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminCourses,
      data: {
        'title': title.trim(),
        'description': description.trim(),
        'min_global_progress': minGlobalProgress,
        'min_pass_score': minPassScore,
        'reward_germs': rewardGerms,
        'is_certification_course': isCertificationCourse,
        'required_for_mentor_certification': requiredForMentorCertification,
        'is_published': false,
      },
    );
    return AdminCourseModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AdminCourseModel> updateAdminCourse(
    String courseId, {
    String? title,
    String? description,
    int? minGlobalProgress,
    int? minPassScore,
    int? rewardGerms,
    bool? isCertificationCourse,
    bool? requiredForMentorCertification,
  }) async {
    final data = <String, dynamic>{};
    if (title != null) data['title'] = title.trim();
    if (description != null) data['description'] = description.trim();
    if (minGlobalProgress != null) {
      data['min_global_progress'] = minGlobalProgress;
    }
    if (minPassScore != null) data['min_pass_score'] = minPassScore;
    if (rewardGerms != null) data['reward_germs'] = rewardGerms;
    if (isCertificationCourse != null) {
      data['is_certification_course'] = isCertificationCourse;
    }
    if (requiredForMentorCertification != null) {
      data['required_for_mentor_certification'] =
          requiredForMentorCertification;
    }

    final response = await _dio.patch(
      ApiEndpoints.adminCourseDetail(courseId),
      data: data,
    );
    return AdminCourseModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteAdminCourse(String courseId) async {
    await _dio.delete(ApiEndpoints.adminCourseDetail(courseId));
  }

  Future<AdminSectionModel> createAdminSection({
    required String courseId,
    required String title,
    required String description,
    required int orderIndex,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminCourseSections(courseId),
      data: {
        'title': title.trim(),
        'description': description.trim(),
        'order_index': orderIndex,
      },
    );
    return AdminSectionModel.fromJson({
      ...(response.data as Map<String, dynamic>),
      'modules': <dynamic>[],
      'quiz': <String, dynamic>{},
    });
  }

  Future<AdminSectionModel> updateAdminSection({
    required String courseId,
    required String sectionId,
    String? title,
    String? description,
    int? orderIndex,
  }) async {
    final data = <String, dynamic>{};
    if (title != null) data['title'] = title.trim();
    if (description != null) data['description'] = description.trim();
    if (orderIndex != null) data['order_index'] = orderIndex;
    final response = await _dio.patch(
      ApiEndpoints.adminCourseSectionDetail(courseId, sectionId),
      data: data,
    );
    return AdminSectionModel.fromJson({
      ...(response.data as Map<String, dynamic>),
      'modules': <dynamic>[],
      'quiz': <String, dynamic>{},
    });
  }

  Future<void> deleteAdminSection({
    required String courseId,
    required String sectionId,
  }) async {
    await _dio.delete(
      ApiEndpoints.adminCourseSectionDetail(courseId, sectionId),
    );
  }

  Future<AdminModuleModel> createAdminModule({
    required String courseId,
    required String sectionId,
    required String title,
    required String type,
    required String textContent,
    required int orderIndex,
    int? durationMinutes,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminCourseModules(courseId, sectionId),
      data: {
        'title': title.trim(),
        'type': type,
        'text_content': textContent.trim(),
        'order_index': orderIndex,
        ...durationMinutes == null
            ? const <String, dynamic>{}
            : {'duration_minutes': durationMinutes},
      },
    );
    return AdminModuleModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AdminModuleModel> updateAdminModule({
    required String courseId,
    required String sectionId,
    required String moduleId,
    String? title,
    String? type,
    String? textContent,
    int? orderIndex,
    int? durationMinutes,
  }) async {
    final data = <String, dynamic>{};
    if (title != null) data['title'] = title.trim();
    if (type != null) data['type'] = type;
    if (textContent != null) data['text_content'] = textContent.trim();
    if (orderIndex != null) data['order_index'] = orderIndex;
    if (durationMinutes != null) data['duration_minutes'] = durationMinutes;
    final response = await _dio.patch(
      ApiEndpoints.adminCourseModuleDetail(courseId, sectionId, moduleId),
      data: data,
    );
    return AdminModuleModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteAdminModule({
    required String courseId,
    required String sectionId,
    required String moduleId,
  }) async {
    await _dio.delete(
      ApiEndpoints.adminCourseModuleDetail(courseId, sectionId, moduleId),
    );
  }

  Future<AdminModuleModel> uploadAdminModuleAsset({
    required String courseId,
    required String moduleId,
    required String filename,
    required String mimeType,
    required int fileSize,
    required Stream<List<int>> fileStream,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final initResponse = await _dio.post(
      ApiEndpoints.moduleUploadInit(courseId, moduleId),
      data: {
        'filename': filename,
        'mime_type': mimeType,
        'file_size': fileSize,
      },
    );
    final initData = initResponse.data as Map<String, dynamic>;
    final uploadMethod = (initData['upload_method'] ?? '').toString();
    final uploadUrl = (initData['upload_url'] ?? '').toString();
    final headers = _stringHeaders(initData['headers']);

    if (uploadUrl.isEmpty) {
      throw DioException(
        requestOptions: initResponse.requestOptions,
        message: 'Invalid upload session.',
      );
    }

    if (uploadMethod == 'PUT') {
      await _uploadR2Asset(
        uploadUrl: uploadUrl,
        headers: headers,
        mimeType: mimeType,
        fileSize: fileSize,
        fileStream: fileStream,
        onSendProgress: onSendProgress,
      );
    } else if (uploadMethod == 'TUS') {
      await _uploadTusAsset(
        uploadUrl: uploadUrl,
        headers: headers,
        filename: filename,
        mimeType: mimeType,
        fileSize: fileSize,
        fileStream: fileStream,
        onSendProgress: onSendProgress,
      );
    } else {
      throw DioException(
        requestOptions: initResponse.requestOptions,
        message: 'Unsupported upload method.',
      );
    }

    final completeResponse = await _dio.post(
      ApiEndpoints.moduleUploadComplete(courseId, moduleId),
      data: uploadMethod == 'PUT'
          ? {
              'object_key': initData['object_key']?.toString() ?? '',
              'mime_type': mimeType,
              'original_filename': filename,
            }
          : const <String, dynamic>{},
    );

    return AdminModuleModel.fromJson(
      completeResponse.data as Map<String, dynamic>,
    );
  }

  Future<void> _uploadR2Asset({
    required String uploadUrl,
    required Map<String, String> headers,
    required String mimeType,
    required int fileSize,
    required Stream<List<int>> fileStream,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    await _externalUploadDio.put<void>(
      uploadUrl,
      data: fileStream,
      options: Options(
        headers: {
          ...headers,
          'Content-Type': mimeType,
          'Content-Length': fileSize,
        },
        contentType: mimeType,
      ),
      onSendProgress: onSendProgress,
    );
  }

  Future<void> _uploadTusAsset({
    required String uploadUrl,
    required Map<String, String> headers,
    required String filename,
    required String mimeType,
    required int fileSize,
    required Stream<List<int>> fileStream,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final createResponse = await _externalUploadDio.post<void>(
      uploadUrl,
      options: Options(
        headers: {
          ...headers,
          'Tus-Resumable': '1.0.0',
          'Upload-Length': fileSize,
          'Upload-Metadata': _tusMetadata({
            'filename': filename,
            'filetype': mimeType,
          }),
        },
        validateStatus: (status) =>
            status != null && status >= 200 && status < 400,
      ),
    );
    final location = createResponse.headers.value('location');
    if (location == null || location.isEmpty) {
      throw DioException(
        requestOptions: createResponse.requestOptions,
        message: 'Missing TUS upload location.',
      );
    }

    final resolvedUploadUrl = Uri.parse(uploadUrl).resolve(location).toString();
    await _externalUploadDio.patch<void>(
      resolvedUploadUrl,
      data: fileStream,
      options: Options(
        headers: {
          ...headers,
          'Tus-Resumable': '1.0.0',
          'Upload-Offset': 0,
          'Content-Type': 'application/offset+octet-stream',
          'Content-Length': fileSize,
        },
        contentType: 'application/offset+octet-stream',
        validateStatus: (status) =>
            status != null && status >= 200 && status < 400,
      ),
      onSendProgress: onSendProgress,
    );
  }

  Map<String, String> _stringHeaders(Object? rawHeaders) {
    if (rawHeaders is! Map) return const {};
    return {
      for (final entry in rawHeaders.entries)
        entry.key.toString(): entry.value.toString(),
    };
  }

  String _tusMetadata(Map<String, String> values) => values.entries
      .map((entry) => '${entry.key} ${base64Encode(utf8.encode(entry.value))}')
      .join(',');

  Future<AdminQuizModel> saveAdminSectionQuiz({
    required String courseId,
    required String sectionId,
    required int minPassScore,
    required List<Map<String, dynamic>> questions,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminSectionQuiz(courseId, sectionId),
      data: {'min_pass_score': minPassScore, 'questions': questions},
    );
    return AdminQuizModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteAdminSectionQuiz({
    required String courseId,
    required String sectionId,
  }) async {
    await _dio.delete(ApiEndpoints.adminSectionQuiz(courseId, sectionId));
  }

  Future<AdminQuizModel> saveAdminFinalQuiz({
    required String courseId,
    required int minPassScore,
    required List<Map<String, dynamic>> questions,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminFinalQuiz(courseId),
      data: {'min_pass_score': minPassScore, 'questions': questions},
    );
    return AdminQuizModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteAdminFinalQuiz(String courseId) async {
    await _dio.delete(ApiEndpoints.adminFinalQuiz(courseId));
  }

  Future<AdminCourseValidationModel> validateAdminCourse(
    String courseId,
  ) async {
    final response = await _dio.get(ApiEndpoints.adminCourseValidate(courseId));
    return AdminCourseValidationModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<AdminCourseModel> publishAdminCourse(String courseId) async {
    final response = await _dio.post(ApiEndpoints.adminCoursePublish(courseId));
    return AdminCourseModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AdminCourseModel> unpublishAdminCourse(String courseId) async {
    final response = await _dio.post(
      ApiEndpoints.adminCourseUnpublish(courseId),
    );
    return AdminCourseModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AdminCourseModel> reorderAdminCourse({
    required String courseId,
    required List<Map<String, dynamic>> sections,
    required List<Map<String, dynamic>> modules,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminCourseReorder(courseId),
      data: {'sections': sections, 'modules': modules},
    );
    return AdminCourseModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<AdminDailyQuoteModel>> getDailyQuotes() async {
    final response = await _dio.get(ApiEndpoints.adminQuotes);
    final list = response.data as List<dynamic>;
    return list
        .map(
          (entry) =>
              AdminDailyQuoteModel.fromJson(entry as Map<String, dynamic>),
        )
        .toList();
  }

  Future<AdminDailyQuoteModel> createDailyQuote({
    required String textContentEn,
    required String textContentFr,
    String? author,
    DateTime? startsAt,
    DateTime? expiresAt,
  }) async {
    final start = startsAt ?? DateTime.now();
    final response = await _dio.post(
      ApiEndpoints.adminQuotes,
      data: {
        'text_content_en': textContentEn,
        'text_content_fr': textContentFr,
        'author': author ?? '',
        'starts_at': start.toUtc().toIso8601String(),
        'expires_at': (expiresAt ?? start.add(const Duration(hours: 24)))
            .toUtc()
            .toIso8601String(),
        'is_active': true,
      },
    );
    return AdminDailyQuoteModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AdminDailyQuoteModel> updateDailyQuote(
    String quoteId, {
    String? textContent,
    String? textContentEn,
    String? textContentFr,
    String? author,
    bool? isActive,
    DateTime? startsAt,
    DateTime? expiresAt,
  }) async {
    final data = <String, dynamic>{};
    if (textContent != null) data['text_content'] = textContent;
    if (textContentEn != null) data['text_content_en'] = textContentEn;
    if (textContentFr != null) data['text_content_fr'] = textContentFr;
    if (author != null) data['author'] = author;
    if (isActive != null) data['is_active'] = isActive;
    if (startsAt != null) {
      data['starts_at'] = startsAt.toUtc().toIso8601String();
    }
    if (expiresAt != null) {
      data['expires_at'] = expiresAt.toUtc().toIso8601String();
    }

    final response = await _dio.patch(
      ApiEndpoints.adminQuoteDetail(quoteId),
      data: data,
    );
    return AdminDailyQuoteModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteDailyQuote(String quoteId) async {
    await _dio.delete(ApiEndpoints.adminQuoteDetail(quoteId));
  }

  Future<List<int>> downloadExport({
    required String type,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final params = <String, dynamic>{'type': type};
    if (startDate != null) {
      params['start_date'] = startDate.toIso8601String().split('T').first;
    }
    if (endDate != null) {
      params['end_date'] = endDate.toIso8601String().split('T').first;
    }

    final response = await _dio.get<List<int>>(
      ApiEndpoints.dashboardExport,
      queryParameters: params,
      options: Options(responseType: ResponseType.bytes),
    );

    return response.data ?? [];
  }

  Future<void> resolveRisk(
    String riskId, {
    required String status,
    String? notes,
  }) async {
    await _dio.post(
      ApiEndpoints.resolveRisk(riskId),
      data: {'resolution_notes': notes ?? 'Marked as $status'},
    );
  }

  Future<void> markRiskNeedsFollowUp(String riskId) async =>
      resolveRisk(riskId, status: 'FLAGGED', notes: 'Marked for follow-up');

  Future<void> markRiskInterventionStarted(String riskId) async =>
      resolveRisk(riskId, status: 'FLAGGED', notes: 'Intervention started');

  Future<void> markRiskResolved(String riskId, {String? notes}) async =>
      resolveRisk(riskId, status: 'RESOLVED', notes: notes);
}
