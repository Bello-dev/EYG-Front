/// Repository for admin dashboard API calls
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/network/api_endpoints.dart';
import '../features/admin/model/admin_models.dart';
import '../features/auth/model/user_model.dart';
import '../features/trainning/model/training_models.dart';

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

  static Options? _stepUpOptions(String? stepUpToken) {
    if (stepUpToken == null || stepUpToken.isEmpty) return null;
    return Options(headers: {'X-Admin-Step-Up': stepUpToken});
  }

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

    int asInt(Object? value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    final totalReports = asInt(data['total_reports'] ?? data['totalReports']);
    final approvedReports = asInt(
      data['approved_reports'] ?? data['approvedReports'],
    );
    final flaggedReports = asInt(
      data['flagged_reports'] ?? data['flaggedReports'],
    );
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
        'total': asInt(data['pending_risks'] ?? data['pendingRisks']),
        'pending': asInt(data['pending_risks'] ?? data['pendingRisks']),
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
    String? excludeUserId,
  }) async {
    final params = <String, dynamic>{};
    if (searchQuery != null) params['search'] = searchQuery;
    if (certificationFilter != null) params['certified'] = certificationFilter;
    if (sortBy != null) params['sort_by'] = sortBy;
    if (excludeUserId != null && excludeUserId.isNotEmpty) {
      params['exclude_user_id'] = excludeUserId;
    }

    final response = await _dio.get(
      ApiEndpoints.dashboardMentors,
      queryParameters: params,
    );

    final list = response.data as List<dynamic>;
    return list.map((m) => MentorStatsModel.fromJson(m)).toList();
  }

  Future<List<Map<String, dynamic>>> getSectorReports({
    String? mentorId,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.dashboardReports,
      queryParameters: mentorId == null ? null : {'mentor_id': mentorId},
    );
    return (response.data as List<dynamic>)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<Map<String, dynamic>> getSectorReport(String reportId) async {
    final response = await _dio.get(ApiEndpoints.dashboardReport(reportId));
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> reviewSectorReport(
    String reportId, {
    required String status,
    required String responseText,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.dashboardReportReview(reportId),
      data: {'status': status, 'response': responseText},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> getMentorMentees(String mentorId) async {
    final response = await _dio.get(
      ApiEndpoints.dashboardMentorMentees(mentorId),
    );
    return (response.data as List<dynamic>)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<Map<String, dynamic>> getMentorProgress(String mentorId) async {
    final response = await _dio.get(
      ApiEndpoints.dashboardMentorProgress(mentorId),
    );
    return Map<String, dynamic>.from(response.data as Map);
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

  Future<Map<String, dynamic>> getHqV2Analytics() async {
    final response = await _dio.get(ApiEndpoints.v2Analytics);
    return _snakeizeMap(response.data as Map);
  }

  /// Classement des mentores (`month`, `quarter` ou `year`), limité au périmètre du compte.
  Future<Map<String, dynamic>> getMentorRanking(String period) async {
    final response = await _dio.get(
      ApiEndpoints.v2Ranking,
      queryParameters: {'period': period},
    );
    return _snakeizeMap(response.data as Map);
  }

  Future<List<String>> getAdminUserCities() async {
    final response = await _dio.get(ApiEndpoints.adminUserCities);
    final data = response.data;
    if (data is! List) return const [];
    return data
        .map((entry) => entry.toString().trim())
        .where((city) => city.isNotEmpty)
        .toList();
  }

  Future<List<AdminUserModel>> getAdminUsers({
    String? search,
    UserRole? role,
    String? status,
    bool? offlineManaged,
    String? city,
  }) async {
    final params = <String, dynamic>{'page_size': 100};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (role != null) params['role'] = role.value;
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (offlineManaged != null) {
      params['offline_managed'] = offlineManaged ? 'true' : 'false';
    }
    if (city != null && city.trim().isNotEmpty) {
      params['city'] = city.trim();
    }

    final users = <AdminUserModel>[];
    var page = 1;
    while (page <= 40) {
      params['page'] = page;
      final response = await _dio.get(
        ApiEndpoints.adminUsers,
        queryParameters: params,
      );
      final data = response.data;
      final list = data is Map<String, dynamic>
          ? (data['results'] as List<dynamic>? ?? <dynamic>[])
          : (data as List<dynamic>? ?? <dynamic>[]);
      users.addAll(
        list.map(
          (entry) => AdminUserModel.fromJson(entry as Map<String, dynamic>),
        ),
      );
      final hasNext = data is Map<String, dynamic> && data['next'] != null;
      if (!hasNext || list.isEmpty) break;
      page += 1;
    }
    return users;
  }

  Future<AdminUserModel> createAdminUser({
    required String phoneNumber,
    required String displayName,
    required UserRole role,
    String? email,
    String? firstName,
    String? lastName,
    List<String> supervisedMentorIds = const [],
    String? stepUpToken,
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
        if (role == UserRole.sectorChief)
          'supervised_mentor_ids': supervisedMentorIds,
        // Every new account completes country and city on first login.
        'profile_complete': false,
      },
      options: _stepUpOptions(stepUpToken),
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
    List<String>? supervisedMentorIds,
    String? stepUpToken,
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
    if (supervisedMentorIds != null) {
      data['supervised_mentor_ids'] = supervisedMentorIds;
    }

    final response = await _dio.patch(
      ApiEndpoints.adminUserDetail(userId),
      data: data,
      options: _stepUpOptions(stepUpToken),
    );
    return AdminUserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteAdminUser(String userId, {String? stepUpToken}) async {
    await _dio.delete(
      ApiEndpoints.adminUserDetail(userId),
      options: _stepUpOptions(stepUpToken),
    );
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

  Future<void> deleteAdminCourse(String courseId, {String? stepUpToken}) async {
    await _dio.delete(
      ApiEndpoints.adminCourseDetail(courseId),
      options: _stepUpOptions(stepUpToken),
    );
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

  Future<AdminModuleModel> deleteAdminModuleAsset({
    required String courseId,
    required String sectionId,
    required String moduleId,
  }) async {
    final response = await _dio.delete(
      ApiEndpoints.adminCourseModuleAsset(courseId, sectionId, moduleId),
    );
    return AdminModuleModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ModuleModel> refreshModuleAccess({
    required String courseId,
    required ModuleModel module,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.moduleAccess(courseId, module.id),
    );
    final access = _asJsonMap(response.data);
    return ModuleModel.fromJson({...module.toJson(), ...access});
  }

  Future<AdminModuleModel> uploadAdminModuleAsset({
    required String courseId,
    required String moduleId,
    required String filename,
    required String mimeType,
    required int fileSize,
    required List<int> fileBytes,
    void Function(int sent, int total)? onSendProgress,
    void Function()? onFinalizing,
    void Function(double fraction)? onProcessing,
    bool waitForVideoReady = false,
  }) async {
    final initResponse = await _dio.post(
      ApiEndpoints.moduleUploadInit(courseId, moduleId),
      data: {
        'filename': filename,
        'mime_type': mimeType,
        'file_size': fileSize,
      },
    );
    final initData = _asJsonMap(initResponse.data);
    final uploadMethod = _jsonString(initData, 'uploadMethod', 'upload_method');
    final uploadUrl = _jsonString(initData, 'uploadUrl', 'upload_url');
    final headers = _uploadHeaders(initData['headers']);
    final payload = Uint8List.fromList(fileBytes);

    switch (uploadMethod) {
      case 'PUT':
        if (uploadUrl.isEmpty) {
          throw DioException(
            requestOptions: initResponse.requestOptions,
            message: 'Invalid upload session.',
          );
        }
        await _uploadR2Asset(
          uploadUrl: uploadUrl,
          headers: headers,
          mimeType: mimeType,
          fileSize: fileSize,
          fileBytes: payload,
          onSendProgress: onSendProgress,
        );
      case 'SERVER':
        await _uploadServerVideo(
          courseId: courseId,
          moduleId: moduleId,
          uploadUrl: uploadUrl,
          mimeType: mimeType,
          fileBytes: payload,
          onSendProgress: onSendProgress,
          requestOptions: initResponse.requestOptions,
        );
      default:
        throw DioException(
          requestOptions: initResponse.requestOptions,
          message: 'Unsupported upload method: $uploadMethod',
        );
    }

    onFinalizing?.call();

    final completeResponse = await _dio.post(
      ApiEndpoints.moduleUploadComplete(courseId, moduleId),
      data: uploadMethod == 'PUT'
          ? {
              'object_key': _jsonString(initData, 'objectKey', 'object_key'),
              'mime_type': mimeType,
              'original_filename': filename,
            }
          : const <String, dynamic>{},
    );

    final completeData = completeResponse.data;
    if (completeData is! Map<String, dynamic>) {
      throw DioException(
        requestOptions: completeResponse.requestOptions,
        message: 'Invalid finalize response.',
      );
    }

    if (waitForVideoReady || uploadMethod == 'SERVER') {
      await waitForModuleAssetReady(
        courseId: courseId,
        moduleId: moduleId,
        onProcessing: onProcessing,
      );
      final accessResponse = await _dio.get(
        ApiEndpoints.moduleAccess(courseId, moduleId),
      );
      final access = _asJsonMap(accessResponse.data);
      return AdminModuleModel.fromJson({...completeData, ...access});
    }

    return AdminModuleModel.fromJson(completeData);
  }

  Future<void> waitForModuleAssetReady({
    required String courseId,
    required String moduleId,
    void Function(double fraction)? onProcessing,
    Duration timeout = const Duration(minutes: 20),
    Duration interval = const Duration(seconds: 3),
  }) async {
    final deadline = DateTime.now().add(timeout);
    var attempt = 0;
    const maxAttempts = 400;

    while (DateTime.now().isBefore(deadline)) {
      attempt++;
      onProcessing?.call((attempt / maxAttempts).clamp(0.0, 0.98));

      final response = await _dio.get(
        ApiEndpoints.moduleAccess(courseId, moduleId),
      );
      final access = _asJsonMap(response.data);
      final status = _jsonString(
        access,
        'assetStatus',
        'asset_status',
      ).toUpperCase();

      if (status == 'READY') {
        onProcessing?.call(1.0);
        return;
      }
      if (status == 'FAILED') {
        throw DioException(
          requestOptions: response.requestOptions,
          message: 'Video processing failed on Bunny Stream.',
        );
      }

      await Future<void>.delayed(interval);
    }

    throw DioException(
      requestOptions: RequestOptions(
        path: ApiEndpoints.moduleAccess(courseId, moduleId),
      ),
      message: 'Video processing timed out before becoming ready.',
    );
  }

  Future<void> _uploadServerVideo({
    required String courseId,
    required String moduleId,
    required String uploadUrl,
    required String mimeType,
    required Uint8List fileBytes,
    void Function(int sent, int total)? onSendProgress,
    required RequestOptions requestOptions,
  }) async {
    final path = uploadUrl.startsWith('/')
        ? uploadUrl
        : ApiEndpoints.moduleUploadBinary(courseId, moduleId);

    await _dio.put<void>(
      path,
      data: fileBytes,
      options: Options(
        headers: {'Content-Type': mimeType},
        contentType: mimeType,
        sendTimeout: const Duration(minutes: 20),
        receiveTimeout: const Duration(minutes: 5),
      ),
      onSendProgress: onSendProgress,
    );
  }

  Future<void> _uploadR2Asset({
    required String uploadUrl,
    required Map<String, String> headers,
    required String mimeType,
    required int fileSize,
    required Uint8List fileBytes,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    await _externalUploadDio.put<void>(
      uploadUrl,
      data: fileBytes,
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

  Map<String, String> _stringHeaders(Object? rawHeaders) {
    if (rawHeaders is! Map) return const {};
    return {
      for (final entry in rawHeaders.entries)
        entry.key.toString(): entry.value.toString(),
    };
  }

  Map<String, dynamic> _asJsonMap(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  String _jsonString(
    Map<String, dynamic> json,
    String camelKey,
    String snakeKey,
  ) {
    for (final key in [camelKey, snakeKey]) {
      final value = json[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return '';
  }

  /// Presigned upload headers from the backend (R2 PUT).
  Map<String, String> _uploadHeaders(Object? rawHeaders) {
    final parsed = _stringHeaders(rawHeaders);
    if (parsed.isEmpty) return const {};

    String? pick(List<String> keys) {
      for (final key in keys) {
        final value = parsed[key];
        if (value != null && value.isNotEmpty) return value;
      }
      return null;
    }

    final normalized = <String, String>{};
    final signature = pick([
      'AuthorizationSignature',
      'authorizationSignature',
    ]);
    final expire = pick(['AuthorizationExpire', 'authorizationExpire']);
    final libraryId = pick(['LibraryId', 'libraryId']);
    final videoId = pick(['VideoId', 'videoId']);
    final contentType = pick(['Content-Type', 'contentType', 'ContentType']);

    if (signature != null) normalized['AuthorizationSignature'] = signature;
    if (expire != null) normalized['AuthorizationExpire'] = expire;
    if (libraryId != null) normalized['LibraryId'] = libraryId;
    if (videoId != null) normalized['VideoId'] = videoId;
    if (contentType != null) normalized['Content-Type'] = contentType;

    if (normalized.isNotEmpty) return normalized;
    return parsed;
  }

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

  Future<AdminCourseModel> publishAdminCourse(
    String courseId, {
    String? stepUpToken,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminCoursePublish(courseId),
      options: _stepUpOptions(stepUpToken),
    );
    return AdminCourseModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AdminCourseModel> unpublishAdminCourse(
    String courseId, {
    String? stepUpToken,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminCourseUnpublish(courseId),
      options: _stepUpOptions(stepUpToken),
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
    String? stepUpToken,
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
      options: _stepUpOptions(stepUpToken),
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
    String? stepUpToken,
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
      options: _stepUpOptions(stepUpToken),
    );
    return AdminDailyQuoteModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteDailyQuote(String quoteId, {String? stepUpToken}) async {
    await _dio.delete(
      ApiEndpoints.adminQuoteDetail(quoteId),
      options: _stepUpOptions(stepUpToken),
    );
  }

  Future<List<int>> downloadExport({
    required String type,
    DateTime? startDate,
    DateTime? endDate,
    String format = 'csv',
  }) async {
    final params = <String, dynamic>{'type': type, 'file_format': format};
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
      data: {'resolution_notes': notes ?? ''},
    );
  }

  /// Records a step on an open risk: FOLLOW_UP, INTERVENTION or RESOLVED.
  Future<RiskFlagModel> updateRiskProgress(
    String riskId, {
    required String progress,
    String notes = '',
  }) async {
    final response = await _dio.post(
      ApiEndpoints.riskProgress(riskId),
      data: {'progress': progress, 'notes': notes},
    );
    return RiskFlagModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<void> markRiskNeedsFollowUp(
    String riskId, {
    String notes = '',
  }) async => updateRiskProgress(riskId, progress: 'FOLLOW_UP', notes: notes);

  Future<void> markRiskInterventionStarted(
    String riskId, {
    String notes = '',
  }) async =>
      updateRiskProgress(riskId, progress: 'INTERVENTION', notes: notes);

  Future<void> markRiskResolved(String riskId, {String? notes}) async =>
      updateRiskProgress(riskId, progress: 'RESOLVED', notes: notes ?? '');

  Future<List<AdminIssuedCertificateModel>> getAdminCertificates({
    String? issuanceSource,
    String search = '',
    String? courseId,
    String? dateFrom,
    String? dateTo,
    int limit = 200,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.adminCertificates,
      queryParameters: {
        if (issuanceSource != null && issuanceSource.isNotEmpty)
          'issuance_source': issuanceSource,
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (courseId != null && courseId.isNotEmpty) 'course_id': courseId,
        if (dateFrom != null && dateFrom.isNotEmpty) 'date_from': dateFrom,
        if (dateTo != null && dateTo.isNotEmpty) 'date_to': dateTo,
        'limit': limit,
      },
    );
    final data = response.data;
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map(
          (e) => AdminIssuedCertificateModel.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  Future<AdminIssuedCertificateModel> issueAdminCertificate({
    required String mode,
    required String courseId,
    required int scorePercent,
    String recipientName = '',
    String? userId,
    DateTime? issuedAt,
    bool activateMentorCertification = false,
    String? stepUpToken,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminCertificatesIssue,
      data: {
        'mode': mode,
        'course_id': courseId,
        'score_percent': scorePercent,
        if (recipientName.trim().isNotEmpty)
          'recipient_name': recipientName.trim(),
        if (userId != null && userId.isNotEmpty) 'user_id': userId,
        if (issuedAt != null)
          'issued_at':
              '${issuedAt.year.toString().padLeft(4, '0')}-'
              '${issuedAt.month.toString().padLeft(2, '0')}-'
              '${issuedAt.day.toString().padLeft(2, '0')}',
        'activate_mentor_certification': activateMentorCertification,
      },
      options: _stepUpOptions(stepUpToken),
    );
    return AdminIssuedCertificateModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<Map<String, dynamic>> shareAdminCertificate({
    required String certificateId,
    String? stepUpToken,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminCertificateShare(certificateId),
      options: _stepUpOptions(stepUpToken),
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}

/// L’API prod renvoie du camelCase (`menteeSchool`, `sessionModes`, `reportRate`).
/// L’analytique HQ lit du snake_case. On normalise une fois à la réception.
Map<String, dynamic> _snakeizeMap(Map input) {
  final out = <String, dynamic>{};
  input.forEach((key, value) {
    out[_toSnake('$key')] = _snakeizeValue(value);
  });
  return out;
}

Object? _snakeizeValue(Object? value) {
  if (value is Map) return _snakeizeMap(value);
  if (value is List) return [for (final item in value) _snakeizeValue(item)];
  return value;
}

String _toSnake(String input) {
  if (input.contains('_')) return input;
  return input.replaceAllMapped(
    RegExp('[A-Z]'),
    (match) => '_${match.group(0)!.toLowerCase()}',
  );
}
