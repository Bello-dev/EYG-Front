import 'package:dio/dio.dart';

import '../core/models/core_models.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';

/// Core Repository
///
/// Handles health check, version check, and quote of the day.
class CoreRepository {
  CoreRepository({required ApiClient apiClient}) : _apiClient = apiClient;
  final ApiClient _apiClient;

  /// Health check (GET /health/) — public, no auth
  Future<bool> healthCheck() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.health);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Version check (POST /version/check/)
  Future<VersionCheckResult> checkVersion(String currentVersion) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.versionCheck,
        data: {'current_version': currentVersion},
      );
      return VersionCheckResult.fromJson(response.data as Map<String, dynamic>);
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

  /// Quote of the day (GET /quote/today/)
  Future<QuoteModel> getQuoteOfDay() async {
    final payload = await getDailyQuotes();
    return payload.quotes.first;
  }

  Future<DailyQuotesPayload> getDailyQuotes() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.quoteOfDay);
      return DailyQuotesPayload.fromJson(response.data as Map<String, dynamic>);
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
