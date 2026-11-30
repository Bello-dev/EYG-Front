/// Omundu app constants.
abstract class AppConstants {
  // ============================================
  // APP INFO
  // ============================================

  static const String appName = 'Omundu';
  static const String appVersion = String.fromEnvironment(
    'FLUTTER_BUILD_NAME',
    defaultValue: '2.0.1',
  );
  // Set only after creating the real app record in App Store Connect.
  static const String iosAppStoreId = String.fromEnvironment(
    'IOS_APP_STORE_ID',
  );
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=org.educateyounggirls.omundu';
  static const String appDescription =
      'Where mentorship meets your next step. Learn. Grow. Guide.';

  // ============================================
  // ANIMATION DURATIONS
  // ============================================

  static const Duration animationFast = Duration(milliseconds: 150);
  static const Duration animationNormal = Duration(milliseconds: 300);
  static const Duration animationSlow = Duration(milliseconds: 500);
  static const Duration splashDuration = Duration(seconds: 2);

  // ============================================
  // UI CONSTANTS
  // ============================================

  static const double paddingXS = 4.0;
  static const double paddingSM = 8.0;
  static const double paddingMD = 16.0;
  static const double paddingLG = 24.0;
  static const double paddingXL = 32.0;
  static const double paddingXXL = 48.0;

  static const double radiusSM = 4.0;
  static const double radiusMD = 8.0;
  static const double radiusLG = 12.0;
  static const double radiusXL = 16.0;
  static const double radiusCircular = 100.0;

  static const double iconSizeSM = 16.0;
  static const double iconSizeMD = 24.0;
  static const double iconSizeLG = 32.0;
  static const double iconSizeXL = 48.0;

  static const double elevationNone = 0.0;
  static const double elevationSM = 2.0;
  static const double elevationMD = 4.0;
  static const double elevationLG = 8.0;

  // ============================================
  // FORM VALIDATION
  // ============================================

  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;
  static const int minUsernameLength = 3;
  static const int maxUsernameLength = 30;
  static const int maxBioLength = 500;
  static const int maxGoalTitleLength = 100;
  static const int maxGoalDescriptionLength = 500;

  // ============================================
  // PAGINATION
  // ============================================

  static const int defaultPageSize = 20;
  static const int mentorListPageSize = 10;
  static const int chatMessagesPageSize = 50;
  static const int notificationsPageSize = 30;

  // ============================================
  // STORAGE KEYS
  // ============================================

  static const String keyOnboardingComplete = 'onboarding_complete';
  static const String keyThemeMode = 'theme_mode';
  static const String keyAccessToken = 'access_token';
  static const String keyRefreshToken = 'refresh_token';
  static const String keyUserId = 'user_id';
  static const String keyNotificationsEnabled = 'notifications_enabled';

  // ============================================
  // DATE FORMATS
  // ============================================

  static const String dateFormatShort = 'MMM d';
  static const String dateFormatMedium = 'MMM d, yyyy';
  static const String dateFormatLong = 'MMMM d, yyyy';
  static const String timeFormat = 'h:mm a';
  static const String dateTimeFormat = 'MMM d, yyyy h:mm a';
}
