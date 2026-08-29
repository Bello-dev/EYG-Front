/// Omundu asset paths.
abstract class AssetPaths {
  // ============================================
  // BASE PATHS
  // ============================================

  static const String _images = 'assets/images';
  static const String _icons = 'assets/icons';
  static const String _animations = 'assets/animations';

  // ============================================
  // LOGO & BRANDING
  // ============================================

  static const String logoFull = '$_images/omundu_logo_horizontal.svg';
  static const String logoIcon = '$_images/omundu_logo_mark.svg';
  static const String logoWhite = '$_images/omundu_logo_horizontal.svg';
  static const String logoText = '$_images/omundu_logo_horizontal.svg';

  // ============================================
  // ONBOARDING IMAGES
  // ============================================

  static const String onboarding1 = '$_images/onboarding/onboarding_1.png';
  static const String onboarding2 = '$_images/onboarding/onboarding_2.png';
  static const String onboarding3 = '$_images/onboarding/onboarding_3.png';

  // ============================================
  // PLACEHOLDERS
  // ============================================

  static const String avatarPlaceholder = '$_images/placeholders/avatar.png';
  static const String imagePlaceholder = '$_images/placeholders/image.png';
  static const String mentorPlaceholder = '$_images/placeholders/mentor.png';

  // ============================================
  // ILLUSTRATIONS
  // ============================================

  static const String emptyState = '$_images/illustrations/empty_state.png';
  static const String errorState = '$_images/illustrations/error_state.png';
  static const String successState = '$_images/illustrations/success_state.png';
  static const String noConnection = '$_images/illustrations/no_connection.png';
  static const String welcome = '$_images/illustrations/welcome.png';

  // ============================================
  // ICONS (Custom SVG/PNG icons if needed)
  // ============================================

  static const String iconMentor = '$_icons/mentor.svg';
  static const String iconStudent = '$_icons/student.svg';
  static const String iconGoal = '$_icons/goal.svg';
  static const String iconLeadership = '$_icons/leadership.svg';
  static const String iconAcademic = '$_icons/academic.svg';

  // ============================================
  // ANIMATIONS (Lottie files)
  // ============================================

  static const String loadingAnimation = '$_animations/loading.json';
  static const String successAnimation = '$_animations/success.json';
  static const String errorAnimation = '$_animations/error.json';
  static const String emptyAnimation = '$_animations/empty.json';
  static const String confettiAnimation = '$_animations/confetti.json';
}
