import 'package:flutter/material.dart';

/// MentorHer Brand Colors
///
/// Based on the Figma design system for MentorHer/EducatedYoungGirl's.
/// Each brand color represents a core value:
/// - Integrity: Trust and authenticity
/// - Equality: Fairness and equal opportunity
/// - Empowerment: Strength and capability
/// - Impact: Making a difference
abstract class AppColors {
  // ============================================
  // BRAND COLORS (From Figma Design System)
  // ============================================

  /// Integrity - Cerulean Blue
  /// Represents trust, honesty, and authenticity
  static const Color integrity = Color(0xFF29ABE2);
  static const Color integrityLight = Color(0xFF6BD4FF);
  static const Color integrityDark = Color(0xFF0077A9);

  /// Equality - Gold/Yellow
  /// Represents fairness and equal opportunity
  static const Color equality = Color(0xFFF7B500);
  static const Color equalityLight = Color(0xFFFFE54C);
  static const Color equalityDark = Color(0xFFC28500);

  /// Empowerment - Red
  /// Represents strength and capability
  static const Color empowerment = Color(0xFFE53935);
  static const Color empowermentLight = Color(0xFFFF6F60);
  static const Color empowermentDark = Color(0xFFAB000D);

  /// Impact - Green
  /// Represents making a difference
  static const Color impact = Color(0xFF4CAF50);
  static const Color impactLight = Color(0xFF80E27E);
  static const Color impactDark = Color(0xFF087F23);

  /// Brown - Secondary brand color
  static const Color brown = Color(0xFF8D6E63);
  static const Color brownLight = Color(0xFFBE9C91);
  static const Color brownDark = Color(0xFF5F4339);

  // ============================================
  // PRIMARY COLOR (App Primary = Cerulean/Integrity)
  // ============================================

  /// Primary color used throughout the app (Cerulean)
  static const Color primary = Color(0xFF15AAE5);
  static const Color primaryLight = Color(0xFFE8F7FD);
  static const Color primaryDark = Color(0xFF0B5F82);
  static const Color primaryDeep = Color(0xFF0E171B);

  // ============================================
  // NEUTRAL COLORS (From Figma)
  // ============================================

  /// Orange
  static const Color orange = Color(0xFFFF5722);
  static const Color orangeLight = Color(0xFFFF8A50);
  static const Color orangeDark = Color(0xFFC41C00);

  /// Blue (Dark Navy)
  static const Color blue = Color(0xFF0D47A1);
  static const Color blueLight = Color(0xFF5472D3);
  static const Color blueDark = Color(0xFF002171);

  /// Purple
  static const Color purple = Color(0xFF7B1FA2);
  static const Color purpleLight = Color(0xFFAE52D4);
  static const Color purpleDark = Color(0xFF4A0072);

  // ============================================
  // GRAYSCALE
  // ============================================

  static const Color black = Color(0xFF000000);
  static const Color black87 = Color(0xDD000000);
  static const Color black54 = Color(0x8A000000);
  static const Color black38 = Color(0x61000000);
  static const Color black12 = Color(0x1F000000);

  static const Color grey900 = Color(0xFF212121);
  static const Color grey800 = Color(0xFF424242);
  static const Color grey700 = Color(0xFF616161);
  static const Color grey600 = Color(0xFF757575);
  static const Color grey500 = Color(0xFF9E9E9E);
  static const Color grey400 = Color(0xFFBDBDBD);
  static const Color grey300 = Color(0xFFE0E0E0);
  static const Color grey200 = Color(0xFFEEEEEE);
  static const Color grey100 = Color(0xFFF5F5F5);
  static const Color grey50 = Color(0xFFFAFAFA);

  static const Color white = Color(0xFFFFFFFF);

  // ============================================
  // SEMANTIC COLORS
  // ============================================

  /// Success states (using Impact green)
  static const Color success = Color(0xFF4CAF50);
  static const Color successLight = Color(0xFFC8E6C9);

  /// Error states (using Empowerment red)
  static const Color error = Color(0xFFE53935);
  static const Color errorLight = Color(0xFFFFCDD2);

  /// Warning states
  static const Color warning = Color(0xFFFFA000);
  static const Color warningLight = Color(0xFFFFECB3);

  /// Info states (using Integrity cerulean)
  static const Color info = Color(0xFF29ABE2);
  static const Color infoLight = Color(0xFFB3E5FC);

  // ============================================
  // BACKGROUND & SURFACE COLORS
  // ============================================

  /// Light theme backgrounds
  static const Color background = Color(0xFFF8FBFC);
  static const Color backgroundWarm = Color(0xFFFFFBF1);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFFFFFFF);
  static const Color surfaceTint = Color(0xFFEFF8FC);
  static const Color surfaceVariant = Color(0xFFF3F6F7);

  /// Dark theme backgrounds
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surfaceDark = Color(0xFF1E1E1E);
  static const Color surfaceVariantDark = Color(0xFF2C2C2C);

  // ============================================
  // TEXT COLORS
  // ============================================

  /// Light theme text
  static const Color textPrimary = Color(0xFF0E171B);
  static const Color textSecondary = Color(0xFF5B6A70);
  static const Color textHint = Color(0xFF98A6AC);
  static const Color textDisabled = Color(0xFF9E9E9E);

  /// Dark theme text
  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFFB0B0B0);
  static const Color textHintDark = Color(0xFF757575);
  static const Color textDisabledDark = Color(0xFF616161);

  // ============================================
  // UI ELEMENT COLORS
  // ============================================

  static const Color divider = Color(0xFFE0E0E0);
  static const Color dividerDark = Color(0xFF424242);
  static const Color shadow = Color(0x1A000000);
  static const Color softShadow = Color(0x1415AAE5);
  static const Color overlay = Color(0x80000000);
  static const Color transparent = Colors.transparent;

  // ============================================
  // INPUT FIELD COLORS
  // ============================================

  /// Light grey background for input fields (from Figma)
  static const Color inputBackground = Color(0xFFF5F5F5);
  static const Color inputBorder = Color(0xFFE0E0E0);
  static const Color inputFocusBorder = Color(0xFF29ABE2);

  // ============================================
  // BUTTON COLORS
  // ============================================

  /// Primary button (Cerulean)
  static const Color buttonPrimary = Color(0xFF29ABE2);
  static const Color buttonPrimaryText = Color(0xFFFFFFFF);

  /// Secondary button
  static const Color buttonSecondary = Color(0xFFF5F5F5);
  static const Color buttonSecondaryText = Color(0xFF212121);
}
