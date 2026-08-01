import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/shop/model/shop_models.dart';

/// Shop Repository
///
/// Handles wallet, item purchase, and event registration
/// against `/shop/` endpoints.
class ShopRepository {
  ShopRepository({required ApiClient apiClient}) : _apiClient = apiClient;
  final ApiClient _apiClient;

  // ============================================
  // WALLET
  // ============================================

  /// Get my wallet balance (GET /shop/wallet/)
  Future<WalletModel> getWallet() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.wallet);
      return WalletModel.fromJson(response.data as Map<String, dynamic>);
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
  // SHOP ITEMS
  // ============================================

  /// List available shop items (GET /shop/items/)
  Future<List<ShopItemModel>> getShopItems() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.shopItems);

      if (response.data is List) {
        return (response.data as List<dynamic>)
            .map((e) => ShopItemModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('results')) {
        return (data['results'] as List<dynamic>)
            .map((e) => ShopItemModel.fromJson(e as Map<String, dynamic>))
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

  /// Purchase an item (POST /shop/purchase/)
  Future<PurchaseResult> purchaseItem(String itemId) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.purchase,
        data: {'item_id': itemId},
      );
      return PurchaseResult.fromJson(response.data as Map<String, dynamic>);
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
  // EVENTS
  // ============================================

  /// List upcoming events (GET /shop/events/)
  Future<List<EventModel>> getEvents() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.events);

      if (response.data is List) {
        return (response.data as List<dynamic>)
            .map((e) => EventModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('results')) {
        return (data['results'] as List<dynamic>)
            .map((e) => EventModel.fromJson(e as Map<String, dynamic>))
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

  /// Register for an event (POST /shop/events/{id}/register/)
  Future<void> registerForEvent(String eventId) async {
    try {
      await _apiClient.post(ApiEndpoints.registerEvent(eventId));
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

  /// Unregister from an event (DELETE /shop/events/{id}/unregister/)
  Future<void> unregisterFromEvent(String eventId) async {
    try {
      await _apiClient.delete(ApiEndpoints.unregisterEvent(eventId));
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
