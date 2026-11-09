import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/course_authoring/admin_course_create_screen.dart';
import '../../features/admin/course_authoring/admin_course_preview_screen.dart';
import '../../features/admin/course_authoring/admin_module_preview_screen.dart';
import '../../features/admin/course_authoring/admin_quiz_preview_screen.dart';
import '../../features/admin/course_authoring/admin_section_preview_screen.dart';
import '../../features/admin/view/admin_pin_setup_view.dart';
import '../../features/admin/view/admin_unlock_view.dart';
import '../../features/auth/view/additional_details_view.dart';
import '../../features/auth/view/login_view.dart';
import '../../features/auth/view/otp_verification_view.dart';
import '../../features/auth/view/password_views.dart';
import '../../features/auth/view/profile_setup_view.dart';
import '../../features/auth/view/registration_view.dart';
import '../../features/home/view/home_view.dart';
import '../../features/hq/view/hq_certificates_view.dart';
import '../../features/hq/view/hq_courses_view.dart';
import '../../features/hq/view/hq_imports_view.dart';
import '../../features/hq/view/hq_people_views.dart';
import '../../features/hq/view/hq_quotes_view.dart';
import '../../features/hq/view/hq_risks_view.dart';
import '../../features/hq/view/hq_sessions_view.dart';
import '../../features/hq/view/hq_users_view.dart';
import '../../features/mentees/view/mentee_detail_view.dart';
import '../../features/notifications/view/notification_detail_view.dart';
import '../../features/notifications/view/notifications_view.dart';
import '../../features/offline_learners/view/offline_learners_view.dart';
import '../../features/onboarding/view/onboarding_view.dart';
import '../../features/profile/view/edit_profile_view.dart';
import '../../features/reporting/view/my_report_detail_view.dart';
import '../../features/reporting/view/submit_report_view.dart';
import '../../features/settings/view/delete_account_view.dart';
import '../../features/settings/view/privacy_policy_view.dart';
import '../../features/settings/view/settings_view.dart';
import '../../features/settings/view/terms_of_use_view.dart';
import '../../features/shop/view/event_detail_view.dart';
import '../../features/shop/view/events_view.dart';
import '../../features/shop/view/shop_view.dart';
import '../../features/supervision/view/mentor_assignment_requests_view.dart';
import '../../features/supervision/view/mentor_profile_view.dart';
import '../../features/supervision/view/missing_reports_view.dart';
import '../../features/supervision/view/report_review_view.dart';
import '../../features/supervision/view/sector_reports_view.dart';
import '../../features/trainning/view/certificates_view.dart';
import '../../features/trainning/view/course_detail_view.dart';
import '../../features/trainning/view/courses_view.dart';
import '../../features/trainning/view/module_detail_view.dart';
import '../../features/trainning/view/quiz_view.dart';
import '../auth/access_control.dart';
import '../auth/admin_biometric_gate.dart';
import '../di/current_user_provider.dart';
import '../di/service_locator.dart';
import '../neo/neo_page.dart';

/// GoRouter route path constants
abstract class RoutePaths {
  // Initial
  static const String splash = '/';
  static const String onboarding = '/onboarding';

  // Auth
  static const String login = '/login';
  static const String register = '/register';
  static const String verifyPhone = '/verify-phone';
  static const String setPassword = '/set-password';
  static const String profile = '/profile-setup';
  static const String additionalDetails = '/additional-details';

  // Main
  static const String home = '/home';

  // Mentees
  static const String mentees = '/mentees';
  static const String menteeDetail = '/mentees/:id';
  static const String addMentee = '/mentees/add';
  static const String offlineLearners = '/offline-learners';
  static const String offlineLearnerCreate = '/offline-learners/create';
  static const String offlineLearnerDetail = '/offline-learners/:id';
  static String offlineLearnerDetailPath(String id) => '/offline-learners/$id';

  // Profile
  static const String editProfile = '/profile/edit';

