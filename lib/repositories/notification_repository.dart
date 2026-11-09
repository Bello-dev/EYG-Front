import 'package:dio/dio.dart';

import '../core/models/paginated_result.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/notifications/model/notification_model.dart';

/// Notification Repository
///
/// Handles notification endpoints against `/notifications/`.
class NotificationRepository {
  NotificationRepository({required ApiClient apiClient})
    : _apiClient = apiClient;
  final ApiClient _apiClient;

  Future<void> clearAll() async {
    await _apiClient.post('${ApiEndpoints.notifications}clear-all/');
  }

  /// List my notifications (GET /notifications/)
  Future<PaginatedResult<NotificationModel>> getNotifications({
    int page = 1,
    int pageSize = 20,
    String category = 'all',
  }) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.notifications,
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          'category': category,
        },
      );

      final data = response.data;
      if (data is List<dynamic>) {
        final items = data
            .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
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
        NotificationModel.fromJson,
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

  /// Get unread notification count (GET /notifications/unread-count/)
  Future<int> getUnreadCount() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.unreadCount);
      final data = response.data;

      if (data is Map<String, dynamic>) {
        return data['count'] as int? ??
            data['unreadCount'] as int? ??
            data['unread_count'] as int? ??
            0;
      }
      if (data is int) return data;
      return 0;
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

  /// Mark a notification as read (POST /notifications/{id}/read/)
  Future<void> markAsRead(String notificationId) async {
    try {
      await _apiClient.post(ApiEndpoints.markNotificationRead(notificationId));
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

  /// Mark all notifications as read (POST /notifications/read-all/)
  Future<void> markAllAsRead() async {
    try {
      await _apiClient.post(ApiEndpoints.markAllRead);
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

  /// Register an FCM device token (POST /notifications/devices/register/)
  Future<void> registerDevice({
    required String token,
    String platform = 'ANDROID',
    required int pushProtocolVersion,
  }) async {
    try {
      await _apiClient.post(
        ApiEndpoints.registerDevice,
        data: {
          'token': token,
          'platform': platform,
          'push_protocol_version': pushProtocolVersion,
        },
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

  /// Unregister an FCM device token (POST /notifications/devices/unregister/)
  ///
  /// [accessToken] is sent as Bearer when provided so logout can unregister
  /// even if storage is cleared concurrently with this request.
  Future<void> unregisterDevice({
    required String token,
    String? accessToken,
  }) async {
    try {
      await _apiClient.post(
        ApiEndpoints.unregisterDevice,
        data: {'token': token},
        options: accessToken != null && accessToken.isNotEmpty
            ? Options(headers: {'Authorization': 'Bearer $accessToken'})
            : null,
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
}
