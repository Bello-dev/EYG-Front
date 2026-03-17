import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mentor_her/features/onboarding/viewmodel/onboarding_viewmodel.dart';
import 'package:mentor_her/features/onboarding/view/onboarding_view.dart';
import 'package:mentor_her/features/auth/view/registration_view.dart';
import 'package:mentor_her/features/auth/view/otp_verification_view.dart';
import 'package:mentor_her/features/auth/view/profile_setup_view.dart';
import 'package:mentor_her/features/auth/view/login_view.dart';
import 'package:mentor_her/features/auth/view/additional_details_view.dart';
import 'package:mentor_her/features/home/view/home_view.dart';
import 'package:mentor_her/features/settings/view/settings_view.dart';
import 'package:mentor_her/features/settings/viewmodel/settings_viewmodel.dart';
import 'package:mentor_her/features/trainning/view/trainning_center_view.dart';
import 'package:mentor_her/features/trainning/viewmodel/training_viewmodel.dart';

import 'app_routes.dart';

// ... (omitted comments)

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
          ChangeNotifierProvider(
            create: (_) => OnboardingViewModel(),
            child: const OnboardingView(),
          ),
          settings,
        );

      // ============================================
      // AUTH ROUTES
      // ============================================

      case AppRoutes.login:
        return _buildRoute(const LoginView(), settings);

      case AppRoutes.register:
        // Although used as BottomSheet, keeping route just in case or for deep linking
        return _buildRoute(const RegistrationView(), settings);

      case AppRoutes.verifyEmail:
      case AppRoutes.verifyPhone:
        return _buildRoute(const OTPVerificationView(), settings);

      case AppRoutes.profile:
        return _buildRoute(const ProfileSetupView(), settings);

      case AppRoutes.additionalDetails:
        return _buildRoute(const AdditionalDetailsView(), settings);

      case AppRoutes.forgotPassword:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Forgot Password'))),
          settings,
        );

      // ============================================
      // MAIN ROUTES
      // ============================================

      case AppRoutes.home:
        return _buildRoute(const HomeView(), settings);

      // ============================================
      // TRAINING ROUTES
      // ============================================

      case AppRoutes.training:
        return _buildRoute(
          ChangeNotifierProvider(
            create: (_) => TrainingViewModel(),
            child: const TrainingCenterView(),
          ),
          settings,
        );

      case AppRoutes.allModules:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('All Modules'))),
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
          ChangeNotifierProvider(
            create: (_) => SettingsViewModel(),
            child: const SettingsView(),
          ),
          settings,
        );

      case AppRoutes.profileSetup:
        return _buildRoute(const ProfileSetupView(), settings);

      case AppRoutes.certificationDetails:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Certification Details'))),
          settings,
        );

      case AppRoutes.editName:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Edit Name'))),
          settings,
        );

      case AppRoutes.editPhone:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Edit Phone'))),
          settings,
        );

      case AppRoutes.editEmail:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Edit Email'))),
          settings,
        );

      case AppRoutes.editLocation:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Edit Location'))),
          settings,
        );

      case AppRoutes.changePassword:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Change Password'))),
          settings,
        );

      case AppRoutes.helpCenter:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Help Center'))),
          settings,
        );

      case AppRoutes.contactUs:
        return _buildRoute(
          const Scaffold(body: Center(child: Text('Contact Us'))),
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
          if (uri.pathSegments.length == 2 && uri.pathSegments[0] == 'mentor') {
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
                body: Center(child: Text('Resource Detail: $resourceId')),
              ),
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
    return MaterialPageRoute<dynamic>(builder: (_) => page, settings: settings);
  }
}
