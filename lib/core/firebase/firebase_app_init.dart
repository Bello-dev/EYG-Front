import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';
import '../logging/app_logger.dart';

/// Initializes Firebase once per process using FlutterFire-generated options.
///
/// Before `flutterfire configure`, falls back to native config when present
/// (`google-services.json` on Android).
Future<bool> initializeFirebaseApp() async {
  if (kIsWeb) return false;
  if (Firebase.apps.isNotEmpty) return true;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    return true;
  } on UnsupportedError {
    // Placeholder firebase_options.dart — try native google-services.json.
    try {
      await Firebase.initializeApp();
      return true;
    } on Object catch (e) {
      AppLogger.d('Firebase not configured: $e');
      return false;
    }
  } on Object catch (e) {
    AppLogger.d('Firebase initialization failed: $e');
    return false;
  }
}
