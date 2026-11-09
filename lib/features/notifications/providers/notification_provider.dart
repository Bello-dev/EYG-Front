import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_exceptions.dart';
import '../model/notification_model.dart';

/// Notification state
class NotificationState {
  const NotificationState({
    this.isLoading = false,
    this.errorMessage,
    this.notifications = const [],
    this.unreadCount = 0,
    this.hasNextPage = false,
  });
  final bool isLoading;
  final String? errorMessage;
  final List<NotificationModel> notifications;
  final int unreadCount;
  final bool hasNextPage;

  NotificationState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<NotificationModel>? notifications,
    int? unreadCount,
    bool? hasNextPage,
  }) => NotificationState(
    isLoading: isLoading ?? this.isLoading,
    errorMessage: errorMessage,
    notifications: notifications ?? this.notifications,
    unreadCount: unreadCount ?? this.unreadCount,
    hasNextPage: hasNextPage ?? this.hasNextPage,
  );
}

/// Notification Notifier
class NotificationNotifier extends StateNotifier<NotificationState> {
  NotificationNotifier(this._ref) : super(const NotificationState());
  final Ref _ref;
  String _category = 'all';
  int _page = 1;
  int _generation = 0;

  Future<void> clearAll() async {
    await _ref.read(notificationRepositoryProvider).clearAll();
    _generation++;
    _page = 1;
    state = const NotificationState();
  }

  Future<void> loadMore() async {
    if (state.isLoading || !state.hasNextPage) return;
    final generation = _generation;
    state = state.copyWith(isLoading: true);
    try {
      final result = await _ref
          .read(notificationRepositoryProvider)
          .getNotifications(page: _page + 1, category: _category);
      if (!mounted || generation != _generation) return;
      _page++;
      final byId = {for (final item in state.notifications) item.id: item};
      for (final item in result.items) {
        if (item.backendType != 'COURSE_REMINDER') byId[item.id] = item;
      }
      state = state.copyWith(
        notifications: byId.values.toList(),
        hasNextPage: result.hasNextPage,
        isLoading: false,
      );
    } catch (_) {
      if (mounted && generation == _generation) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: tr('common.network_error'),
        );
      }
    }
  }

  /// Load notifications. A silent refresh keeps the current list on screen.
  Future<void> loadNotifications({
    bool silent = false,
    String? category,
  }) async {
    if (category != null && category != _category) {
      state = state.copyWith(notifications: [], hasNextPage: false);
    }
    if (category != null) _category = category;
    final generation = ++_generation;
    if (!silent) {
      state = state.copyWith(isLoading: true);
    }

    try {
      final repo = _ref.read(notificationRepositoryProvider);
      final result = await repo.getNotifications(category: _category);
      if (!mounted || generation != _generation) return;
      _page = 1;
      state = state.copyWith(
        notifications: result.items
            .where((item) => item.backendType != 'COURSE_REMINDER')
            .toList(),
        isLoading: false,
        hasNextPage: result.hasNextPage,
      );
    } on DioException catch (e) {
      if (!mounted || generation != _generation) return;
      final apiError = e.error;
      final msg = apiError is ApiException
          ? apiError.message
          : (e.message ?? tr('common.network_error'));
      AppLogger.e('Failed to load notifications', e);
      state = state.copyWith(errorMessage: msg, isLoading: false);
    } on ApiException catch (e) {
      if (!mounted || generation != _generation) return;
      AppLogger.e('Failed to load notifications', e);
      state = state.copyWith(errorMessage: e.message, isLoading: false);
    } catch (e) {
      if (!mounted || generation != _generation) return;
      AppLogger.e('Failed to load notifications', e);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
    }
  }

  /// Load unread count
  Future<void> loadUnreadCount() async {
    final generation = _generation;
    try {
      final repo = _ref.read(notificationRepositoryProvider);
      final count = await repo.getUnreadCount();
      if (!mounted || generation != _generation) return;
      state = state.copyWith(unreadCount: count);
    } on DioException catch (e) {
      AppLogger.e('Failed to load unread count', e);
    } on ApiException catch (e) {
      AppLogger.e('Failed to load unread count', e);
    } catch (e) {
      AppLogger.e('Failed to load unread count', e);
    }
  }

  /// Mark a single notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      final repo = _ref.read(notificationRepositoryProvider);
      await repo.markAsRead(notificationId);

      final updated = state.notifications.map((n) {
        if (n.id == notificationId) {
          return n.copyWith(isRead: true);
        }
        return n;
      }).toList();

      state = state.copyWith(
        notifications: updated,
        unreadCount: (state.unreadCount - 1).clamp(0, 999),
      );
    } on DioException catch (e) {
      AppLogger.e('Failed to mark notification as read', e);
    } on ApiException catch (e) {
      AppLogger.e('Failed to mark notification as read', e);
    } catch (e) {
      AppLogger.e('Failed to mark notification as read', e);
    }
  }

  NotificationModel? findById(String id) {
    for (final n in state.notifications) {
      if (n.id == id) return n;
    }
    return null;
  }

  /// Resolve a notification from FCM data after refreshing the list if needed.
  Future<NotificationModel?> resolveFromPushData(
    Map<String, dynamic> data,
  ) async {
    final notificationId = (data['notification_id'] ?? data['notificationId'])
        ?.toString();
    if (notificationId != null) {
      final match = findById(notificationId);
      if (match != null) return match;
    }

    await loadNotifications();

    if (notificationId != null) {
      final match = findById(notificationId);
      if (match != null) return match;
    }

    final type = data['type']?.toString().toUpperCase();
    final referenceId = (data['reference_id'] ?? data['referenceId'])
        ?.toString();
    if (type == null && referenceId == null) return null;

    for (final n in state.notifications) {
      final typeMatches = type == null || n.backendType.toUpperCase() == type;
      final refMatches = referenceId == null || n.referenceId == referenceId;
      if (typeMatches && refMatches) return n;
    }
    return null;
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    try {
      final repo = _ref.read(notificationRepositoryProvider);
      await repo.markAllAsRead();

      final updated = state.notifications
          .map((n) => n.copyWith(isRead: true))
          .toList();

      state = state.copyWith(notifications: updated, unreadCount: 0);
    } on DioException catch (e) {
      AppLogger.e('Failed to mark all as read', e);
    } on ApiException catch (e) {
      AppLogger.e('Failed to mark all as read', e);
    } catch (e) {
      AppLogger.e('Failed to mark all as read', e);
    }
  }
}

/// Notification provider
final notificationProvider =
    StateNotifierProvider<NotificationNotifier, NotificationState>(
      NotificationNotifier.new,
    );
