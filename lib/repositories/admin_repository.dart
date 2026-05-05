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
      final params = <String, dynamic>{};
      if (weekStartDate != null) {
        params['week_start_date'] = weekStartDate.toIso8601String();
      }

      final response = await _dio.get(
        '/dashboard/week/',
        queryParameters: params,
      );

      return WeekOverviewModel.fromJson(response.data);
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
        params['certification'] = certificationFilter;
      }
      if (sortBy != null) params['sort_by'] = sortBy;

      final response = await _dio.get(
        '/dashboard/mentors/',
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
      final response = await _dio.get(ApiEndpoints.pendingRisks);
      final list = response.data as List<dynamic>;

      return list.map((entry) {
        final raw = entry as Map<String, dynamic>;

        // Map reporting serializer shape -> admin model shape.
        final mapped = <String, dynamic>{
          'id': raw['id'],
          'type': raw['risk_type'] ?? 'PROBLEM_NOTES',
          'severity': raw['severity'] ?? 'MEDIUM',
          'status': (raw['is_resolved'] as bool? ?? false)
              ? 'RESOLVED'
              : 'PENDING',
          'mentee_id': raw['mentee']?.toString(),
          'mentor_id': null,
          'report_id': raw['report']?.toString(),
          'notes': raw['resolution_notes'] as String?,
          'created_at': raw['created_at'],
          'resolved_at': raw['resolved_at'],
          'resolution': raw['resolution_notes'],
        };

        return RiskFlagModel.fromJson(mapped);
      }).toList();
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