  // Training / LMS
  static const String courses = '/courses';
  static const String formationMap = '/formation';
  static const String courseDetail = '/courses/:id';
  static const String moduleDetail = '/courses/:id/modules/:moduleId';
  static const String quiz = '/courses/:id/quiz';
  static const String finalQuiz = '/courses/:id/final-quiz';
  static const String certificates = '/certificates';

  // Reporting
  static const String reports = '/reports';
  static const String reportDetail = '/reports/:reportId';
  static const String submitReport = '/reports/submit';
  static const String risks = '/reports/risks';

  // Supervision (chef de secteur, directeur régional, admin)
  static const String teamMentor = '/team/:mentorId';
  static const String sectorReports = '/review/reports';
  static const String missingReports = '/review/reports/missing';
  static const String mentorAssignmentRequests = '/review/mentor-requests';
  static const String reviewReport = '/review/reports/:reportId';
  static String teamMentorPath(String mentorId) => '/team/$mentorId';
  static String reviewReportPath(String reportId) =>
      '/review/reports/$reportId';
  static String sectorReportsPath({
    String? mentorId,
    String? mentorName,
    bool pendingOnly = false,
  }) => Uri(
    path: sectorReports,
    queryParameters: {
      'mentor': ?mentorId,
      'name': ?mentorName,
      if (pendingOnly) 'filter': 'pending',
    },
  ).toString();

  // Shop / Economy
  static const String shop = '/shop';
  static const String events = '/events';
  static const String eventDetail = '/events/:id';

  // Notifications
  static const String notifications = '/notifications';
  static const String notificationDetail = '/notifications/:id';

  // Settings
  static const String settings = '/settings';
  static const String privacyPolicy = '/settings/privacy';
  static const String termsOfUse = '/settings/terms';
  static const String deleteAccount = '/settings/delete-account';
  static const String passwordSettings = '/settings/password';

  // Admin Dashboard
  static const String adminDashboard = '/admin';
  static const String adminUnlock = '/admin/unlock';
  static const String adminPinSetup = '/admin/pin-setup';
  static const String adminMentors = '/admin/mentors';
  static const String adminMentorDetail = '/admin/mentors/:mentorId';
  static const String adminReports = '/admin/reports';
  static const String adminReportDetail = '/admin/reports/:reportId';
  static const String adminMentees = '/admin/mentees';
  static const String adminRisks = '/admin/risks';
  static const String adminSessions = '/admin/sessions';
  static const String adminAnalytics = '/admin/analytics';
  static const String adminProxyReport = '/admin/proxy-report';
  static const String adminUsers = '/admin/users';
  static const String adminCertificates = '/admin/certificates';
  static const String adminCourses = '/admin/courses';
  static const String adminCourseCreate = '/admin/courses/create';
  static const String adminCourseDetail = '/admin/courses/:courseId';
  static const String adminCourseSection =
      '/admin/courses/:courseId/sections/:sectionId';
  static const String adminCourseModule =
      '/admin/courses/:courseId/modules/:moduleId';
  static const String adminCourseQuiz = '/admin/courses/:courseId/quiz';
  static const String hqRisks = '/hq/risks';
  static const String hqQuotes = '/hq/quotes';
  static const String hqUsers = '/hq/users';
  static const String hqMentees = '/hq/mentees';
  static const String hqMentors = '/hq/mentors';
  static const String hqCertificates = '/hq/certificates';
  static const String hqSessions = '/hq/sessions';
  static const String hqMenteeImports = '/hq/imports/mentees';
  static const String adminCourseFinalQuiz =
      '/admin/courses/:courseId/final-quiz';

  @Deprecated('Use adminCourseCreate or adminCourseDetailPath')
  static const String adminCourseEditor = '/admin/courses/editor';

  // Banned
  static const String banned = '/banned';

  // Helpers
  static String menteeDetailPath(String id) => '/mentees/$id';
  static String courseDetailPath(String id) => '/courses/$id';
  static String moduleDetailPath(
    String courseId,
    String moduleId, {
    String? sectionId,
  }) {
    final base = '/courses/$courseId/modules/$moduleId';
    if (sectionId == null || sectionId.isEmpty) {
      return base;
    }
    return '$base?section=$sectionId';
  }

