import 'package:flutter/material.dart';

/// Omundu brand colors from the logo guidelines.
///
/// Primary: blue (trust, reliability, professionalism)
/// Secondary: orange (warmth, optimism, action)
abstract class AppColors {
  // ============================================
  // BRAND COLORS
  // ============================================

  /// Integrity — Omundu blue
  static const Color integrity = Color(0xFF1758A6);
  static const Color integrityLight = Color(0xFF387CC5);
  static const Color integrityDark = Color(0xFF073D77);

  /// Equality — brand yellow
  static const Color equality = Color(0xFFFFB804);
  static const Color equalityLight = Color(0xFFFFD56A);
  static const Color equalityDark = Color(0xFFC48A00);

  /// Empowerment — brand orange-dark (action / emphasis)
  static const Color empowerment = Color(0xFFD54418);
  static const Color empowermentLight = Color(0xFFF07141);
  static const Color empowermentDark = Color(0xFFB33612);

  /// Impact — brand green
  static const Color impact = Color(0xFF259F4A);
  static const Color impactLight = Color(0xFF5CBC74);
  static const Color impactDark = Color(0xFF1A7A36);

  /// Brown - Secondary brand color
  static const Color brown = Color(0xFF8D6E63);
  static const Color brownLight = Color(0xFFBE9C91);
  static const Color brownDark = Color(0xFF5F4339);

  // ============================================
  // PRIMARY COLOR (Omundu blue)
  // ============================================

  static const Color primary = Color(0xFF1758A6);
  static const Color primaryLight = Color(0xFFD3E5F7);
  static const Color primaryDark = Color(0xFF073D77);
  static const Color primaryDeep = Color(0xFF073D77);

  // ============================================
  // NEUTRAL COLORS
  // ============================================

  static const Color orange = Color(0xFFEC5B27);
  static const Color orangeLight = Color(0xFFF07141);
  static const Color orangeDark = Color(0xFFD54418);

  static const Color blue = Color(0xFF073D77);
  static const Color blueLight = Color(0xFF9BC2EB);
  static const Color blueDark = Color(0xFF052A52);

  static const Color purple = Color(0xFF6345B3);
  static const Color purpleLight = Color(0xFF8B72C9);
  static const Color purpleDark = Color(0xFF4A328A);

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

  static const Color success = Color(0xFF259F4A);
  static const Color successLight = Color(0xFFC8E6C9);

  static const Color error = Color(0xFFE53935);
  static const Color errorLight = Color(0xFFFFCDD2);

  static const Color warning = Color(0xFFFFB804);
  static const Color warningLight = Color(0xFFFFECB3);

  static const Color info = Color(0xFF387CC5);
  static const Color infoLight = Color(0xFFD3E5F7);

  // ============================================
  // BACKGROUND & SURFACE COLORS
  // ============================================

  static const Color background = Color(0xFFF7FBFE);
  static const Color backgroundWarm = Color(0xFFFFF6F1);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFFFFFFF);
  static const Color surfaceTint = Color(0xFFD3E5F7);
  static const Color surfaceVariant = Color(0xFFF3F6F9);

  static const Color backgroundDark = Color(0xFF121212);
  static const Color surfaceDark = Color(0xFF1E1E1E);
  static const Color surfaceVariantDark = Color(0xFF2C2C2C);

  // ============================================
  // TEXT COLORS
  // ============================================

  static const Color textPrimary = Color(0xFF0A2540);
  static const Color textSecondary = Color(0xFF5B6A70);
  static const Color textHint = Color(0xFF98A6AC);
  static const Color textDisabled = Color(0xFF9E9E9E);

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
  static const Color softShadow = Color(0x141758A6);
  static const Color overlay = Color(0x80000000);
  static const Color transparent = Colors.transparent;

  // ============================================
  // INPUT FIELD COLORS
  // ============================================

  static const Color inputBackground = Color(0xFFF5F5F5);
  static const Color inputBorder = Color(0xFFE0E0E0);
  static const Color inputFocusBorder = Color(0xFF1758A6);

  // ============================================
  // BUTTON COLORS
  // ============================================

  static const Color buttonPrimary = Color(0xFF1758A6);
  static const Color buttonPrimaryText = Color(0xFFFFFFFF);

  static const Color buttonSecondary = Color(0xFFF5F5F5);
  static const Color buttonSecondaryText = Color(0xFF212121);
}
