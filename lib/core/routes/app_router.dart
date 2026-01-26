import 'package:flutter/material.dart';

import 'app_routes.dart';

// Import feature views (to be implemented)
// import '../../features/splash/view/splash_view.dart';
// import '../../features/onboarding/view/onboarding_view.dart';
// import '../../features/auth/view/login_view.dart';
// import '../../features/auth/view/register_view.dart';
// import '../../features/auth/view/forgot_password_view.dart';
// import '../../features/home/view/home_view.dart';
// ... etc

/// MentorHer Route Generator
///
/// Handles route generation and navigation logic.
class AppRouter {
  /// Generate route based on settings
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      // ============================================
      // INITIAL ROUTES
      // ============================================

      case AppRoutes.splash:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Splash Screen'))),
          settings,
        );

      case AppRoutes.onboarding:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Onboarding'))),
          settings,
        );

      // ============================================
      // AUTH ROUTES
      // ============================================

      case AppRoutes.login:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Login'))),
          settings,
        );

      case AppRoutes.register:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Register'))),
          settings,
        );

      case AppRoutes.forgotPassword:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Forgot Password'))),
          settings,
        );

      // ============================================
      // MAIN ROUTES
      // ============================================

      case AppRoutes.home:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Home'))),
          settings,
        );

      // ============================================
      // MENTORSHIP ROUTES
      // ============================================

      case AppRoutes.mentorList:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Mentor List'))),
          settings,
        );

      // ============================================
      // PROFILE ROUTES
      // ============================================

      case AppRoutes.profile:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Profile'))),
          settings,
        );

      case AppRoutes.editProfile:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Edit Profile'))),
          settings,
        );

      // ============================================
      // RESOURCES ROUTES
      // ============================================

      case AppRoutes.resources:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Resources'))),
          settings,
        );

      // ============================================
      // GOALS ROUTES
      // ============================================

      case AppRoutes.goals:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Goals'))),
          settings,
        );

      case AppRoutes.createGoal:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Create Goal'))),
          settings,
        );

      // ============================================
      // CHAT ROUTES
      // ============================================

      case AppRoutes.chatList:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Chat List'))),
          settings,
        );

      // ============================================
      // NOTIFICATIONS ROUTES
      // ============================================

      case AppRoutes.notifications:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Notifications'))),
          settings,
        );

      // ============================================
      // SETTINGS ROUTES
      // ============================================

      case AppRoutes.settings:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Settings'))),
          settings,
        );

      // ============================================
      // DEFAULT / 404
      // ============================================

      default:
        // Handle dynamic routes with parameters
        if (settings.name != null) {
          final uri = Uri.parse(settings.name!);

          // Mentor detail route: /mentor/:id
          if (uri.pathSegments.length == 2 &&
              uri.pathSegments[0] == 'mentor') {
            final mentorId = uri.pathSegments[1];
            return _buildRoute(
              Scaffold(body: Center(child: Text('Mentor Detail: $mentorId'))),
              settings,
            );
          }

          // Session route: /session/:id
          if (uri.pathSegments.length == 2 &&
              uri.pathSegments[0] == 'session') {
            final sessionId = uri.pathSegments[1];
            return _buildRoute(
              Scaffold(body: Center(child: Text('Session: $sessionId'))),
              settings,
            );
          }

          // Goal detail route: /goal/:id
          if (uri.pathSegments.length == 2 && uri.pathSegments[0] == 'goal') {
            final goalId = uri.pathSegments[1];
            return _buildRoute(
              Scaffold(body: Center(child: Text('Goal Detail: $goalId'))),
              settings,
            );
          }

          // Resource detail route: /resource/:id
          if (uri.pathSegments.length == 2 &&
              uri.pathSegments[0] == 'resource') {
            final resourceId = uri.pathSegments[1];
            return _buildRoute(
              Scaffold(
                  body: Center(child: Text('Resource Detail: $resourceId'))),
              settings,
            );
          }

          // Chat route: /chat/:conversationId
          if (uri.pathSegments.length == 2 && uri.pathSegments[0] == 'chat') {
            final conversationId = uri.pathSegments[1];
            return _buildRoute(
              Scaffold(body: Center(child: Text('Chat: $conversationId'))),
              settings,
            );
          }
        }

        // 404 - Route not found
        return _buildRoute(
          Scaffold(
            appBar: AppBar(title: const Text('Page Not Found')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'Route "${settings.name}" not found',
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          settings,
        );
    }
  }

  /// Build a MaterialPageRoute with standard transition
  static MaterialPageRoute<dynamic> _buildRoute(
    Widget page,
    RouteSettings settings,
  ) {
    return MaterialPageRoute<dynamic>(
      builder: (_) => page,
      settings: settings,
    );
  }

  /// Build a route with fade transition
  static PageRouteBuilder<dynamic> _buildFadeRoute(
    Widget page,
    RouteSettings settings,
  ) {
    return PageRouteBuilder<dynamic>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }

  /// Build a route with slide transition
  static PageRouteBuilder<dynamic> _buildSlideRoute(
    Widget page,
    RouteSettings settings, {
    Offset beginOffset = const Offset(1.0, 0.0),
  }) {
    return PageRouteBuilder<dynamic>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final tween = Tween<Offset>(begin: beginOffset, end: Offset.zero);
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        );
        return SlideTransition(
          position: tween.animate(curvedAnimation),
          child: child,
        );
      },
    );
  }
}
