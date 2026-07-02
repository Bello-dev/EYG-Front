import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import 'training_tokens.dart';

class ProgressPill extends StatelessWidget {
  const ProgressPill({
    super.key,
    required this.label,
    this.icon,
    this.tone = ProgressPillTone.neutral,
  });

  final String label;
  final IconData? icon;
  final ProgressPillTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (tone) {
      ProgressPillTone.neutral => (
          AppColors.white.withValues(alpha: 0.10),
          AppColors.white.withValues(alpha: 0.92),
          AppColors.white.withValues(alpha: 0.16),
        ),
      ProgressPillTone.success => (
          AppColors.impact.withValues(alpha: 0.14),
          AppColors.white,
          AppColors.impact.withValues(alpha: 0.35),
        ),
      ProgressPillTone.warning => (
          AppColors.equality.withValues(alpha: 0.16),
          AppColors.white,
          AppColors.equality.withValues(alpha: 0.35),
        ),
      ProgressPillTone.danger => (
          AppColors.empowerment.withValues(alpha: 0.14),
          AppColors.white,
          AppColors.empowerment.withValues(alpha: 0.35),
        ),
    };

    final screenW = MediaQuery.sizeOf(context).width;
    final textMaxW = screenW < 380 ? 160.0 : 220.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(TrainingTokens.radiusPill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 6),
          ],
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: textMaxW),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: AppTextStyles.labelMedium.copyWith(
                color: fg,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum ProgressPillTone { neutral, success, warning, danger }

