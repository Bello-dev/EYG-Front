/// MentorHer Route Names
///
/// Centralized route name constants for navigation.
abstract class AppRoutes {
  // ============================================
  // INITIAL ROUTES
  // ============================================

  static const String splash = '/';
  static const String onboarding = '/onboarding';

  // ============================================
  // AUTH ROUTES
  // ============================================

  static const String login = '/login';
  static const String register = '/register'; // Alias for Phone Entry
  static const String verifyPhone = '/verify-phone';
  static const String verifyEmail = '/verify-email';
  static const String additionalDetails = '/additional-details';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';

  // ============================================
  // MAIN ROUTES
  // ============================================

  static const String home = '/home';
  static const String dashboard = '/dashboard';

  // ============================================
  // TRAINING ROUTES
  // ============================================

  static const String training = '/training';
  static const String allModules = '/training/modules';
  static const String moduleDetail = '/training/module/:id';
  static const String lessonPlayer = '/training/lesson/:id';
  static const String mentees = '/mentees';

  // ============================================
  // MENTORSHIP ROUTES
  // ============================================

  static const String mentorList = '/mentors';
  static const String mentorDetail = '/mentor/:id';
  static const String mentorSearch = '/mentors/search';
  static const String session = '/session/:id';
  static const String sessionHistory = '/sessions/history';
  static const String bookSession = '/session/book/:mentorId';

  // ============================================
  // PROFILE ROUTES
  // ============================================

  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String viewProfile = '/profile/:id';

  // ============================================
  // RESOURCES ROUTES
  // ============================================

  static const String resources = '/resources';
  static const String resourceDetail = '/resource/:id';
  static const String resourceCategory = '/resources/category/:categoryId';

  // ============================================
  // GOALS ROUTES
  // ============================================

  static const String goals = '/goals';
  static const String goalDetail = '/goal/:id';
  static const String createGoal = '/goals/create';
  static const String editGoal = '/goal/:id/edit';

  // ============================================
  // CHAT ROUTES
  // ============================================

  static const String chatList = '/chats';
  static const String chat = '/chat/:conversationId';

  // ============================================
  // NOTIFICATIONS ROUTES
  // ============================================

  static const String notifications = '/notifications';

  // ============================================
  // SETTINGS ROUTES
  // ============================================

  static const String settings = '/settings';
  static const String settingsAccount = '/settings/account';
  static const String settingsNotifications = '/settings/notifications';
  static const String settingsPrivacy = '/settings/privacy';
  static const String settingsHelp = '/settings/help';
  static const String settingsAbout = '/settings/about';

  // ── Settings sub-routes ──
  static const String profileSetup = '/settings/profile-setup';
  static const String certificationDetails = '/settings/certification-details';
  static const String editName = '/settings/edit-name';
  static const String editPhone = '/settings/edit-phone';
  static const String editEmail = '/settings/edit-email';
  static const String editLocation = '/settings/edit-location';
  static const String changePassword = '/settings/change-password';
  static const String helpCenter = '/settings/help-center';
  static const String contactUs = '/settings/contact-us';

  // ============================================
  // HELPER METHODS
  // ============================================

  /// Generate mentor detail route with ID
  static String mentorDetailPath(String mentorId) => '/mentor/$mentorId';

  /// Generate session route with ID
  static String sessionPath(String sessionId) => '/session/$sessionId';

  /// Generate book session route with mentor ID
  static String bookSessionPath(String mentorId) => '/session/book/$mentorId';

  /// Generate profile view route with ID
  static String viewProfilePath(String userId) => '/profile/$userId';

  /// Generate resource detail route with ID
  static String resourceDetailPath(String resourceId) =>
      '/resource/$resourceId';

  /// Generate resource category route with ID
  static String resourceCategoryPath(String categoryId) =>
      '/resources/category/$categoryId';

  /// Generate goal detail route with ID
  static String goalDetailPath(String goalId) => '/goal/$goalId';

  /// Generate edit goal route with ID
  static String editGoalPath(String goalId) => '/goal/$goalId/edit';

  /// Generate chat route with conversation ID
  static String chatPath(String conversationId) => '/chat/$conversationId';
}
