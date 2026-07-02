import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

abstract class TrainingTokens {
  static const double radiusCard = 26;
  static const double radiusPill = 999;

  static const EdgeInsets pagePadding =
      EdgeInsets.symmetric(horizontal: 16, vertical: 14);

  static const double hairline = 1;

  static BoxDecoration editorialCardDecoration({
    required Color backgroundColor,
    Color? borderColor,
  }) =>
      BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radiusCard),
        border: Border.all(
          color: borderColor ?? AppColors.primary.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      );

  static LinearGradient inkGradient({double intensity = 1}) => LinearGradient(
        colors: [
          AppColors.primaryDeep,
          Color.lerp(AppColors.primaryDeep, AppColors.blueDark, 0.45)!,
          Color.lerp(AppColors.primaryDeep, AppColors.primary, 0.10)!,
        ].map((c) => c.withValues(alpha: (0.92 * intensity).clamp(0, 1))).toList(),
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0, 0.52, 1],
      );

  static Color subtleInk(Color base, {double amount = 0.06}) =>
      Color.lerp(base, AppColors.primaryDeep, amount) ?? base;

  static double clamp01(num v) => math.max(0, math.min(1, v)).toDouble();
}

