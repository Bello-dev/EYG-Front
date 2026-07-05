import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/notifications/providers/notification_provider.dart';
import '../di/service_locator.dart';
import '../firebase/firebase_app_init.dart';
import '../logging/app_logger.dart';
import '../router/app_router.dart';
import 'local_notification_service.dart';

/// Push Notification Service (FCM)
///
/// Registers the device token with the backend after login, refreshes the
/// in-app unread badge on foreground messages, and routes notification taps
/// to the notification detail screen (with contextual deep links).
class PushNotificationService {
  PushNotificationService(this._ref);

  final Ref _ref;
  bool _initialized = false;
  String? _currentToken;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  Future<bool> _ensureFirebase() async {
    return initializeFirebaseApp();
  }

  Future<void> initialize() async {
    if (_initialized) return;
    if (!await _ensureFirebase()) return;

    try {
      final messaging = FirebaseMessaging.instance;

      await LocalNotificationService.ensureInitialized(
        onTap: _handleLocalNotificationTap,
      );

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        AppLogger.i('Push permission denied by user');
        return;
      }

      await _registerToken();

      _tokenRefreshSub = messaging.onTokenRefresh.listen((token) {
        _currentToken = token;
        unawaited(_sendTokenToBackend(token));
      });

      _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
        AppLogger.d('Push received (foreground): ${message.messageId}');
        unawaited(LocalNotificationService.showForegroundMessage(message));
        unawaited(
          _ref.read(notificationProvider.notifier).loadUnreadCount(),
        );
      });

      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => unawaited(_openFromRemoteMessage(message)),
      );

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        unawaited(_openFromRemoteMessage(initialMessage));
      }

      _initialized = true;
      AppLogger.i('Push notifications initialized');
    } catch (e) {
      AppLogger.e('Push notification initialization failed', e);
    }
  }

  Future<void> _registerToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      _currentToken = token;
      await _sendTokenToBackend(token);
    } catch (e) {
      AppLogger.e('FCM token registration failed', e);
    }
  }

  Future<void> _sendTokenToBackend(String token) async {
    try {
      final repo = _ref.read(notificationRepositoryProvider);
      final platform = kIsWeb
          ? 'WEB'
          : defaultTargetPlatform == TargetPlatform.iOS
          ? 'IOS'
          : 'ANDROID';
      await repo.registerDevice(token: token, platform: platform);
      AppLogger.d('Device token registered with backend');
    } catch (e) {
      AppLogger.e('Device token backend registration failed', e);
    }
  }

  void _handleLocalNotificationTap(String? payload) {
    if (payload == null || payload.isEmpty) {
      _openNotificationsList();
      return;
    }
    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      unawaited(_openFromPushData(data));
    } catch (e) {
      AppLogger.e('Failed to parse local notification payload', e);
      _openNotificationsList();
    }
  }

  Future<void> _openFromRemoteMessage(RemoteMessage message) async {
    await _openFromPushData(message.data);
  }

  Future<void> _openFromPushData(Map<String, dynamic> data) async {
    try {
      final notifier = _ref.read(notificationProvider.notifier);
      final match = await notifier.resolveFromPushData(data);
      final router = _ref.read(routerProvider);

      if (match != null) {
        router.push(RoutePaths.notificationDetailPath(match.id));
        return;
      }

      _openNotificationsList();
    } catch (e) {
      AppLogger.e('Failed to open notification from push tap', e);
      _openNotificationsList();
    }
  }

  void _openNotificationsList() {
    try {
      _ref.read(routerProvider).push(RoutePaths.notifications);
    } catch (e) {
      AppLogger.e('Failed to open notifications list from push tap', e);
    }
  }

  Future<void> unregister() async {
    final token = _currentToken;
    _initialized = false;
    await _tokenRefreshSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedAppSub?.cancel();
    _tokenRefreshSub = null;
    _foregroundSub = null;
    _openedAppSub = null;

    if (token == null) return;
    _currentToken = null;
    try {
      await _ref
          .read(notificationRepositoryProvider)
          .unregisterDevice(token: token);
      await FirebaseMessaging.instance.deleteToken();
      AppLogger.i('Device token unregistered');
    } catch (e) {
      AppLogger.e('Device token unregistration failed', e);
    }
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
    _foregroundSub?.cancel();
    _openedAppSub?.cancel();
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>((
  ref,
) {
  final service = PushNotificationService(ref);
  ref.onDispose(service.dispose);
  return service;
});
