import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../model/training_models.dart';
import 'training_tokens.dart';

class ModuleRowV2 extends StatelessWidget {
  const ModuleRowV2({
    super.key,
    required this.module,
    required this.moduleTypeLabel,
    required this.isCompleted,
    required this.isInProgress,
    required this.onTap,
  });

  final ModuleModel module;
  final String Function(String type) moduleTypeLabel;
  final bool isCompleted;
  final bool isInProgress;
  final VoidCallback onTap;

  IconData _typeIcon() => switch (module.type) {
        'VIDEO_MP4' => Icons.play_circle_fill_rounded,
        'AUDIO_MP3' => Icons.graphic_eq_rounded,
        'PDF_DOC' => Icons.picture_as_pdf_rounded,
        _ => Icons.menu_book_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final statusColor = isCompleted
        ? AppColors.impact
        : isInProgress
        ? AppColors.equality
        : AppColors.primary.withValues(alpha: 0.55);

    final chipBg = isCompleted
        ? AppColors.impact.withValues(alpha: 0.10)
        : isInProgress
        ? AppColors.equality.withValues(alpha: 0.12)
        : AppColors.primary.withValues(alpha: 0.08);

    final statusLabel = isCompleted
        ? tr('training.module_status_completed')
        : isInProgress
        ? tr('training.module_status_in_progress')
        : null;

    final showStatus = statusLabel != null;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: chipBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: statusColor.withValues(alpha: 0.25),
                ),
              ),
              child: Icon(_typeIcon(), color: statusColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        moduleTypeLabel(module.type),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (showStatus)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: chipBg,
                            borderRadius:
                                BorderRadius.circular(TrainingTokens.radiusPill),
                            border: Border.all(
                              color: statusColor.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Text(
                            statusLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            softWrap: false,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary.withValues(alpha: 0.8),
            ),
          ],
        ),
      ),
    );
  }
}