  static String quizPath(String courseId, {String? sectionId}) {
    final base = '/courses/$courseId/quiz';
    if (sectionId == null || sectionId.isEmpty) {
      return base;
    }
    return '$base?section=$sectionId';
  }

  static String finalQuizPath(String courseId) =>
      '/courses/$courseId/final-quiz';

  static String eventDetailPath(String id) => '/events/$id';

  static String notificationDetailPath(String id) => '/notifications/$id';

  static String reportDetailPath(String id) => '/reports/$id';

  static String adminCourseDetailPath(String courseId, {bool edit = false}) {
    final base = '/admin/courses/$courseId';
    if (edit) return '$base?edit=true';
    return base;
  }

  static String adminCourseSectionPath(String courseId, String sectionId) =>
      '/admin/courses/$courseId/sections/$sectionId';

  static String adminCourseModulePath(
    String courseId,
    String moduleId, {
    required String sectionId,
  }) => '/admin/courses/$courseId/modules/$moduleId?section=$sectionId';

  static String adminCourseQuizPath(
    String courseId, {
    required String sectionId,
  }) => '/admin/courses/$courseId/quiz?section=$sectionId';

  static String adminCourseFinalQuizPath(String courseId) =>
      '/admin/courses/$courseId/final-quiz';
}

/// GoRouter provider
final routerProvider = Provider<GoRouter>((ref) {
  // Recreating GoRouter resets navigation to the splash route. Auth and the
  // admin unlock gate must refresh the same router, or a successful biometric
  // check dumps the admin back on the home page.
  final refresh = ValueNotifier<int>(0);
  void bump() => refresh.value++;
  ref
    ..listen(authStateProvider, (_, _) => bump())
    ..listen(currentUserProvider, (_, _) => bump())
    ..listen(adminBiometricGateProvider, (_, _) => bump())
    ..onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: RoutePaths.splash,
    debugLogDiagnostics: true,
    refreshListenable: refresh,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final currentUserAsync = ref.read(currentUserProvider);
      final adminGate = ref.read(adminBiometricGateProvider);
      final isAuthenticated = authState == AppAuthState.authenticated;
      final isBanned = authState == AppAuthState.banned;
      final needsOnboarding = authState == AppAuthState.needsOnboarding;
      final isLoading =
          authState == AppAuthState.initial ||
          authState == AppAuthState.loading;
      final isOnAuthRoute =
          state.matchedLocation == RoutePaths.login ||
          state.matchedLocation == RoutePaths.register ||
          state.matchedLocation == RoutePaths.verifyPhone ||
          state.matchedLocation == RoutePaths.onboarding;
      final isProfileRoute =
          state.matchedLocation == RoutePaths.profile ||
          state.matchedLocation == RoutePaths.additionalDetails ||
          state.matchedLocation == RoutePaths.setPassword;
      final needsProfileSetup = authState == AppAuthState.needsProfileSetup;
      final isSplash = state.matchedLocation == RoutePaths.splash;
      final isRoleProtectedRoute =
          state.matchedLocation.startsWith('/admin') ||
          state.matchedLocation.startsWith('/hq') ||
          state.matchedLocation.startsWith('/team') ||
          state.matchedLocation.startsWith('/review') ||
          state.matchedLocation.startsWith('/mentees') ||
          state.matchedLocation.startsWith('/offline-learners') ||
          state.matchedLocation.startsWith('/reports');

      if (isRoleProtectedRoute) {
        final stayingOnUnlock = state.matchedLocation.startsWith(
          RoutePaths.adminUnlock,
        );
        // A background refresh retains the last user. Do not discard the
        // current page; permissions are checked again when fresh data arrives.
        if (!stayingOnUnlock &&
            (isLoading ||
                (currentUserAsync.isLoading && !currentUserAsync.hasValue))) {
          return RoutePaths.splash;
        }

        if (authState == AppAuthState.unauthenticated) {
          return RoutePaths.login;
        }

        final currentUser = currentUserAsync.valueOrNull;
        if (currentUser == null) {
          return RoutePaths.home;
        }

        if (!AccessControl.canAccessPath(currentUser, state.matchedLocation)) {
          return RoutePaths.home;
        }

        // Device unlock + PIN setup gate for ADMIN_HQ / SUPER_ADMIN.
        if (AccessControl.hasAdminWorkspace(currentUser) &&
            AccessControl.requiresAdminDeviceUnlock(state.matchedLocation)) {
          if (!adminGate.isHydrated) {
            return RoutePaths.splash;
          }
          if (!adminGate.isUnlocked) {
            final from = Uri.encodeComponent(state.uri.toString());
            return '${RoutePaths.adminUnlock}?from=$from';
          }
          // PIN status is checked only when a sensitive action requires a
          // step-up confirmation, never while opening the admin workspace.
        }
      }

      if (isLoading) {
        if (isSplash ||
            state.matchedLocation.startsWith(RoutePaths.adminUnlock)) {
          return null;
        }
        return RoutePaths.splash;
      }

      if (needsOnboarding) {
        if (isSplash) return RoutePaths.onboarding;
        if (state.matchedLocation != RoutePaths.onboarding) {
          return RoutePaths.onboarding;
        }
      }

      if (needsProfileSetup) {
        if (isSplash) return RoutePaths.profile;
        if (!isProfileRoute) {
          return RoutePaths.profile;
        }
        return null;
      }

      if (authState == AppAuthState.unauthenticated) {
        if (isSplash) return RoutePaths.onboarding;
        if (!isOnAuthRoute) return RoutePaths.login;
      }

      final signedInUser = currentUserAsync.valueOrNull;
      if (signedInUser != null &&
          AccessControl.isLearnerTrainingRoute(state.matchedLocation) &&
          !AccessControl.canFollowTraining(signedInUser)) {
        return RoutePaths.home;
      }

      // Banned users always see the banned screen
      if (isBanned && state.matchedLocation != RoutePaths.banned) {
        return RoutePaths.banned;
      }

      // Authenticated users leaving auth/onboarding go home (profile setup handled above)
      if (isAuthenticated && (isOnAuthRoute || isSplash || needsOnboarding)) {
        return RoutePaths.home;
      }

      return null;
    },
    routes: [
      // ============================================
      // INITIAL ROUTES
      // ============================================
      GoRoute(
        path: RoutePaths.splash,
        builder: (context, state) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        builder: (context, state) => const OnboardingView(),
      ),

      // ============================================
      // AUTH ROUTES
      // ============================================
      GoRoute(
        path: RoutePaths.login,
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: RoutePaths.register,
        builder: (context, state) => const RegistrationView(),
      ),
      GoRoute(
        path: RoutePaths.verifyPhone,
        builder: (context, state) => const OTPVerificationView(),
      ),
      GoRoute(
        path: RoutePaths.setPassword,
        builder: (context, state) => const SetPasswordView(),
      ),
      GoRoute(
        path: RoutePaths.profile,
        builder: (context, state) => const ProfileSetupView(),
      ),
      GoRoute(
        path: RoutePaths.additionalDetails,
        builder: (context, state) => const AdditionalDetailsView(),
      ),

      // ============================================
      // BANNED
      // ============================================
      GoRoute(
        path: RoutePaths.banned,
        builder: (context, state) => const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.block, size: 80, color: Colors.red),
                  SizedBox(height: 24),
                  Text(
                    'Account Suspended',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Your account has been suspended. '
                    'Please contact support for more information.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),

      // ============================================
      // MAIN ROUTES
      // ============================================
      GoRoute(
        path: RoutePaths.home,
        builder: (context, state) {
          final tab = state.uri.queryParameters['tab'];
          final initialNavIndex = switch (tab) {
            'training' || 'reports' || 'analytics' || 'team' || '1' => 1,
            'mentees' || 'risks' || 'network' || '2' => 2,
            'settings' || '3' => 3,
            _ => 0,
          };
          return HomeView(initialNavIndex: initialNavIndex);
        },
      ),

      // ============================================
      // MENTEES ROUTES
      // ============================================
      GoRoute(
        path: RoutePaths.mentees,
        redirect: (context, state) => '${RoutePaths.home}?tab=mentees',
      ),
      GoRoute(
        path: RoutePaths.addMentee,
        redirect: (context, state) => '${RoutePaths.home}?tab=mentees',
      ),
      GoRoute(
        path: RoutePaths.menteeDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return MenteeDetailView(menteeId: id);
        },
      ),
      GoRoute(
        path: RoutePaths.offlineLearners,
        builder: (context, state) => const OfflineLearnersView(),
      ),
      GoRoute(
        path: RoutePaths.offlineLearnerCreate,
        builder: (context, state) => const OfflineLearnerCreateView(),
      ),
      GoRoute(
        path: RoutePaths.offlineLearnerDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return OfflineLearnerDetailView(userId: id);
        },
      ),

      // ============================================
      // TRAINING / LMS ROUTES
      // ============================================
      GoRoute(
        path: RoutePaths.formationMap,
        redirect: (context, state) => RoutePaths.courses,
      ),
      GoRoute(
        path: RoutePaths.courses,
        builder: (context, state) => const CoursesView(showMainNav: true),
      ),
      GoRoute(
        path: RoutePaths.courseDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return NeoFormTheme(
            child: CourseDetailView(key: ValueKey(id), courseId: id),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.moduleDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final moduleId = state.pathParameters['moduleId']!;
          return NeoFormTheme(
            child: ModuleDetailView(
              courseId: id,
              moduleId: moduleId,
              sectionId: state.uri.queryParameters['section'],
            ),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.quiz,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return NeoFormTheme(
            child: QuizView(
              courseId: id,
              sectionId: state.uri.queryParameters['section'],
            ),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.finalQuiz,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return NeoFormTheme(child: QuizView(courseId: id, isFinalQuiz: true));
        },
      ),
      GoRoute(
        path: RoutePaths.certificates,
        builder: (context, state) =>
            const NeoFormTheme(child: CertificatesView()),
      ),

      // ============================================
      // REPORTING ROUTES
      // ============================================
      GoRoute(
        path: RoutePaths.reports,
        redirect: (context, state) => '${RoutePaths.home}?tab=reports',
      ),
      GoRoute(
        path: RoutePaths.submitReport,
        builder: (context, state) => const SubmitReportView(),
      ),
      GoRoute(
        path: RoutePaths.risks,
        redirect: (context, state) => '${RoutePaths.home}?tab=risks',
      ),
      GoRoute(
        path: RoutePaths.reportDetail,
        builder: (context, state) =>
            MyReportDetailView(reportId: state.pathParameters['reportId']!),
      ),
      GoRoute(
        path: RoutePaths.teamMentor,
        builder: (context, state) =>
            MentorProfileView(mentorId: state.pathParameters['mentorId']!),
      ),
      GoRoute(
        path: RoutePaths.missingReports,
        builder: (context, state) => const MissingReportsView(),
      ),
      GoRoute(
        path: '/review/mentoring-analytics',
        builder: (context, state) =>
            const MissingReportsView(analyticsMode: true),
      ),
      GoRoute(
        path: RoutePaths.mentorAssignmentRequests,
        builder: (context, state) => const MentorAssignmentRequestsView(),
      ),
      GoRoute(
        path: RoutePaths.sectorReports,
        builder: (context, state) => SectorReportsView(
          mentorId: state.uri.queryParameters['mentor'],
          mentorName: state.uri.queryParameters['name'],
          initialFilter: state.uri.queryParameters['filter'] == 'pending'
              ? ReviewFilter.pending
              : ReviewFilter.all,
        ),
      ),
      GoRoute(
        path: RoutePaths.reviewReport,
        builder: (context, state) =>
            ReportReviewView(reportId: state.pathParameters['reportId']!),
      ),

      // ============================================
      // SHOP / ECONOMY ROUTES
      // ============================================
      GoRoute(
        path: RoutePaths.shop,
        builder: (context, state) => const NeoFormTheme(child: ShopView()),
      ),
      GoRoute(
        path: RoutePaths.events,
        builder: (context, state) => const NeoFormTheme(child: EventsView()),
      ),
      GoRoute(
        path: RoutePaths.eventDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return NeoFormTheme(child: EventDetailView(eventId: id));
        },
      ),

      // ============================================
      // NOTIFICATIONS
      // ============================================
      GoRoute(
        path: RoutePaths.notifications,
        builder: (context, state) =>
            const NeoFormTheme(child: NotificationsView()),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return NeoFormTheme(
                child: NotificationDetailView(notificationId: id),
              );
            },
          ),
        ],
      ),

      // ============================================
      // SETTINGS
      // ============================================
      GoRoute(
        path: RoutePaths.settings,
        builder: (context, state) => const SettingsView(showMainNav: true),
      ),
      GoRoute(
        path: RoutePaths.privacyPolicy,
        builder: (context, state) =>
            const NeoFormTheme(child: PrivacyPolicyView()),
      ),
      GoRoute(
        path: RoutePaths.termsOfUse,
        builder: (context, state) =>
            const NeoFormTheme(child: TermsOfUseView()),
      ),
      GoRoute(
        path: RoutePaths.deleteAccount,
        builder: (context, state) =>
            const NeoFormTheme(child: DeleteAccountView()),
      ),
      GoRoute(
        path: RoutePaths.passwordSettings,
        builder: (context, state) => const PasswordSettingsView(),
      ),

      // ============================================
      // ADMIN DASHBOARD
      // ============================================
      GoRoute(
        path: RoutePaths.adminUnlock,
        builder: (context, state) =>
            AdminUnlockView(redirectTo: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: RoutePaths.adminPinSetup,
        builder: (context, state) =>
            AdminPinSetupView(redirectTo: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: RoutePaths.adminDashboard,
        redirect: (context, state) => RoutePaths.home,
      ),
      GoRoute(
        path: RoutePaths.adminMentors,
        redirect: (context, state) => RoutePaths.hqMentors,
      ),
      GoRoute(
        path: RoutePaths.adminMentorDetail,
        redirect: (context, state) =>
            RoutePaths.teamMentorPath(state.pathParameters['mentorId']!),
      ),
      GoRoute(
        path: RoutePaths.adminReports,
        redirect: (context, state) => RoutePaths.sectorReportsPath(
          mentorId: state.uri.queryParameters['mentorId'],
        ),
      ),
      GoRoute(
        path: RoutePaths.adminReportDetail,
        redirect: (context, state) =>
            RoutePaths.reviewReportPath(state.pathParameters['reportId']!),
      ),
      GoRoute(
        path: RoutePaths.adminMentees,
        redirect: (context, state) => RoutePaths.hqMentees,
      ),
      GoRoute(
        path: RoutePaths.adminRisks,
        redirect: (context, state) => RoutePaths.hqRisks,
      ),
      GoRoute(
        path: RoutePaths.adminSessions,
        redirect: (context, state) => RoutePaths.hqSessions,
      ),
      GoRoute(
        path: RoutePaths.adminAnalytics,
        redirect: (context, state) => RoutePaths.hqSessions,
      ),
      GoRoute(
        path: RoutePaths.adminProxyReport,
        redirect: (context, state) => RoutePaths.sectorReports,
      ),
      GoRoute(
        path: RoutePaths.adminUsers,
        redirect: (context, state) {
          final city = state.uri.queryParameters['city']?.trim();
          return city == null || city.isEmpty
              ? RoutePaths.hqUsers
              : '${RoutePaths.hqUsers}?city=${Uri.encodeComponent(city)}';
        },
      ),
      GoRoute(
        path: RoutePaths.adminCertificates,
        redirect: (context, state) => RoutePaths.hqCertificates,
      ),
      GoRoute(
        path: RoutePaths.hqRisks,
        builder: (context, state) => const HqRisksView(),
      ),
      GoRoute(
        path: RoutePaths.hqQuotes,
        builder: (context, state) => const HqQuotesView(),
      ),
      GoRoute(
        path: RoutePaths.hqUsers,
        builder: (context, state) {
          final city = state.uri.queryParameters['city']?.trim();
          return HqUsersView(
            initialCity: city != null && city.isNotEmpty ? city : null,
          );
        },
      ),
      GoRoute(
        path: '/hq/imports',
        builder: (context, state) => const HqImportsView(),
      ),
      GoRoute(
        path: RoutePaths.hqMenteeImports,
        builder: (context, state) => const HqImportsView(menteeMode: true),
      ),
      GoRoute(
        path: RoutePaths.hqMentees,
        builder: (context, state) => const HqMenteesView(),
      ),
      GoRoute(
        path: RoutePaths.hqMentors,
        builder: (context, state) => const HqMentorsView(),
      ),
      GoRoute(
        path: RoutePaths.hqCertificates,
        builder: (context, state) => const HqCertificatesView(),
      ),
      GoRoute(
        path: RoutePaths.hqSessions,
        builder: (context, state) => const HqSessionsView(),
      ),
      GoRoute(
        path: RoutePaths.adminCourses,
        builder: (context, state) => const HqCoursesView(),
        routes: [
          GoRoute(
            path: 'create',
            builder: (context, state) =>
                const NeoFormTheme(child: AdminCourseCreateScreen()),
          ),
          GoRoute(
            path: ':courseId',
            builder: (context, state) => NeoFormTheme(
              child: AdminCoursePreviewScreen(
                courseId: state.pathParameters['courseId']!,
                startInEditMode: state.uri.queryParameters['edit'] == 'true',
              ),
            ),
            routes: [
              GoRoute(
                path: 'sections/:sectionId',
                redirect: (context, state) {
                  final sectionId = state.pathParameters['sectionId'];
                  final courseId = state.pathParameters['courseId']!;
                  if (sectionId != null && sectionId != 'new') {
                    return RoutePaths.adminCourseDetailPath(courseId);
                  }
                  return null;
                },
                builder: (context, state) => NeoFormTheme(
                  child: AdminSectionPreviewScreen(
                    courseId: state.pathParameters['courseId']!,
                    sectionId: state.pathParameters['sectionId']!,
                  ),
                ),
              ),
              GoRoute(
                path: 'modules/:moduleId',
                builder: (context, state) => NeoFormTheme(
                  child: AdminModulePreviewScreen(
                    courseId: state.pathParameters['courseId']!,
                    moduleId: state.pathParameters['moduleId']!,
                    sectionId: state.uri.queryParameters['section'] ?? '',
                  ),
                ),
              ),
              GoRoute(
                path: 'quiz',
                builder: (context, state) => NeoFormTheme(
                  child: AdminQuizPreviewScreen(
                    courseId: state.pathParameters['courseId']!,
                    sectionId: state.uri.queryParameters['section'],
                  ),
                ),
              ),
              GoRoute(
                path: 'final-quiz',
                builder: (context, state) => NeoFormTheme(
                  child: AdminQuizPreviewScreen(
                    courseId: state.pathParameters['courseId']!,
                    isFinal: true,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.adminCourseEditor,
        redirect: (context, state) {
          final courseId = state.uri.queryParameters['courseId'];
          if (state.uri.queryParameters['new'] == '1') {
            return RoutePaths.adminCourseCreate;
          }
          if (courseId != null && courseId.isNotEmpty) {
            return RoutePaths.adminCourseDetailPath(courseId);
          }
          return RoutePaths.adminCourses;
        },
      ),

      // ============================================
      // PROFILE
      // ============================================
      GoRoute(
        path: RoutePaths.editProfile,
        builder: (context, state) =>
            const NeoFormTheme(child: EditProfileView()),
      ),
    ],

    // 404 page
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'Route "${state.uri}" not found',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});
