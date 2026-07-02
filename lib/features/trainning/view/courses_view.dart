import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/layout/responsive.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../providers/training_provider.dart';

/// Courses View — lists all published courses from GET /training/courses/
class CoursesView extends ConsumerStatefulWidget {
  const CoursesView({super.key});

  @override
  ConsumerState<CoursesView> createState() => _CoursesViewState();
}

class _CoursesViewState extends ConsumerState<CoursesView> {
  _CoursesFilter _filter = _CoursesFilter.all;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(trainingProvider.notifier).loadCourses();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('courses.title')),
        backgroundColor: AppColors.background,
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.background,
              AppColors.surfaceTint,
              AppColors.backgroundWarm,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: _buildBody(state),
      ),
    );
  }

  Widget _buildBody(TrainingState state) {
    if (state.errorMessage != null && state.courses.isEmpty) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () => ref.read(trainingProvider.notifier).loadCourses(),
      );
    }

    if (state.isLoading && state.courses.isEmpty) {
      return const CoursesListSkeleton();
    }

    if (state.courses.isEmpty) {
      return EmptyStateWidget(
        title: tr('courses.empty_title'),
        subtitle: tr('courses.empty_subtitle'),
        icon: Icons.school_outlined,
      );
    }

    final allCourses = state.courses;
    final filtered = switch (_filter) {
      _CoursesFilter.all => allCourses,
      _CoursesFilter.certification =>
        allCourses.where((c) => c.isCertificationCourse).toList(),
      _CoursesFilter.other =>
        allCourses.where((c) => !c.isCertificationCourse).toList(),
    };
    final featuredCertification = allCourses
        .where((c) => c.isCertificationCourse)
        .cast<dynamic>()
        .isNotEmpty
        ? allCourses.firstWhere((c) => c.isCertificationCourse)
        : null;

    return RefreshIndicator(
      onRefresh: () => ref.read(trainingProvider.notifier).loadCourses(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _CoursesHero(courseCount: allCourses.length),
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.pageHorizontalPadding,
              16,
              context.pageHorizontalPadding,
              12,
            ),
            child: _CoursesFilterBar(
              filter: _filter,
              onFilterChanged: (value) => setState(() => _filter = value),
            ),
          ),
          if (_filter == _CoursesFilter.all && featuredCertification != null)
            _FeaturedCourseCard(
              title: featuredCertification.title,
              description: featuredCertification.description ?? '',
              moduleCount: featuredCertification.moduleCount,
              sectionCount: featuredCertification.sectionCount,
              minGlobalProgress: featuredCertification.minGlobalProgress,
              onTap: () => context.push(
                RoutePaths.courseDetailPath(featuredCertification.id),
              ),
            ),
          for (final course in filtered)
            _CourseCard(
              title: course.title,
              description: course.description ?? '',
              moduleCount: course.moduleCount,
              sectionCount: course.sectionCount,
              minGlobalProgress: course.minGlobalProgress,
              isCertification: course.isCertificationCourse,
              onTap: () => context.push(RoutePaths.courseDetailPath(course.id)),
            ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }
}

enum _CoursesFilter { all, certification, other }

class _CoursesFilterBar extends StatelessWidget {
  const _CoursesFilterBar({
    required this.filter,
    required this.onFilterChanged,
  });

  final _CoursesFilter filter;
  final ValueChanged<_CoursesFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final compact = context.screenWidth < 380;
    final gap = compact ? 6.0 : 8.0;
    final certificationLabel = compact
        ? context.tr('training.course_type_certification')
        : context.tr('training.certification_path');

    return Row(
      children: [
        Expanded(
          child: _FilterChip(
            label: context.tr('courses.title'),
            selected: filter == _CoursesFilter.all,
            compact: compact,
            onTap: () => onFilterChanged(_CoursesFilter.all),
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          child: _FilterChip(
            label: certificationLabel,
            selected: filter == _CoursesFilter.certification,
            compact: compact,
            onTap: () => onFilterChanged(_CoursesFilter.certification),
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          child: _FilterChip(
            label: context.tr('courses.filter_other'),
            selected: filter == _CoursesFilter.other,
            compact: compact,
            onTap: () => onFilterChanged(_CoursesFilter.other),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? AppColors.primaryDeep : AppColors.surface;
    final fg = selected ? AppColors.white : AppColors.textPrimary;
    final border = selected
        ? AppColors.primaryDeep
        : AppColors.primary.withValues(alpha: 0.12);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 10,
          vertical: compact ? 8 : 10,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          softWrap: false,
          style: (compact
                  ? Theme.of(context).textTheme.labelMedium
                  : Theme.of(context).textTheme.labelLarge)
              ?.copyWith(
            color: fg,
            fontWeight: FontWeight.w800,
            letterSpacing: compact ? 0 : 0.2,
            fontSize: compact ? 11.5 : null,
          ),
        ),
      ),
    );
  }
}

class _FeaturedCourseCard extends StatelessWidget {
  const _FeaturedCourseCard({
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
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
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
                        _MetaPill(
                          icon: Icons.view_module_outlined,
                          label: tr(
                            'training.modules_count',
                            namedArgs: {'count': '$moduleCount'},
                          ),
                        ),
                        _MetaPill(
                          icon: Icons.layers_outlined,
                          label: tr(
                            'training.sections_count',
                            namedArgs: {'count': '$sectionCount'},
                          ),
                        ),
                        _MetaPill(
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
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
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

class _CoursesHero extends StatelessWidget {
  const _CoursesHero({required this.courseCount});

  final int courseCount;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 1),
    padding: EdgeInsets.symmetric(
      horizontal: context.pageHorizontalPadding,
      vertical: 26,
    ),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.primaryDeep,
          AppColors.primaryDark,
          AppColors.primary,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            courseCount == 1
                ? tr('courses.hero_count_one')
                : tr(
                    'courses.hero_count_many',
                    namedArgs: {'count': '$courseCount'},
                  ),
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          tr('courses.hero_title'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w900,
            height: 1.13,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          tr('courses.hero_subtitle'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.white.withValues(alpha: 0.82),
            height: 1.45,
          ),
        ),
      ],
    ),
  );
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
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
  Widget build(BuildContext context) => Container(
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
          vertical: 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.18),
                        AppColors.equality.withValues(alpha: 0.18),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.primary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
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
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w900,
                              height: 1.25,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.primary,
                    size: 19,
                  ),
                ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                description,
                maxLines: 2,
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
                _MetaPill(
                  icon: Icons.view_module_outlined,
                  label: tr(
                    'training.modules_count',
                    namedArgs: {'count': '$moduleCount'},
                  ),
                ),
                _MetaPill(
                  icon: Icons.layers_outlined,
                  label: tr(
                    'training.sections_count',
                    namedArgs: {'count': '$sectionCount'},
                  ),
                ),
                _MetaPill(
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

class _MetaPill extends StatelessWidget {
  const _MetaPill({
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
            color: emphasized
                ? AppColors.equalityDark
                : AppColors.textSecondary,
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
