import 'package:flutter/material.dart';

import 'core/routes/app_router.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';

/// MentorHer Application Widget
///
/// Root widget that configures MaterialApp with theme, routes, and global settings.
class MentorHerApp extends StatelessWidget {
  const MentorHerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // App Info
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,

      // Theme Configuration
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,

      // Route Configuration
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRouter.generateRoute,

      // Builder for global configurations
      builder: (context, child) {
        // Apply global text scaling limits for accessibility
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.of(context).textScaler.scale(1.0).clamp(0.8, 1.3),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
