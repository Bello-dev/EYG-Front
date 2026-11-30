import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../logging/app_logger.dart';

/// Android notification channel used by FCM and local foreground alerts.
const String kOmunduNotificationChannelId = 'omundu_alerts';
const String kOmunduNotificationChannelName = 'Omundu';

final FlutterLocalNotificationsPlugin omunduLocalNotifications =
    FlutterLocalNotificationsPlugin();

typedef LocalNotificationTapHandler = void Function(String? payload);

@immutable
class LocalPushContent {
  const LocalPushContent({
    required this.systemId,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int systemId;
  final String title;
  final String body;
  final String? payload;
}

/// FNV-1a gives every persisted notification UUID a deterministic Android ID.
@visibleForTesting
int stableLocalNotificationId(String source) {
  var hash = 0x811c9dc5;
  for (final unit in source.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  final result = hash & 0x7fffffff;
  return result == 0 ? 1 : result;
}

@visibleForTesting
LocalPushContent? localPushContentFromMessage(RemoteMessage message) {
  final title =
      message.notification?.title ?? message.data['title']?.toString() ?? '';
  final body =
      message.notification?.body ?? message.data['body']?.toString() ?? '';
  if (title.trim().isEmpty && body.trim().isEmpty) return null;

  final sourceId =
      message.data['notification_id']?.toString() ??
      message.messageId ??
      '${message.sentTime?.millisecondsSinceEpoch ?? 0}|$title|$body';
  return LocalPushContent(
    systemId: stableLocalNotificationId(sourceId),
    title: title.trim(),
    body: body,
    payload: message.data.isNotEmpty ? jsonEncode(message.data) : null,
  );
}

/// Expanded shade uses [BigTextStyleInformation]: the full body, not a
/// shortened one-line preview. Collapsed still shows one line (Android OS).
@visibleForTesting
BigTextStyleInformation bigTextStyleForPush({
  required String title,
  required String body,
}) {
  final expanded = body.trim().isEmpty ? title : body;
  final heading = title.trim();
  return BigTextStyleInformation(
    expanded,
    contentTitle: heading.isEmpty ? null : heading,
  );
}

@visibleForTesting
NotificationDetails notificationDetailsForPush(LocalPushContent content) =>
    NotificationDetails(
      android: AndroidNotificationDetails(
        kOmunduNotificationChannelId,
        kOmunduNotificationChannelName,
        channelDescription: 'Notifications mentorat, formations et alertes',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        category: AndroidNotificationCategory.message,
        styleInformation: bigTextStyleForPush(
          title: content.title,
          body: content.body,
        ),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

/// Registers the high-importance Android channel (sound + vibration) and
/// prepares local notifications for foreground FCM messages.
class LocalNotificationService {
  LocalNotificationService._();

  static bool _initialized = false;
  static bool _permissionRequested = false;
  static bool _launchDetailsRead = false;
  static bool _hasPendingTap = false;
  static String? _pendingTapPayload;
  static LocalNotificationTapHandler? _onTap;

  static Future<void> ensureInitialized({
    LocalNotificationTapHandler? onTap,
    bool requestPermission = true,
  }) async {
    if (onTap != null) {
      _onTap = onTap;
    }
    if (kIsWeb) return;
    if (_initialized) {
      if (requestPermission) {
        await _requestAndroidPermission();
      }
      _flushPendingTap();
      return;
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await omunduLocalNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        _handleTap(response.payload);
      },
    );

    if (defaultTargetPlatform == TargetPlatform.android) {
      const channel = AndroidNotificationChannel(
        kOmunduNotificationChannelId,
        kOmunduNotificationChannelName,
        description: 'Notifications mentorat, formations et alertes',
        importance: Importance.high,
      );

      final androidPlugin = omunduLocalNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(channel);
    }
    if (requestPermission) {
      await _requestAndroidPermission();
    }

    _initialized = true;
    AppLogger.d('Local notification channel ready');

    if (!_launchDetailsRead) {
      _launchDetailsRead = true;
      final launchDetails = await omunduLocalNotifications
          .getNotificationAppLaunchDetails();
      final launchResponse = launchDetails?.notificationResponse;
      if (launchDetails?.didNotificationLaunchApp ?? false) {
        _handleTap(launchResponse?.payload);
      }
    }
    _flushPendingTap();
  }

  static void _handleTap(String? payload) {
    if (_onTap == null) {
      _hasPendingTap = true;
      _pendingTapPayload = payload;
      return;
    }
    _onTap?.call(payload);
  }

  static void _flushPendingTap() {
    if (!_hasPendingTap || _onTap == null) return;
    final payload = _pendingTapPayload;
    _hasPendingTap = false;
    _pendingTapPayload = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _onTap?.call(payload));
  }

  static Future<void> _requestAndroidPermission() async {
    if (_permissionRequested ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    _permissionRequested = true;
    final androidPlugin = omunduLocalNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();
  }

  static Future<void> showForegroundMessage(RemoteMessage message) async {
    await showRemoteMessage(message);
  }

  static Future<void> showRemoteMessage(
    RemoteMessage message, {
    bool requestPermission = false,
  }) async {
    await ensureInitialized(requestPermission: requestPermission);
    final content = localPushContentFromMessage(message);
    if (content == null) return;

    await omunduLocalNotifications.show(
      content.systemId,
      content.title.trim().isEmpty ? null : content.title,
      content.body,
      notificationDetailsForPush(content),
      payload: content.payload,
    );
  }
}
