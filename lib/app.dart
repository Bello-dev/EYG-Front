import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/di/service_locator.dart';
import 'core/layout/responsive.dart';
import 'core/platform/system_bars.dart';
import 'core/router/app_router.dart';
import 'core/services/application_realtime.dart';
import 'core/services/push_notification_service.dart';
import 'core/services/realtime_refresh.dart';
import 'core/services/version_check_service.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/providers/notification_provider.dart';

/// Omundu Application Widget
///
/// Root widget that configures MaterialApp.router with GoRouter,
/// Riverpod state management, theme, and global settings.
class OmunduApp extends ConsumerStatefulWidget {
  const OmunduApp({super.key});

  @override
  ConsumerState<OmunduApp> createState() => _OmunduAppState();
}

class _OmunduAppState extends ConsumerState<OmunduApp>
    with WidgetsBindingObserver {
  final PushAuthLifecycle _pushAuthLifecycle = PushAuthLifecycle();
  ProviderSubscription<AppAuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final pushService = ref.read(pushNotificationServiceProvider);
    ref
        .read(authStateProvider.notifier)
        .setBeforeExplicitLogout(pushService.unregister);
    _authSubscription = ref.listenManual<AppAuthState>(
      authStateProvider,
      (previous, next) => _applyPushAuth(next, pushService),
      fireImmediately: true,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      pushService.markRouterReady();
      unawaited(VersionCheckService.checkForUpdates(force: true));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(applicationRealtimeProvider).reconnect();
      if (ref.read(authStateProvider) == AppAuthState.authenticated) {
        unawaited(ref.read(syncServiceProvider).syncWhenOnline());
      }
      unawaited(VersionCheckService.checkForUpdates());
    }
  }

  void _applyPushAuth(AppAuthState next, PushNotificationService pushService) {
    switch (_pushAuthLifecycle.transition(next)) {
      case PushAuthCommand.initialize:
        unawaited(pushService.initialize(newSession: true));
        unawaited(ref.read(notificationProvider.notifier).loadUnreadCount());
      case PushAuthCommand.unregister:
        unawaited(pushService.unregister());
      case PushAuthCommand.suspend:
        pushService.suspendForExpiredSession();
      case null:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSubscription?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    ref
      ..watch(syncServiceProvider)
      ..watch(realtimeRefreshProvider);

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
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBarsOnLight,
        child: VersionUpdateGate(
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: ResponsiveTextScaler(
                system: MediaQuery.textScalerOf(context),
                width: MediaQuery.sizeOf(context).width,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
