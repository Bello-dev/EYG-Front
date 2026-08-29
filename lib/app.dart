import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/di/service_locator.dart';
import 'core/router/app_router.dart';
import 'core/services/push_notification_service.dart';
import 'core/services/version_check_service.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/providers/notification_provider.dart';

/// MentorHer Application Widget
///
/// Root widget that configures MaterialApp.router with GoRouter,
/// Riverpod state management, theme, and global settings.
class MentorHerApp extends ConsumerWidget {
  const MentorHerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final authState = ref.watch(authStateProvider);
    final pushService = ref.read(pushNotificationServiceProvider);

    ref
        .read(authStateProvider.notifier)
        .setBeforeExplicitLogout(pushService.unregister);

    // Push notifications follow the auth lifecycle: register the device
    // after login. Automatic session expiry deliberately retains the token.
    ref
      ..watch(syncServiceProvider)
      ..listen<AppAuthState>(authStateProvider, (previous, next) {
        final wasPushEligible =
            previous == AppAuthState.authenticated ||
            previous == AppAuthState.needsProfileSetup;
        final isPushEligible =
            next == AppAuthState.authenticated ||
            next == AppAuthState.needsProfileSetup;
        if (isPushEligible && !wasPushEligible) {
          unawaited(pushService.initialize());
          unawaited(ref.read(notificationProvider.notifier).loadUnreadCount());
        } else if (next == AppAuthState.banned) {
          unawaited(pushService.unregister());
        } else if (wasPushEligible && next == AppAuthState.unauthenticated) {
          pushService.suspendForExpiredSession();
        }
      });

    // The auth provider may already be authenticated before this listener is
    // attached when the session is restored from local storage.
    if (authState == AppAuthState.authenticated ||
        authState == AppAuthState.needsProfileSetup) {
      unawaited(pushService.initialize());
    }
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => pushService.markRouterReady(),
    );

    return MaterialApp.router(
      // App Info
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,

      // Localization
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,

      // Theme Configuration
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,

      // GoRouter Configuration
      routerConfig: router,

      // Builder for global configurations
      builder: (context, child) => VersionUpdateGate(
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.of(context).textScaler.scale(1.0).clamp(0.8, 1.3),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
