import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/platform/ios_webkit.dart';
import 'package:omundu/core/theme/app_colors.dart';
import 'package:omundu/features/home/models/info_item.dart';

/// Info Card Widget
///
/// Displays informational content with an icon and decorative background
class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.info});
  final InfoItem info;

  @override
  Widget build(BuildContext context) {
    final lite = isIosWebKitBrowser;
    return Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(
      horizontal: context.pageHorizontalPadding,
      vertical: context.responsiveValue(compact: 18.0, medium: 22.0),
    ),
    decoration: BoxDecoration(
      color: lite ? AppColors.surface : null,
      gradient: lite
          ? null
          : LinearGradient(
              colors: [
                AppColors.surface,
                AppColors.primaryLight.withValues(alpha: 0.46),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
      border: Border.symmetric(
        horizontal: BorderSide(
          color: AppColors.primary.withValues(alpha: 0.07),
        ),
      ),
    ),
    child: Stack(
      children: [
        if (!lite)
        Positioned(
          right: -20,
          bottom: -20,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.equality.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
          ),
        ),

        // Content
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon and Title
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(info.icon, color: AppColors.primary, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr(info.title),
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Content
            Text(
              tr(info.content),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.textPrimary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ],
    ),
    );
  }
}
