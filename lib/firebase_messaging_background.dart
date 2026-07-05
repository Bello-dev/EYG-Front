import 'package:firebase_messaging/firebase_messaging.dart';

import 'core/logging/app_logger.dart';

/// Background FCM handler (must be a top-level function).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  AppLogger.d('Push received (background): ${message.messageId}');
}
