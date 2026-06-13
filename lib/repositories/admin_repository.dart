/// Repository for admin dashboard API calls
library;

import 'package:dio/dio.dart';

import '../core/network/api_endpoints.dart';
import '../features/admin/model/admin_models.dart';

class AdminRepository {
  AdminRepository(this._dio);
  final Dio _dio;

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
