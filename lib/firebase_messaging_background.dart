import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import 'core/firebase/firebase_app_init.dart';
import 'core/logging/app_logger.dart';
import 'core/services/local_notification_service.dart';

/// Background FCM handler (must be a top-level function).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Android displays legacy notification-payload messages itself. Only v2
  // data-only messages need a local tray notification.
  if (message.notification != null) return;

  WidgetsFlutterBinding.ensureInitialized();
  if (!await initializeFirebaseApp()) {
    AppLogger.e('Background push skipped: Firebase unavailable');
    return;
  }
  await LocalNotificationService.showRemoteMessage(message);
  AppLogger.d('Push received (background): ${message.messageId}');
}
