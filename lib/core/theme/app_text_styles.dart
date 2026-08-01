import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mentor_her/core/theme/app_colors.dart';

/// MentorHer Typography System
///
/// Defines all text styles used throughout the app.
/// Based on Material Design typography scale with MentorHer customizations.
abstract class AppTextStyles {
  static TextStyle _headlineBase() => GoogleFonts.fraunces(
    textStyle: const TextStyle(color: AppColors.textPrimary, height: 1.12),
  );

  static TextStyle _bodyBase() => GoogleFonts.atkinsonHyperlegible(
    textStyle: const TextStyle(color: AppColors.textPrimary, height: 1.45),
  );

  // ============================================
  // DISPLAY STYLES
  // ============================================

  /// Display Large - Hero text, splash screens
  static TextStyle displayLarge = _headlineBase().copyWith(
    fontSize: 52,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
  );

  /// Display Medium - Section headers
  static TextStyle displayMedium = _headlineBase().copyWith(
    fontSize: 40,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  /// Display Small - Page titles
  static TextStyle displaySmall = _headlineBase().copyWith(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  // ============================================
  // HEADLINE STYLES
  // ============================================

  /// Headline Large - Main headings
  static TextStyle headlineLarge = _headlineBase().copyWith(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.45,
  );

  /// Headline Medium - Sub headings
  static TextStyle headlineMedium = _headlineBase().copyWith(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.35,
  );

  /// Headline Small - Card titles
  static TextStyle headlineSmall = _headlineBase().copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
  );

  // ============================================
  // TITLE STYLES
  // ============================================

  /// Title Large - App bar titles
  static TextStyle titleLarge = _headlineBase().copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  /// Title Medium - List item titles
  static TextStyle titleMedium = _bodyBase().copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    height: 1.35,
  );

  /// Title Small - Small titles, tabs
  static TextStyle titleSmall = _bodyBase().copyWith(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.25,
    height: 1.2,
  );

  // ============================================
  // BODY STYLES
  // ============================================

  /// Body Large - Primary body text
  static TextStyle bodyLarge = _bodyBase().copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
  );

  /// Body Medium - Secondary body text
  static TextStyle bodyMedium = _bodyBase().copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.15,
  );

  /// Body Small - Captions, hints
  static TextStyle bodySmall = _bodyBase().copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
    height: 1.25,
  );

  // ============================================
  // LABEL STYLES
  // ============================================

  /// Label Large - Buttons, prominent labels
  static TextStyle labelLarge = _bodyBase().copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
    height: 1.15,
  );

  /// Label Medium - Navigation labels
  static TextStyle labelMedium = _bodyBase().copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.35,
    height: 1.1,
  );

  /// Label Small - Small labels, badges
  static TextStyle labelSmall = _bodyBase().copyWith(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.35,
    height: 1.1,
  );

  // ============================================
  // CUSTOM STYLES
  // ============================================

  /// Button text style
  static TextStyle button = _bodyBase().copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.35,
    height: 1.1,
    color: AppColors.white,
  );

  /// Link text style
  static TextStyle link = _bodyBase().copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    height: 1.15,
    decoration: TextDecoration.underline,
  );

  /// Quote text style
  static TextStyle quote = _headlineBase().copyWith(
    fontSize: 16,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
  );

  /// Error text style
  static TextStyle error = _bodyBase().copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    height: 1.15,
  );
}
