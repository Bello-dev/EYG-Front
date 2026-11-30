import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/notifications/providers/notification_provider.dart';
import '../../features/notifications/utils/notification_navigation.dart';
import '../di/service_locator.dart';
import '../firebase/firebase_app_init.dart';
import '../logging/app_logger.dart';
import '../router/app_router.dart';
import 'apns_token_gate.dart';
import 'local_notification_service.dart';
import 'play_in_app_update.dart';
import 'version_check_service.dart';

enum PushAuthCommand { initialize, unregister, suspend }

class PushAuthLifecycle {
  AppAuthState? _previous;

  /// Emits at most one command per auth transition.
  /// Rising-edge to an eligible session is the only initialize signal.
  PushAuthCommand? transition(AppAuthState next) {
    final previous = _previous;
    _previous = next;
    final wasEligible = isPushEligible(previous);
    final isEligible = isPushEligible(next);
    if (isEligible && !wasEligible) {
      return PushAuthCommand.initialize;
    }
    if (next == AppAuthState.banned) {
      return PushAuthCommand.unregister;
    }
    if (wasEligible && next == AppAuthState.unauthenticated) {
      return PushAuthCommand.suspend;
    }
    return null;
  }

  static bool isPushEligible(AppAuthState? state) =>
      state == AppAuthState.authenticated ||
      state == AppAuthState.needsProfileSetup;
}

@visibleForTesting
class PushRegistrationGate {
  static const cooldown = Duration(hours: 6);

  var closed = false;
  String? lastRegisteredToken;
  DateTime? lastRegisteredAt;

  void beginUnregister() {
    closed = true;
  }

  void openSession() {
    closed = false;
  }

  bool shouldSendToBackend(String token, DateTime now, {required bool force}) {
    if (closed) return false;
    if (!force &&
        lastRegisteredToken == token &&
        lastRegisteredAt != null &&
        now.difference(lastRegisteredAt!) < cooldown) {
      return false;
    }
    return true;
  }

  void markRegistered(String token, DateTime now) {
    lastRegisteredToken = token;
    lastRegisteredAt = now;
  }

  void forgetRegistration() {
    lastRegisteredToken = null;
    lastRegisteredAt = null;
  }
}

@visibleForTesting
class PushNavigationBuffer {
  bool _routerReady = false;
  Map<String, dynamic>? _pendingData;

  Map<String, dynamic>? accept(
    Map<String, dynamic> data, {
    required bool authenticated,
  }) {
    final copy = Map<String, dynamic>.from(data);
    if (!authenticated || !_routerReady) {
      _pendingData = copy;
      return null;
    }
    return copy;
  }

  void markRouterReady() {
    _routerReady = true;
  }

  Map<String, dynamic>? takePending({required bool authenticated}) {
    if (!authenticated || !_routerReady || _pendingData == null) return null;
    final data = _pendingData;
    _pendingData = null;
    return data;
  }
}

/// Push Notification Service (FCM)
///
/// Registers the device token with the backend after login, refreshes the
/// in-app unread badge on foreground messages, and routes notification taps
/// to the notification detail screen (with contextual deep links).
class PushNotificationService with WidgetsBindingObserver {
  PushNotificationService(this._ref);

  final Ref _ref;
  bool _initialized = false;
  bool _initializing = false;
  bool _authenticated = false;
  bool _lifecycleRegistered = false;
  bool _initialMessageRead = false;
  String? _currentToken;
  final PushRegistrationGate _gate = PushRegistrationGate();
  final PushNavigationBuffer _navigationBuffer = PushNavigationBuffer();
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  Future<bool> _ensureFirebase() async => initializeFirebaseApp();

