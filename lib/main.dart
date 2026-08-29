import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/env_config.dart';
import 'core/firebase/firebase_app_init.dart';
import 'core/logging/app_logger.dart';
import 'core/platform/exam_screen_guard.dart';
import 'core/services/crashlytics_service.dart';
import 'core/services/local_notification_service.dart';
import 'core/services/version_check_service.dart';
import 'firebase_messaging_background.dart';
import 'services/background_sync_service.dart';

/// MentorHer App Entry Point
///
/// Initializes necessary services and runs the app with
/// Riverpod as the single state management solution.
void main() {
  // Run everything inside runZonedGuarded so bindings and runApp
  // share the same zone (avoids zone mismatch warning).
  runZonedGuarded(
    () async {
      // Ensure Flutter bindings are initialized
      WidgetsFlutterBinding.ensureInitialized();
      // Always enable web semantics so Playwright/a11y can drive UI.
      // Production packaging still uses FLAVOR=prod; this only exposes the
      // accessibility tree (no auth impact). Gate can be tightened later if needed.
      if (kIsWeb) {
        SemanticsBinding.instance.ensureSemantics();
      }
      await disableExamScreenGuard();
      await EasyLocalization.ensureInitialized();

      if (EnvConfig.enablePerformanceMonitoring) {
        await CrashlyticsService.initialize();
      }

      if (await initializeFirebaseApp()) {
        FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler,
        );
        // Initialize the plugin even while logged out so data-only push taps
        // can be retained until authentication and navigation are ready.
        await LocalNotificationService.ensureInitialized(
          requestPermission: false,
        );
      }

      // Non-blocking version check (mandatory updates handled in-app)
      unawaited(VersionCheckService.checkForUpdates());
      unawaited(BackgroundSyncService.initialize());

      // Set preferred orientations (portrait only for mobile-first)
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);

      // Set system UI overlay style
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      );

      AppLogger.i('Starting MentorHer [${EnvConfig.flavor}]');

      // Global error handling
      FlutterError.onError = (details) {
        AppLogger.e('Flutter Error', details.exception, details.stack);
      };

      runApp(
        EasyLocalization(
          supportedLocales: const [Locale('en'), Locale('fr')],
          path: 'assets/translations',
          fallbackLocale: const Locale('en'),
          useOnlyLangCode: true,
          child: const ProviderScope(child: MentorHerApp()),
        ),
      );
    },
    (error, stackTrace) {
      AppLogger.e('Uncaught error', error, stackTrace);
    },
  );
}
