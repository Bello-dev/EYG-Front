import 'dart:async';
import 'dart:isolate';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../config/env_config.dart';
import '../firebase/firebase_app_init.dart';
import '../logging/app_logger.dart';

/// Crashlytics Service
///
/// Centralizes Firebase Crashlytics configuration and error reporting.
/// Only active in staging/production builds — disabled in dev & web.
class CrashlyticsService {
  CrashlyticsService._();

  static bool _initialized = false;

  /// Initialize Firebase and Crashlytics.
  ///
  /// Call this early in main() after WidgetsFlutterBinding.ensureInitialized().
  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      if (!await initializeFirebaseApp()) {
        AppLogger.d('Crashlytics: Firebase not configured');
        return;
      }

      // Disable Crashlytics in dev mode and on web
      if (EnvConfig.isDev || kIsWeb) {
        await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
          false,
        );
        AppLogger.d('Crashlytics: disabled (dev/web)');
      } else {
        await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
          true,
        );

        // Catch Flutter framework errors
        FlutterError.onError =
            FirebaseCrashlytics.instance.recordFlutterFatalError;

        // Catch errors outside of Flutter (async, isolate, etc.)
        Isolate.current.addErrorListener(
          RawReceivePort((List<dynamic> pair) async {
            final error = pair.first;
            final stack = pair.last is StackTrace
                ? pair.last as StackTrace
                : null;
            await FirebaseCrashlytics.instance.recordError(error, stack);
          }).sendPort,
        );

        AppLogger.i('Crashlytics: initialized for ${EnvConfig.flavor}');
      }

      _initialized = true;
    } on Exception catch (e) {
      AppLogger.e('Crashlytics initialization failed', e);
    }
  }

  /// Record a non-fatal error to Crashlytics.
  static Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) async {
    if (!_shouldReport) return;

    await FirebaseCrashlytics.instance.recordError(
      exception,
      stack,
      reason: reason ?? 'Non-fatal error',
      fatal: fatal,
    );
  }

  /// Log a message to Crashlytics (appears in crash reports).
  static Future<void> log(String message) async {
    if (!_shouldReport) return;
    await FirebaseCrashlytics.instance.log(message);
  }

  /// Set a custom key-value pair for crash reports.
  static Future<void> setCustomKey(String key, Object value) async {
    if (!_shouldReport) return;
    await FirebaseCrashlytics.instance.setCustomKey(key, value);
  }

  /// Set the user identifier for crash reports.
  static Future<void> setUserId(String userId) async {
    if (!_shouldReport) return;
    await FirebaseCrashlytics.instance.setUserIdentifier(userId);
  }

  /// Clear user identifier (call on logout).
  static Future<void> clearUserId() async {
    if (!_shouldReport) return;
    await FirebaseCrashlytics.instance.setUserIdentifier('');
  }

  /// Force a crash for testing purposes.
  ///
  /// DO NOT call in production — only for verifying Crashlytics setup.
  static void testCrash() {
    if (EnvConfig.isDev) {
      FirebaseCrashlytics.instance.crash();
    }
  }

  /// Whether we should report to Crashlytics.
  static bool get _shouldReport => _initialized && !EnvConfig.isDev && !kIsWeb;
}
