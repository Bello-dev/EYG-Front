/// Repository for admin dashboard API calls

import 'package:dio/dio.dart';

import '../core/network/api_endpoints.dart';
import '../features/admin/model/admin_models.dart';

class AdminRepository {
  final Dio _dio;

  AdminRepository(this._dio);

  /// Get week overview statistics
  Future<WeekOverviewModel> getWeekOverview({DateTime? weekStartDate}) async {
    try {
      final response = await _dio.get(ApiEndpoints.dashboardStats);
      final data = response.data as Map<String, dynamic>;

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
      final processingReports =
          (totalReports - approvedReports - flaggedReports).clamp(
            0,
            totalReports,
          );

      return WeekOverviewModel.fromJson({
        'week_start_date': weekStart.toIso8601String(),
        'week_end': weekEnd.toIso8601String(),
        'reports': {
          'total': totalReports,
          'approved': approvedReports,
          'flagged': flaggedReports,
          'processing': processingReports,
        },
        // Session analytics endpoint is not available yet on backend dashboard API.
        'sessions': {
          'total': 0,
          'present': 0,
          'absent': 0,
          'excused': 0,
          'total_time_minutes': 0,
        },
        'risks': {
          'total': (data['pending_risks'] as int?) ?? 0,
          'pending': (data['pending_risks'] as int?) ?? 0,
          'resolved': 0,
          'by_type': <String, int>{},
          'by_severity': <String, int>{},
        },
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Get list of all mentors with stats
  Future<List<MentorStatsModel>> getMentorsStats({
    String? searchQuery,
    String? certificationFilter,
    String? sortBy,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (searchQuery != null) params['search'] = searchQuery;
      if (certificationFilter != null) {
        params['certified'] = certificationFilter;
      }
      if (sortBy != null) params['sort_by'] = sortBy;

      final response = await _dio.get(
        ApiEndpoints.dashboardMentors,
        queryParameters: params,
      );

      final list = response.data as List<dynamic>;
      return list.map((m) => MentorStatsModel.fromJson(m)).toList();
    } catch (e) {
      rethrow;
    }
  }

  /// Get individual mentor stats
  Future<MentorStatsModel> getMentorDetail(String mentorId) async {
    try {
      final response = await _dio.get('/dashboard/mentors/$mentorId/stats/');
      return MentorStatsModel.fromJson(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        final response = await _dio.get(ApiEndpoints.dashboardMentors);
        final list = response.data as List<dynamic>;
        final match = list.cast<Map<String, dynamic>?>().firstWhere(
          (entry) =>
              entry != null &&
              (entry['id']?.toString() == mentorId ||
                  entry['mentor_id']?.toString() == mentorId),
          orElse: () => null,
        );
        if (match != null) return MentorStatsModel.fromJson(match);
      }
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  /// Get deduplicated mentees with stats
  Future<List<MenteeStatsModel>> getMenteesStats({
    String? schoolStatusFilter,
    String? riskFilter,
    String? sortBy,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (schoolStatusFilter != null) {
        params['school_status'] = schoolStatusFilter;
      }
      if (riskFilter != null) params['risk_status'] = riskFilter;
      if (sortBy != null) params['sort_by'] = sortBy;

      final response = await _dio.get(
        '/dashboard/mentees/',
        queryParameters: params,
      );

      final list = response.data as List<dynamic>;
      return list.map((m) => MenteeStatsModel.fromJson(m)).toList();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return [];
      }
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  /// Get pending risk flags
  Future<List<RiskFlagModel>> getRiskFlags({
    String? typeFilter,
    String? severityFilter,
    String? statusFilter,
  }) async {
    try {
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
    } catch (e) {
      rethrow;
    }
  }

  /// Get performance trends (28 days by default)
  Future<PerformanceTrendModel> getPerformanceTrends({int days = 28}) async {
    try {
      final params = {'days': days};

      final response = await _dio.get(
        '/dashboard/trends/',
        queryParameters: params,
      );

      return PerformanceTrendModel.fromJson(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return PerformanceTrendModel(
          reportsTrend: const [],
          sessionsTrend: const [],
          menteesTrend: const [],
          risksTrend: const [],
        );
      }
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  /// Get session analytics
  Future<SessionAnalyticsModel> getSessionAnalytics({
    String? mentorId,
    int? weeks,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (mentorId != null) params['mentor_id'] = mentorId;
      if (weeks != null) params['weeks'] = weeks;

      final response = await _dio.get(
        '/dashboard/sessions/',
        queryParameters: params,
      );

      return SessionAnalyticsModel.fromJson(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return SessionAnalyticsModel(
          totalSessions: 0,
          byWeek: const [],
          byMentor: const [],
          byLocation: const [],
          byType: SessionTypeBreakdownModel(inPerson: 0, remote: 0),
          attendanceRate: 0,
        );
      }
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  /// Resolve a risk flag
  Future<void> resolveRisk(
    String riskId, {
    required String status,
    String? notes,
  }) async {
    try {
      await _dio.post(
        ApiEndpoints.resolveRisk(riskId),
        data: {'resolution_notes': notes ?? 'Marked as $status'},
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Mark risk as "Needs follow-up"
  Future<void> markRiskNeedsFollowUp(String riskId) async {
    return resolveRisk(
      riskId,
      status: 'FLAGGED',
      notes: 'Marked for follow-up',
    );
  }

  /// Mark risk as "Intervention started"
  Future<void> markRiskInterventionStarted(String riskId) async {
    return resolveRisk(
      riskId,
      status: 'FLAGGED',
      notes: 'Intervention started',
    );
  }

  /// Mark risk as resolved
  Future<void> markRiskResolved(String riskId, {String? notes}) async {
    return resolveRisk(riskId, status: 'RESOLVED', notes: notes);
  }
}
