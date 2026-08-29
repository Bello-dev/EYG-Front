import 'package:flutter/material.dart';
import 'package:omundu/core/theme/app_colors.dart';

/// Omundu typography: Outfit for headlines, Inter for body.
abstract class AppTextStyles {
  static const TextStyle _headlineBase = TextStyle(
    fontFamily: 'Outfit',
    color: AppColors.textPrimary,
    height: 1.12,
  );

  static const TextStyle _bodyBase = TextStyle(
    fontFamily: 'Inter',
    color: AppColors.textPrimary,
    height: 1.45,
  );

  // ============================================
  // DISPLAY STYLES
  // ============================================

  static TextStyle displayLarge = _headlineBase.copyWith(
    fontSize: 52,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
  );

  static TextStyle displayMedium = _headlineBase.copyWith(
    fontSize: 40,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  static TextStyle displaySmall = _headlineBase.copyWith(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  // ============================================
  // HEADLINE STYLES
  // ============================================

  static TextStyle headlineLarge = _headlineBase.copyWith(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.45,
  );

  static TextStyle headlineMedium = _headlineBase.copyWith(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.35,
  );

  static TextStyle headlineSmall = _headlineBase.copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
  );

  // ============================================
  // TITLE STYLES
  // ============================================

  static TextStyle titleLarge = _headlineBase.copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  static TextStyle titleMedium = _bodyBase.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    height: 1.35,
  );

  static TextStyle titleSmall = _bodyBase.copyWith(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.25,
    height: 1.2,
  );

  // ============================================
  // BODY STYLES
  // ============================================

  static TextStyle bodyLarge = _bodyBase.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
  );

  static TextStyle bodyMedium = _bodyBase.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.15,
  );

  static TextStyle bodySmall = _bodyBase.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
    height: 1.25,
  );

  // ============================================
  // LABEL STYLES
  // ============================================

  static TextStyle labelLarge = _bodyBase.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
    height: 1.15,
  );

  static TextStyle labelMedium = _bodyBase.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.35,
    height: 1.1,
  );

  static TextStyle labelSmall = _bodyBase.copyWith(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.35,
    height: 1.1,
  );

  // ============================================
  // CUSTOM STYLES
  // ============================================

  static TextStyle button = _bodyBase.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.35,
    height: 1.1,
    color: AppColors.white,
  );

  static TextStyle link = _bodyBase.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    height: 1.15,
    decoration: TextDecoration.underline,
  );

  static TextStyle quote = _headlineBase.copyWith(
    fontSize: 16,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
  );

  static TextStyle error = _bodyBase.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    height: 1.15,
  );
}
