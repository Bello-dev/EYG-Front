import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';

class FeaturedCertificationCourseCard extends StatelessWidget {
  const FeaturedCertificationCourseCard({
    super.key,
    required this.title,
    required this.description,
    required this.moduleCount,
    required this.sectionCount,
    required this.minGlobalProgress,
    required this.onTap,
  });

  final String title;
  final String description;
  final int moduleCount;
  final int sectionCount;
  final int minGlobalProgress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 1),
            padding: EdgeInsets.symmetric(
              horizontal: context.pageHorizontalPadding,
              vertical: 22,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.equality.withValues(alpha: 0.16),
                  AppColors.backgroundWarm,
                  AppColors.surface,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: const [0, 0.42, 1],
              ),
              border: Border.symmetric(
                horizontal: BorderSide(
                  color: AppColors.equality.withValues(alpha: 0.24),
                ),
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  right: -6,
                  top: -18,
                  child: Icon(
                    Icons.workspace_premium_rounded,
                    size: 104,
                    color: AppColors.equality.withValues(alpha: 0.10),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.equality.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.equality.withValues(alpha: 0.38),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.workspace_premium_rounded,
                            color: AppColors.equalityDark,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            tr('training.certification_path'),
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: AppColors.equalityDark,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w900,
                                height: 1.08,
                              ),
                    ),
                    if (description.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.35,
                            ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        CourseCatalogMetaPill(
                          icon: Icons.view_module_outlined,
                          label: tr(
                            'training.modules_count',
                            namedArgs: {'count': '$moduleCount'},
                          ),
                        ),
                        CourseCatalogMetaPill(
                          icon: Icons.layers_outlined,
                          label: tr(
                            'training.sections_count',
                            namedArgs: {'count': '$sectionCount'},
                          ),
                        ),
                        CourseCatalogMetaPill(
                          icon: Icons.lock_open_rounded,
                          label: tr(
                            'training.final_at',
                            namedArgs: {'percent': '$minGlobalProgress'},
                          ),
                          emphasized: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Text(
                          tr('courses.open_course'),
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: AppColors.equalityDark,
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.equalityDark,
                          size: 18,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

class CourseCatalogListCard extends StatelessWidget {
  const CourseCatalogListCard({
    super.key,
    required this.title,
    required this.description,
    required this.moduleCount,
    required this.sectionCount,
    required this.minGlobalProgress,
    required this.isCertification,
    required this.onTap,
  });

  final String title;
  final String description;
  final int moduleCount;
  final int sectionCount;
  final int minGlobalProgress;
  final bool isCertification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final compact = context.screenWidth < 380;
    final iconSize = compact ? 46.0 : 54.0;
    final arrowSize = compact ? 34.0 : 38.0;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 1),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.symmetric(
          horizontal: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.07),
          ),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.pageHorizontalPadding,
            vertical: compact ? 16 : 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: iconSize,
                    height: iconSize,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.18),
                          AppColors.equality.withValues(alpha: 0.18),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(compact ? 15 : 18),
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.primary,
                      size: compact ? 22 : 26,
                    ),
                  ),
                  SizedBox(width: compact ? 10 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.impact.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isCertification
                                ? tr('training.certification_path')
                                : tr('courses.open_course'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.impactDark,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          title,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w900,
                                    height: 1.25,
                                    fontSize: compact ? 15 : null,
                                  ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: arrowSize,
                    height: arrowSize,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.primary,
                      size: compact ? 17 : 19,
                    ),
                  ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  description,
                  maxLines: compact ? 3 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  CourseCatalogMetaPill(
                    icon: Icons.view_module_outlined,
                    label: tr(
                      'training.modules_count',
                      namedArgs: {'count': '$moduleCount'},
                    ),
                  ),
                  CourseCatalogMetaPill(
                    icon: Icons.layers_outlined,
                    label: tr(
                      'training.sections_count',
                      namedArgs: {'count': '$sectionCount'},
                    ),
                  ),
                  CourseCatalogMetaPill(
                    icon: Icons.lock_open_rounded,
                    label: tr(
                      'training.final_at',
                      namedArgs: {'percent': '$minGlobalProgress'},
                    ),
                    emphasized: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CourseCatalogMetaPill extends StatelessWidget {
  const CourseCatalogMetaPill({
    super.key,
    required this.icon,
    required this.label,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final textMaxW = screenW < 380 ? 170.0 : 240.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: emphasized
            ? AppColors.equality.withValues(alpha: 0.16)
            : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color:
                emphasized ? AppColors.equalityDark : AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: textMaxW),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: TextStyle(
                color: emphasized
                    ? AppColors.equalityDark
                    : AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
