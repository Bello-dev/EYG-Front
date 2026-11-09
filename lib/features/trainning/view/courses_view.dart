import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:omundu/core/layout/horizontal_menu.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/neo/neo_page.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/main_shell_scaffold.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';
import '../ui/course_catalog_cards.dart';

/// Courses View — lists all published courses from GET /training/courses/
class CoursesView extends ConsumerStatefulWidget {
  const CoursesView({
    super.key,
    this.showMainNav = false,
    this.embeddedInHomeShell = false,
  });

  final bool showMainNav;
  final bool embeddedInHomeShell;

  @override
  ConsumerState<CoursesView> createState() => _CoursesViewState();
}

class _CoursesViewState extends ConsumerState<CoursesView> {
  _CoursesFilter _filter = _CoursesFilter.all;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(trainingProvider.notifier).loadCourses());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);

    final appBar = NeoAppBar(
      title: Text(tr('courses.title')),
      fallbackRoute: '${RoutePaths.home}?tab=training',
    );
    final body = DecoratedBox(
      decoration: widget.embeddedInHomeShell
          ? const BoxDecoration(color: Color(0xFFF2F5FA))
          : const BoxDecoration(color: Color(0xFFF2F5FA)),
      child: _buildBody(state),
    );

    if (widget.embeddedInHomeShell) {
      return body;
    }

    if (widget.showMainNav) {
      return MainShellScaffold(appBar: appBar, body: body, bottomNavIndex: 1);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBar,
      body: body,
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
    final featuredCertification =
        allCourses
            .where((c) => c.isCertificationCourse)
            .cast<dynamic>()
            .isNotEmpty
        ? allCourses.firstWhere((c) => c.isCertificationCourse)
        : null;
    final showFeaturedCertification =
        featuredCertification != null &&
        (_filter == _CoursesFilter.all ||
            _filter == _CoursesFilter.certification);
    final listCourses = switch (_filter) {
      _CoursesFilter.all when featuredCertification != null =>
        filtered.where((c) => c.id != featuredCertification.id).toList(),
      _CoursesFilter.certification when featuredCertification != null =>
        const <CourseModel>[],
      _ => filtered,
    };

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
          if (showFeaturedCertification)
            FeaturedCertificationCourseCard(
              title: featuredCertification.title,
              description: featuredCertification.description ?? '',
              moduleCount: featuredCertification.moduleCount,
              sectionCount: featuredCertification.sectionCount,
              minGlobalProgress: featuredCertification.minGlobalProgress,
              onTap: () => context.push(
                RoutePaths.courseDetailPath(featuredCertification.id),
              ),
            ),
          for (final course in listCourses)
            CourseCatalogListCard(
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
  Widget build(BuildContext context) => HorizontalMenuBar(
    children: [
      _FilterChip(
        label: context.tr('courses.title'),
        selected: filter == _CoursesFilter.all,
        onTap: () => onFilterChanged(_CoursesFilter.all),
      ),
      _FilterChip(
        label: context.tr('training.certification_path'),
        selected: filter == _CoursesFilter.certification,
        onTap: () => onFilterChanged(_CoursesFilter.certification),
      ),
      _FilterChip(
        label: context.tr('courses.filter_other'),
        selected: filter == _CoursesFilter.other,
        onTap: () => onFilterChanged(_CoursesFilter.other),
      ),
    ],
  );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          textAlign: TextAlign.center,
          softWrap: false,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: fg,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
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
