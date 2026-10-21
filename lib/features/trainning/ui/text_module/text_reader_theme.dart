import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../../../core/theme/app_colors.dart';

abstract class TextReaderTheme {
  static const double maxReadingWidth = 680;

  static MarkdownStyleSheet styleSheet(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;
    final surfaceVariant = isDark
        ? AppColors.surfaceVariantDark
        : AppColors.surfaceVariant;
    final primaryLight = isDark
        ? AppColors.primaryDark.withValues(alpha: 0.35)
        : AppColors.primaryLight;
    final tableFill = isDark
        ? AppColors.surfaceVariantDark
        : const Color(0xFFF8F2E7);

    final body = (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
      fontSize: 17,
      height: 1.75,
      letterSpacing: 0.15,
      color: textPrimary,
    );

    TextStyle heading({
      required double size,
      FontWeight weight = FontWeight.w800,
      double letterSpacing = -0.3,
    }) => (theme.textTheme.headlineSmall ?? theme.textTheme.titleLarge ?? body)
        .copyWith(
          fontSize: size,
          fontWeight: weight,
          height: 1.12,
          letterSpacing: letterSpacing,
          color: textPrimary,
        );

    return MarkdownStyleSheet(
      a: body.copyWith(
        color: AppColors.primary,
        fontWeight: FontWeight.w700,
        decoration: TextDecoration.underline,
      ),
      p: body,
      pPadding: const EdgeInsets.only(bottom: 20),
      code: body.copyWith(
        fontFamily: 'monospace',
        fontSize: 15,
        backgroundColor: surfaceVariant,
      ),
      h1: heading(size: 28),
      h1Padding: const EdgeInsets.only(top: 32, bottom: 12),
      h2: heading(size: 24),
      h2Padding: const EdgeInsets.only(top: 28, bottom: 12),
      h3: heading(size: 20),
      h3Padding: const EdgeInsets.only(top: 24, bottom: 10),
      h4: heading(size: 18, weight: FontWeight.w700, letterSpacing: -0.2),
      h4Padding: const EdgeInsets.only(top: 20, bottom: 8),
      h5: heading(size: 16, weight: FontWeight.w700, letterSpacing: -0.15),
      h5Padding: const EdgeInsets.only(top: 16, bottom: 8),
      h6: heading(size: 15, weight: FontWeight.w700, letterSpacing: -0.1),
      h6Padding: const EdgeInsets.only(top: 14, bottom: 6),
      em: body.copyWith(fontStyle: FontStyle.italic),
      strong: body.copyWith(fontWeight: FontWeight.w700),
      blockquote: body.copyWith(
        fontStyle: FontStyle.italic,
        fontWeight: FontWeight.w500,
        height: 1.65,
        color: textSecondary,
      ),
      blockquotePadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      blockquoteDecoration: BoxDecoration(
        color: primaryLight.withValues(alpha: isDark ? 0.55 : 0.65),
        border: const Border(
          left: BorderSide(color: AppColors.integrity, width: 3),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      blockSpacing: 12,
      listIndent: 24,
      listBullet: body.copyWith(
        color: AppColors.integrity,
        fontWeight: FontWeight.w700,
      ),
      listBulletPadding: const EdgeInsets.only(right: 8, bottom: 8),
      codeblockPadding: const EdgeInsets.all(16),
      codeblockDecoration: BoxDecoration(
        color: tableFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      tableHead: body.copyWith(fontWeight: FontWeight.w800, color: textPrimary),
      tableBody: body.copyWith(fontSize: 15, height: 1.55),
      tableBorder: TableBorder.all(
        color: AppColors.primary.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      tableCellsPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      tableCellsDecoration: BoxDecoration(color: tableFill),
      tablePadding: const EdgeInsets.only(bottom: 20),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.primary.withValues(alpha: 0.12)),
        ),
      ),
    );
  }
}
