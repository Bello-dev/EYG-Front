import 'package:dio/dio.dart';

import '../core/models/paginated_result.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/reporting/model/report_model.dart';

/// Report Repository
///
/// Handles weekly report + risk flag endpoints against `/reports/`.
class ReportRepository {
  ReportRepository({required ApiClient apiClient}) : _apiClient = apiClient;
  final ApiClient _apiClient;

  // ============================================
  // MY REPORTS
  // ============================================

  /// List my reports (GET /reports/mine/)
  Future<PaginatedResult<ReportModel>> getMyReports({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.myReports,
        queryParameters: {'page': page, 'page_size': pageSize},
      );

      final data = response.data;
      if (data is List) {
        final items = data
            .whereType<Map>()
            .map((item) => ReportModel.fromJson(item.cast<String, dynamic>()))
            .toList();
        return PaginatedResult(
          items: items,
          totalCount: items.length,
          hasNextPage: false,
          hasPreviousPage: false,
        );
      }

      if (data is Map<String, dynamic>) {
        if (data['results'] is List) {
          return PaginatedResult.fromJson(data, ReportModel.fromJson);
        }

        final singleItem = ReportModel.fromJson(data);
        return PaginatedResult(
          items: [singleItem],
          totalCount: 1,
          hasNextPage: false,
          hasPreviousPage: false,
        );
      }

      throw ApiException(message: 'Unexpected reports response format');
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

  /// Submit weekly report (POST /reports/submit/)
  Future<ReportModel> submitReport({
    required int sessionsCount,
    String? summary,
    String? challenges,
    String? highlights,
  }) async {
    try {
      final body = <String, dynamic>{'sessions_count': sessionsCount};
      if (summary != null) body['summary'] = summary;
      if (challenges != null) body['challenges'] = challenges;
      if (highlights != null) body['highlights'] = highlights;

      final response = await _apiClient.post(
        ApiEndpoints.submitReport,
        data: body,
      );

      return ReportModel.fromJson(response.data as Map<String, dynamic>);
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

  /// Submit a backend-ready mentoring session report.
  Future<ReportModel> submitSessionReport({
    required DateTime weekStartDate,
    required List<ReportSessionInputModel> sessions,
    String? notes,
    double? gpsLat,
    double? gpsLong,
  }) async {
    try {
      final body = <String, dynamic>{
        'week_start_date': DateTime(
          weekStartDate.year,
          weekStartDate.month,
          weekStartDate.day,
        ).toIso8601String().split('T').first,
        'sessions': sessions.map((session) => session.toJson()).toList(),
      };

      if (notes != null && notes.trim().isNotEmpty) {
        body['notes'] = notes.trim();
      }
      if (gpsLat != null) body['gps_lat'] = gpsLat;
      if (gpsLong != null) body['gps_long'] = gpsLong;

      final response = await _apiClient.post(
        ApiEndpoints.submitReport,
        data: body,
      );

      return ReportModel.fromJson(response.data as Map<String, dynamic>);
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

  /// Submit proxy report on behalf of another mentor (POST /reports/submit-proxy/)
  /// Requires SECTOR_CHIEF+ role.
  Future<ReportModel> submitProxyReport({
    required String mentorId,
    required int sessionsCount,
    String? summary,
    String? challenges,
    String? highlights,
  }) async {
    try {
      final body = <String, dynamic>{
        'mentor': mentorId,
        'sessions_count': sessionsCount,
      };
      if (summary != null) body['summary'] = summary;
      if (challenges != null) body['challenges'] = challenges;
      if (highlights != null) body['highlights'] = highlights;

      final response = await _apiClient.post(
        ApiEndpoints.submitProxyReport,
        data: body,
      );

      return ReportModel.fromJson(response.data as Map<String, dynamic>);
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
  // RISK FLAGS
  // ============================================

  /// List pending risk flags (GET /reports/risks/pending/)
  /// Requires SECTOR_CHIEF+ role.
  Future<PaginatedResult<RiskFlagModel>> getPendingRisks({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.pendingRisks,
        queryParameters: {'page': page, 'page_size': pageSize},
      );

      final data = response.data as Map<String, dynamic>;
      return PaginatedResult.fromJson(data, RiskFlagModel.fromJson);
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

  /// Resolve a risk flag (POST /reports/risks/{id}/resolve/)
  /// Requires SECTOR_CHIEF+ role.
  Future<RiskFlagModel> resolveRisk({
    required String riskId,
    required String resolutionNote,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.resolveRisk(riskId),
        data: {'resolution_note': resolutionNote},
      );

      return RiskFlagModel.fromJson(response.data as Map<String, dynamic>);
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
