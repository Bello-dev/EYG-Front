import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/config/env_config.dart';
import 'core/firebase/firebase_app_init.dart';
import 'core/logging/app_logger.dart';
import 'core/platform/exam_screen_guard.dart';
import 'core/platform/system_bars.dart';
import 'core/services/crashlytics_service.dart';
import 'core/services/local_notification_service.dart';
import 'firebase_messaging_background.dart';
import 'services/background_sync_service.dart';

/// Omundu App Entry Point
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
      if (kIsWeb && EnvConfig.isDev) {
        ErrorWidget.builder = (details) => Material(
          color: const Color(0xFFFFFBEB),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Text(
                details.exceptionAsString(),
                style: const TextStyle(
                  color: Color(0xFFB45309),
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
            ),
          ),
        );
      }
      if (kIsWeb) {
        SemanticsBinding.instance.ensureSemantics();
      }
      await disableExamScreenGuard();
      await EasyLocalization.ensureInitialized();
      await initializeDateFormatting('fr');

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

      unawaited(BackgroundSyncService.initialize());

      // Phones, tablets and foldables keep the orientation the device allows.
      // Android 16 ignores a forced portrait lock on large screens.
      await enableAppEdgeToEdge();
      SystemChrome.setSystemUIOverlayStyle(systemBarsOnLight);

      AppLogger.i('Starting Omundu [${EnvConfig.flavor}]');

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
          child: const ProviderScope(child: OmunduApp()),
        ),
      );
    },
    (error, stackTrace) {
      AppLogger.e('Uncaught error', error, stackTrace);
    },
  );
}
