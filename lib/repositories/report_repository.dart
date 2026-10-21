import 'dart:typed_data';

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

  /// One of my reports (GET /reports/mine/{id}/)
  Future<ReportModel> getMyReport(String reportId) async {
    try {
      final response = await _apiClient.get(ApiEndpoints.myReport(reportId));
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

      throw const ApiException(message: 'Unexpected reports response format');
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

  /// Upload one optional session photo. Returns the storage key.
  Future<String> uploadSessionProof({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.uploadReportProof,
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            bytes,
            filename: filename,
            contentType: DioMediaType.parse(mimeType),
          ),
        }),
        options: Options(contentType: 'multipart/form-data'),
      );
      final data = response.data as Map<String, dynamic>;
      final key = data['object_key'] as String? ?? data['objectKey'] as String?;
      if (key == null || key.isEmpty) {
        throw const ApiException(message: 'Photo upload failed.');
      }
      return key;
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
    String? sessionType,
    int? durationMinutes,
    double? gpsLat,
    double? gpsLong,
    List<String> proofKeys = const [],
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
      if (sessionType != null && sessionType.isNotEmpty) {
        body['session_type'] = sessionType;
      }
      if (durationMinutes != null) body['duration_minutes'] = durationMinutes;
      if (gpsLat != null) body['gps_lat'] = gpsLat;
      if (gpsLong != null) body['gps_long'] = gpsLong;
      if (proofKeys.isNotEmpty) body['proofs'] = proofKeys;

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
  Future<ReportModel> submitProxyReport({
    required String authorMentorId,
    required DateTime weekStartDate,
    required List<ReportSessionInputModel> sessions,
    String? notes,
    double? gpsLat,
    double? gpsLong,
    List<String> proofKeys = const [],
  }) async {
    try {
      final body = <String, dynamic>{
        'author_mentor_id': authorMentorId,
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
      if (proofKeys.isNotEmpty) body['proofs'] = proofKeys;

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

  /// Flag a mentee manually (POST /reports/risks/).
  Future<RiskFlagModel> flagRisk({
    required String menteeId,
    required String riskType,
    String severity = 'MEDIUM',
    String details = '',
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.createRisk,
        data: {
          'mentee_id': menteeId,
          'risk_type': riskType,
          'severity': severity,
          'details': details.trim(),
        },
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

      final data = response.data;
      if (data is List) {
        final items = data
            .whereType<Map>()
            .map((item) => RiskFlagModel.fromJson(item.cast<String, dynamic>()))
            .toList();
        return PaginatedResult(
          items: items,
          totalCount: items.length,
          hasNextPage: false,
          hasPreviousPage: false,
        );
      }

      return PaginatedResult.fromJson(
        data as Map<String, dynamic>,
        RiskFlagModel.fromJson,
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

  /// Resolve a risk flag (POST /reports/risks/{id}/resolve/)
  /// Requires SECTOR_CHIEF+ role.
  Future<RiskFlagModel> resolveRisk({
    required String riskId,
    required String resolutionNote,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.resolveRisk(riskId),
        data: {'resolution_notes': resolutionNote},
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
