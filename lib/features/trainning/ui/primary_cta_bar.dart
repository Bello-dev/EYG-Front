import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import 'training_tokens.dart';

class PrimaryCTABar extends StatelessWidget {
  const PrimaryCTABar({
    super.key,
    required this.label,
    required this.onPressed,
    this.enabled = true,
    this.leading,
    this.trailing,
    this.backgroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool enabled;
  final Widget? leading;
  final Widget? trailing;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.primaryDeep;
    final fg = AppColors.white.withValues(alpha: enabled ? 0.96 : 0.55);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: bg,
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 10)],
            Expanded(
              child: FilledButton(
                onPressed: enabled ? onPressed : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      TrainingTokens.radiusCard,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelLarge.copyWith(color: fg),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 10),
                      trailing!,
                    ] else ...[
                      const SizedBox(width: 10),
                      Icon(Icons.arrow_forward_rounded, size: 18, color: fg),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