  Future<void> initialize({bool newSession = false}) async {
    if (newSession) {
      _gate.openSession();
    }
    if (_gate.closed) return;

    final wasAuthenticated = _authenticated;
    _authenticated = true;
    if (_initialized) {
      if (!wasAuthenticated) {
        await refreshRegistration(force: true);
      }
      _drainPendingOpen();
      return;
    }
    if (_initializing) return;
    _initializing = true;

    try {
      if (_gate.closed) return;
      if (!await _ensureFirebase()) return;
      if (!_lifecycleRegistered) {
        WidgetsBinding.instance.addObserver(this);
        _lifecycleRegistered = true;
      }
      final messaging = FirebaseMessaging.instance;

      await LocalNotificationService.ensureInitialized(
        onTap: _handleLocalNotificationTap,
      );
      _attachMessageListeners(messaging);

      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        AppLogger.i('Push permission denied by user');
        await _deactivateCurrentToken();
        _initialized = true;
        return;
      }

      await _registerToken(force: true);

      if (!_initialMessageRead) {
        _initialMessageRead = true;
        final initialMessage = await messaging.getInitialMessage();
        if (initialMessage != null) {
          unawaited(_openFromRemoteMessage(initialMessage));
        }
      }

      _initialized = true;
      _drainPendingOpen();
      AppLogger.i('Push notifications initialized');
    } catch (e) {
      AppLogger.e('Push notification initialization failed', e);
    } finally {
      _initializing = false;
    }
  }

  void _attachMessageListeners(FirebaseMessaging messaging) {
    _tokenRefreshSub ??= messaging.onTokenRefresh.listen((token) {
      if (_currentToken != token) {
        _gate.forgetRegistration();
      }
      _currentToken = token;
      if (_authenticated && !_gate.closed) {
        unawaited(_registerTokenWithRetry(token));
      }
    });

    _foregroundSub ??= FirebaseMessaging.onMessage.listen((message) {
      AppLogger.d('Push received (foreground): ${message.messageId}');
      unawaited(LocalNotificationService.showForegroundMessage(message));
      if (isAppUpdatePush(message.data)) {
        unawaited(_startAppUpdateFromPush());
      }
      if (_authenticated) {
        final notifier = _ref.read(notificationProvider.notifier);
        unawaited(notifier.loadNotifications(silent: true));
        unawaited(notifier.loadUnreadCount());
      }
    });

    _openedAppSub ??= FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => unawaited(_openFromRemoteMessage(message)),
    );
  }

  /// Re-registers the current token after an offline period or app resume.
  /// FCM tokens can remain valid while the backend registration expires or is
  /// lost, so initialization must not be the only registration attempt.
  Future<void> refreshRegistration({bool force = false}) async {
    if (_gate.closed || !_authenticated || !await _ensureFirebase()) return;
    try {
      final settings = await FirebaseMessaging.instance
          .getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        AppLogger.i(
          'Push permission is denied; enable notifications in system settings',
        );
        await _deactivateCurrentToken();
        return;
      }
      await _registerToken(force: force);
    } catch (e) {
      AppLogger.e('FCM registration refresh failed', e);
    }
  }

  Future<void> _registerToken({bool force = false}) async {
    if (_gate.closed || !_authenticated) return;
    try {
      final token = await _readFirebaseToken();
      if (token == null || token.isEmpty) {
        AppLogger.i('FCM did not provide a device token yet');
        return;
      }
      _currentToken = token;
      if (!_gate.shouldSendToBackend(token, DateTime.now(), force: force)) {
        return;
      }
      await _registerTokenWithRetry(token);
    } catch (e) {
      AppLogger.e('FCM token registration failed', e);
    }
  }

  Future<void> _registerTokenWithRetry(String token) async {
    for (var attempt = 1; attempt <= 4; attempt++) {
      if (_gate.closed || !_authenticated || _currentToken != token) return;
      if (await _sendTokenToBackend(token)) return;
      if (attempt < 4) {
        await Future<void>.delayed(Duration(seconds: attempt * 2));
      }
    }
    AppLogger.e('FCM token registration exhausted its retries');
  }

  Future<bool> _sendTokenToBackend(String token) async {
    if (_gate.closed || !_authenticated) return false;
    try {
      final repo = _ref.read(notificationRepositoryProvider);
      final platform = kIsWeb
          ? 'WEB'
          : defaultTargetPlatform == TargetPlatform.iOS
          ? 'IOS'
          : 'ANDROID';
      await repo.registerDevice(
        token: token,
        platform: platform,
        pushProtocolVersion: 2,
      );
      _gate.markRegistered(token, DateTime.now());
      AppLogger.d('Device token registered with backend');
      return true;
    } catch (e) {
      AppLogger.e('Device token backend registration failed', e);
      return false;
    }
  }

  Future<void> _deactivateCurrentToken() async {
    try {
      final token = _currentToken ?? await _readFirebaseToken();
      if (token == null || token.isEmpty) return;
      final accessToken = await _ref
          .read(storageServiceProvider)
          .getAccessToken();
      await _ref
          .read(notificationRepositoryProvider)
          .unregisterDevice(token: token, accessToken: accessToken);
      if (_currentToken == token) {
        _currentToken = null;
      }
      AppLogger.i('Disabled backend push registration for denied permission');
    } catch (e) {
      AppLogger.e('Failed to disable denied push registration', e);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_gate.closed || !_authenticated) return;
    if (_initialized) {
      unawaited(refreshRegistration());
    } else {
      unawaited(initialize());
    }
  }

  void _handleLocalNotificationTap(String? payload) {
    if (payload == null || payload.isEmpty) {
      unawaited(_openFromPushData(const <String, dynamic>{}));
      return;
    }
    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      unawaited(_openFromPushData(data));
    } catch (e) {
      AppLogger.e('Failed to parse local notification payload', e);
      unawaited(_openFromPushData(const <String, dynamic>{}));
    }
  }

  Future<void> _openFromRemoteMessage(RemoteMessage message) async {
    await _openFromPushData(message.data);
  }

  Future<void> _startAppUpdateFromPush() async {
    final started = await PlayInAppUpdate.promptIfAvailable();
    if (!started) {
      await VersionCheckService.checkForUpdates(force: true);
    }
  }

  Future<void> _openFromPushData(Map<String, dynamic> data) async {
    if (isAppUpdatePush(data)) {
      await _startAppUpdateFromPush();
      return;
    }
    final navigationData = _navigationBuffer.accept(
      data,
      authenticated: _authenticated,
    );
    if (navigationData == null) {
      AppLogger.d('Push navigation deferred until app is ready');
      return;
    }
    final learningRoute = NotificationNavigation.courseReminderPushRoute(
      navigationData,
    );
    if (learningRoute != null) {
      unawaited(_ref.read(routerProvider).push(learningRoute));
      return;
    }
    try {
      final notifier = _ref.read(notificationProvider.notifier);
      final match = await notifier.resolveFromPushData(navigationData);
      final router = _ref.read(routerProvider);

      if (match != null) {
        unawaited(router.push(RoutePaths.notificationDetailPath(match.id)));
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

  /// Called after MaterialApp.router has completed its first frame.
  void markRouterReady() {
    _navigationBuffer.markRouterReady();
    _drainPendingOpen();
  }

  void _drainPendingOpen() {
    final data = _navigationBuffer.takePending(authenticated: _authenticated);
    if (data == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_authenticated) {
        _navigationBuffer.accept(data, authenticated: false);
        return;
      }
      unawaited(_openFromPushData(data));
    });
  }

  /// Pause authenticated operations after an automatic session expiration.
  /// The FCM token remains associated server-side for return reminders.
  void suspendForExpiredSession() {
    _authenticated = false;
    if (_initialized || _currentToken != null) {
      AppLogger.i('Push registration retained after session expiration');
    }
  }

  Future<void> unregister() async {
    // Close the gate before any await so a rebuild cannot re-register.
    _gate.beginUnregister();
    _authenticated = false;

    // Snapshot the JWT before logout clears storage. The unregister API
    // requires IsAuthenticated; a header captured here still works if
    // tokens are wiped concurrently.
    final accessToken = await _ref
        .read(storageServiceProvider)
        .getAccessToken();

    final token =
        _currentToken ??
        (await _ensureFirebase() ? await _readFirebaseToken() : null);

    if (token != null && token.isNotEmpty) {
      try {
        await _ref
            .read(notificationRepositoryProvider)
            .unregisterDevice(token: token, accessToken: accessToken);
      } catch (e) {
        AppLogger.e('Backend device token unregistration failed', e);
      }
    }

    _initialized = false;
    await _tokenRefreshSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedAppSub?.cancel();
    _tokenRefreshSub = null;
    _foregroundSub = null;
    _openedAppSub = null;

    _currentToken = null;
    _gate.forgetRegistration();
    if (token != null) {
      try {
        await FirebaseMessaging.instance.deleteToken();
      } catch (e) {
        AppLogger.e('FCM device token deletion failed', e);
      }
    }
    AppLogger.i('Device token cleanup completed');
  }

  Future<String?> _readFirebaseToken() async {
    try {
      final messaging = FirebaseMessaging.instance;
      if (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        if (!await waitForApnsToken(readToken: messaging.getAPNSToken)) {
          AppLogger.d('APNs token pending; FCM will retry on refresh/resume');
          return null;
        }
      }
      return await messaging.getToken();
    } catch (error) {
      AppLogger.w('Device push token unavailable', error);
      return null;
    }
  }

  void dispose() {
    if (_lifecycleRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _lifecycleRegistered = false;
    }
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
