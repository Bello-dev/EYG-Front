import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import 'training_tokens.dart';

class LockedOverlay extends StatelessWidget {
  const LockedOverlay({
    super.key,
    required this.reason,
    this.compact = false,
  });

  final String reason;
  final bool compact;

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.primaryDeep.withValues(
              alpha: compact ? 0.55 : 0.42,
            ),
            borderRadius: BorderRadius.circular(TrainingTokens.radiusCard),
          ),
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: compact ? 10 : 12,
              ),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(TrainingTokens.radiusCard),
                border: Border.all(
                  color: AppColors.white.withValues(alpha: 0.16),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    color: AppColors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      reason,
                      maxLines: compact ? 2 : 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.white.withValues(alpha: 0.92),
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

