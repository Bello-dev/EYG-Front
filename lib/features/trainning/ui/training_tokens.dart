import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

abstract class TrainingTokens {
  static const double radiusCard = 18;
  static const double radiusPill = 999;

  static const EdgeInsets pagePadding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );

  static const double hairline = 2;

  /// Carte 3D (`.card-neo`) : bordure 2px, rebord plein décalé de 4px.
  static BoxDecoration editorialCardDecoration({
    required Color backgroundColor,
    Color? borderColor,
  }) => BoxDecoration(
    color: backgroundColor,
    borderRadius: BorderRadius.circular(radiusCard),
    border: Border.all(color: borderColor ?? const Color(0xFFE5EAF2), width: 2),
    boxShadow: const [
      BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 4)),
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
