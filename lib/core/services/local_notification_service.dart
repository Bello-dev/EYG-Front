import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../logging/app_logger.dart';

/// Android notification channel used by FCM and local foreground alerts.
const String kMentorHerNotificationChannelId = 'mentorher_alerts';
const String kMentorHerNotificationChannelName = 'MentorHer';

final FlutterLocalNotificationsPlugin mentorHerLocalNotifications =
    FlutterLocalNotificationsPlugin();

typedef LocalNotificationTapHandler = void Function(String? payload);

/// Registers the high-importance Android channel (sound + vibration) and
/// prepares local notifications for foreground FCM messages.
class LocalNotificationService {
  LocalNotificationService._();

  static bool _initialized = false;
  static LocalNotificationTapHandler? _onTap;

  static Future<void> ensureInitialized({
    LocalNotificationTapHandler? onTap,
  }) async {
    if (onTap != null) {
      _onTap = onTap;
    }
    if (_initialized || kIsWeb) return;

    final androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    final initSettings = InitializationSettings(android: androidInit);
    await mentorHerLocalNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        _onTap?.call(response.payload);
      },
    );

    if (defaultTargetPlatform == TargetPlatform.android) {
      const channel = AndroidNotificationChannel(
        kMentorHerNotificationChannelId,
        kMentorHerNotificationChannelName,
        description: 'Notifications mentorat, formations et alertes',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );

      final androidPlugin = mentorHerLocalNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(channel);
      await androidPlugin?.requestNotificationsPermission();
    }

    _initialized = true;
    AppLogger.d('Local notification channel ready');
  }

  static Future<void> showForegroundMessage(RemoteMessage message) async {
    if (!_initialized) return;

    final notification = message.notification;
    if (notification == null) return;

    final payload = message.data.isNotEmpty ? jsonEncode(message.data) : null;

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        kMentorHerNotificationChannelId,
        kMentorHerNotificationChannelName,
        channelDescription: 'Notifications mentorat, formations et alertes',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
      ),
    );

    await mentorHerLocalNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      details,
      payload: payload,
    );
  }
}
