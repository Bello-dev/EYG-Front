import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/features/home/models/locked_feature.dart';

/// Locked Feature Card Widget
///
/// Displays a locked feature with description and unlock condition
class LockedFeatureCard extends StatelessWidget {
  const LockedFeatureCard({super.key, required this.feature});
  final LockedFeature feature;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(
      horizontal: context.pageHorizontalPadding,
      vertical: context.responsiveValue(compact: 16.0, medium: 20.0),
    ),
    decoration: BoxDecoration(
      color: AppColors.surface.withValues(alpha: 0.94),
      border: Border.symmetric(
        horizontal: BorderSide(
          color: AppColors.empowerment.withValues(alpha: 0.1),
        ),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Lock Icon
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.empowerment.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Icon(feature.icon, color: AppColors.empowerment, size: 23),
        ),

        const SizedBox(width: 16),

        // Content
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width:
                        (context.screenWidth -
                                context.pageHorizontalPadding * 2 -
                                48 -
                                16)
                            .clamp(160.0, double.infinity),
                    child: Text(
                      tr(feature.title),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.empowerment.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      tr('home.locked'),
                      style: const TextStyle(
                        color: AppColors.empowermentDark,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Description
              Text(
                tr(feature.description),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.42,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
