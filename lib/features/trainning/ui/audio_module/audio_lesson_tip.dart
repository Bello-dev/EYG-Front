import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../training_tokens.dart';
import 'audio_lesson_player.dart';

/// Guidance shown below audio lesson players.
class AudioLessonTip extends StatelessWidget {
  const AudioLessonTip({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: TrainingTokens.editorialCardDecoration(
          backgroundColor: AppColors.surface,
          borderColor: AudioModuleTheme.accent.withValues(alpha: 0.14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AudioModuleTheme.accentLight.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AudioModuleTheme.accent.withValues(alpha: 0.22),
                ),
              ),
              child: const Icon(
                Icons.headphones_rounded,
                color: AudioModuleTheme.accentDeep,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('training.audio_lesson_tip.label'),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AudioModuleTheme.accentDeep,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('training.audio_lesson_tip.title'),
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('training.audio_lesson_tip.body'),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
