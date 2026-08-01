import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';
import '../model/shop_models.dart';

/// Shop state
class ShopState {
  const ShopState({
    this.isLoading = false,
    this.errorMessage,
    this.wallet,
    this.items = const [],
    this.events = const [],
    this.successMessage,
  });
  final bool isLoading;
  final String? errorMessage;
  final WalletModel? wallet;
  final List<ShopItemModel> items;
  final List<EventModel> events;
  final String? successMessage;

  ShopState copyWith({
    bool? isLoading,
    String? errorMessage,
    WalletModel? wallet,
    List<ShopItemModel>? items,
    List<EventModel>? events,
    String? successMessage,
  }) => ShopState(
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,
    wallet: wallet ?? this.wallet,
    items: items ?? this.items,
    events: events ?? this.events,
    successMessage: successMessage,
  );
}

/// Shop Notifier
class ShopNotifier extends StateNotifier<ShopState> {
  ShopNotifier(this._ref) : super(const ShopState());
  final Ref _ref;

  /// Load wallet balance
  Future<void> loadWallet() async {
    try {
      final repo = _ref.read(shopRepositoryProvider);
      final wallet = await repo.getWallet();
      state = state.copyWith(wallet: wallet);
    } on DioException catch (e) {
      AppLogger.e('Failed to load wallet', e);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load wallet', e);
    } catch (e) {
      AppLogger.e('Failed to load wallet', e);
    }
  }

  /// Load shop items
  Future<void> loadItems() async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(shopRepositoryProvider);
      final items = await repo.getShopItems();
      state = state.copyWith(items: items, isLoading: false);
    } on DioException catch (e) {
      final apiError = e.error;
      final msg = apiError is ApiException
          ? apiError.message
          : (e.message ?? tr('shop.network_error'));
      AppLogger.e('Failed to load shop items', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load shop items', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
    } catch (e) {
      AppLogger.e('Failed to load shop items', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
    }
  }

  /// Purchase an item
  Future<bool> purchaseItem(String itemId) async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(shopRepositoryProvider);
      final result = await repo.purchaseItem(itemId);

      if (result.success) {
        await loadWallet(); // refresh balance
        state = state.copyWith(
          isLoading: false,
          successMessage: result.message ?? tr('shop.purchase_success'),
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: result.message ?? tr('shop.purchase_failed'),
        );
        return false;
      }
    } on DioException catch (e) {
      final apiError = e.error;
      final msg = apiError is ApiException
          ? apiError.message
          : (e.message ?? tr('shop.network_error'));
      AppLogger.e('Failed to purchase item', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
      return false;
    } on ApiException catch (e) {
      AppLogger.e('Failed to purchase item', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
      return false;
    } catch (e) {
      AppLogger.e('Failed to purchase item', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
      return false;
    }
  }

  /// Load events
  Future<void> loadEvents() async {
    try {
      final repo = _ref.read(shopRepositoryProvider);
      final events = await repo.getEvents();
      state = state.copyWith(events: events);
    } on DioException catch (e) {
      AppLogger.e('Failed to load events', e);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load events', e);
    } catch (e) {
      AppLogger.e('Failed to load events', e);
    }
  }

  /// Register for an event
  Future<bool> registerForEvent(String eventId) async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(shopRepositoryProvider);
      await repo.registerForEvent(eventId);
      await loadEvents(); // refresh
      state = state.copyWith(isLoading: false);
      return true;
    } on DioException catch (e) {
      final apiError = e.error;
      final msg = apiError is ApiException
          ? apiError.message
          : (e.message ?? tr('shop.network_error'));
      AppLogger.e('Failed to register for event', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
      return false;
    } on ApiException catch (e) {
      AppLogger.e('Failed to register for event', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
      return false;
    } catch (e) {
      AppLogger.e('Failed to register for event', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
      return false;
    }
  }

  /// Unregister from an event
  Future<bool> unregisterFromEvent(String eventId) async {
    state = state.copyWith(isLoading: true);

    try {
      final repo = _ref.read(shopRepositoryProvider);
      await repo.unregisterFromEvent(eventId);
      await loadEvents();
      state = state.copyWith(isLoading: false);
      return true;
    } on DioException catch (e) {
      final apiError = e.error;
      final msg = apiError is ApiException
          ? apiError.message
          : (e.message ?? tr('shop.network_error'));
      AppLogger.e('Failed to unregister from event', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
      return false;
    } on ApiException catch (e) {
      AppLogger.e('Failed to unregister from event', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
      return false;
    } catch (e) {
      AppLogger.e('Failed to unregister from event', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
      return false;
    }
  }

  void clearMessages() {
    state = ShopState(
      wallet: state.wallet,
      items: state.items,
      events: state.events,
    );
  }
}

/// Shop provider
final shopProvider = StateNotifierProvider<ShopNotifier, ShopState>(
  ShopNotifier.new,
);
