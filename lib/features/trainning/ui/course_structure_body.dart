import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/neo/neo_shapes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../repositories/training_repository.dart';
import '../model/training_models.dart';
import '../ui/final_exam_copy.dart';
import '../ui/section_card_v2.dart';
import '../ui/training_hero.dart';
import 'module_type_labels.dart';

/// Shared course structure list (hero + sections + final quiz panel).
class CourseStructureBody extends StatelessWidget {
  const CourseStructureBody({
    super.key,
    required this.course,
    required this.adminMode,
    this.globalProgressPercent = 0.0,
    this.sectionQuizzesPassedCount = 0,
    this.finalUnlocked = false,
    this.completedSectionIds = const {},
    this.completedModuleIds = const {},
    this.inProgressModuleIds = const {},
    this.sectionProgress = const {},
    this.sectionQuizzesPassed = const {},
    this.courseCompleted = false,
    this.finalUnlockResult,
    this.sectionLockedBuilder,
    this.onModuleTap,
    this.onQuizTap,
    this.onAddModuleTap,
    this.onAddSectionTap,
    this.onSectionNavigate,
    this.onFinalQuizTap,
    this.heroTrailing,
    this.courseHeroSlot,
    this.sectionHeaderBuilder,
    this.sectionBodyEditorBuilder,
    this.showSectionHeader = true,
    this.singleSectionId,
    this.forceSectionExpanded = false,
  });

  final CourseModel course;
  final bool adminMode;
  final double globalProgressPercent;
  final int sectionQuizzesPassedCount;
  final bool finalUnlocked;
  final Set<String> completedSectionIds;
  final Set<String> completedModuleIds;
  final Set<String> inProgressModuleIds;
  final Map<String, int> sectionProgress;
  final Map<String, bool> sectionQuizzesPassed;
  final bool courseCompleted;
  final FinalQuizUnlockResult? finalUnlockResult;
  final bool Function(int sectionIndex, SectionModel section)?
  sectionLockedBuilder;
  final void Function(
    CourseModel course,
    SectionModel section,
    ModuleModel module,
  )?
  onModuleTap;
  final void Function(CourseModel course, SectionModel section)? onQuizTap;
  final void Function(CourseModel course, SectionModel section)? onAddModuleTap;
  final VoidCallback? onAddSectionTap;
  final void Function(CourseModel course, SectionModel section)?
  onSectionNavigate;
  final VoidCallback? onFinalQuizTap;
  final Widget? heroTrailing;
  final Widget? courseHeroSlot;
  final Widget? Function(SectionModel section)? sectionHeaderBuilder;
  final Widget? Function(SectionModel section)? sectionBodyEditorBuilder;
  final bool showSectionHeader;
  final String? singleSectionId;
  final bool forceSectionExpanded;

  bool _isSectionLocked(int sectionIndex, SectionModel section) {
    if (adminMode) return false;
    if (sectionLockedBuilder != null) {
      return sectionLockedBuilder!(sectionIndex, section);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final sections = singleSectionId == null
        ? course.sections
        : course.sections.where((s) => s.id == singleSectionId).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (singleSectionId == null)
          courseHeroSlot ??
              TrainingHero(
                course: course,
                adminMode: adminMode,
                globalProgressPercent: adminMode ? 0 : globalProgressPercent,
                sectionQuizzesPassedCount: adminMode
                    ? 0
                    : sectionQuizzesPassedCount,
                sectionQuizzesTotal: course.sections
                    .where((s) => s.quiz != null)
                    .length,
                finalUnlocked: adminMode ? true : finalUnlocked,
                trailing: heroTrailing,
              ),
        if (singleSectionId == null) const SizedBox(height: 24),
        if (showSectionHeader && singleSectionId == null) ...[
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.pageHorizontalPadding,
            ),
            child: const CourseStructureSectionHeader(),
          ),
          const SizedBox(height: 14),
        ],
        ...sections.asMap().entries.map((entry) {
          final sectionIndex = course.sections.indexWhere(
            (s) => s.id == entry.value.id,
          );
          final section = entry.value;
          final requiredCompleted =
              adminMode ||
              section.modules.every(
                (module) => completedModuleIds.contains(module.id),
              );
          final sectionCompleted = completedSectionIds.contains(section.id);
          final progress = adminMode ? 0 : (sectionProgress[section.id] ?? 0);
          final sectionLocked = _isSectionLocked(sectionIndex, section);
          final quizUnlocked = adminMode || requiredCompleted;

          return SectionCardV2(
            section: section,
            progressPercent: progress,
            completed: adminMode ? false : sectionCompleted,
            sectionLocked: sectionLocked,
            quizUnlocked: quizUnlocked,
            requiredCompleted: requiredCompleted,
            quizPassed: adminMode
                ? false
                : sectionQuizzesPassed[section.id] == true,
            completedModuleIds: adminMode ? const {} : completedModuleIds,
            inProgressModuleIds: adminMode ? const {} : inProgressModuleIds,
            moduleTypeLabel: trainingModuleTypeLabel,
            adminMode: adminMode,
            forceExpanded: forceSectionExpanded || singleSectionId != null,
            bodyEditor: sectionBodyEditorBuilder?.call(section),
            headerTrailing: sectionHeaderBuilder?.call(section),
            onHeaderTap: onSectionNavigate == null
                ? null
                : () => onSectionNavigate!(course, section),
            onModuleTap: (module) => onModuleTap?.call(course, section, module),
            onAddModuleTap: adminMode && onAddModuleTap != null
                ? () => onAddModuleTap!(course, section)
                : null,
            onQuizTap: onQuizTap == null
                ? () {}
                : () => onQuizTap!(course, section),
          );
        }),
        if (adminMode && onAddSectionTap != null && singleSectionId == null)
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.pageHorizontalPadding,
              4,
              context.pageHorizontalPadding,
              12,
            ),
            child: Center(
              child: OutlinedButton.icon(
                onPressed: onAddSectionTap,
                icon: const Icon(Icons.add_rounded),
                label: Text(context.tr('admin.courses_add_section')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: const NeoLedgeBorder(
                    side: BorderSide(color: Color(0xFFE5EAF2), width: 2),
                    depth: 3,
                  ),
                ),
              ),
            ),
          ),
        if (singleSectionId == null) ...[
          const SizedBox(height: 8),
          CourseFinalQuizPanel(
            completed: adminMode ? false : courseCompleted,
            canUnlock: adminMode ? true : finalUnlocked,
            unlock: finalUnlockResult,
            adminMode: adminMode,
            onPressed: onFinalQuizTap,
          ),
        ],
      ],
    );
  }
}

class CourseStructureSectionHeader extends StatelessWidget {
  const CourseStructureSectionHeader({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        context.tr('training.course_steps.eyebrow'),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        context.tr('training.course_steps.title'),
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        context.tr('training.course_steps.subtitle'),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
          height: 1.45,
        ),
      ),
    ],
  );
}

class CourseFinalQuizPanel extends StatelessWidget {
  const CourseFinalQuizPanel({
    super.key,
    required this.completed,
    required this.canUnlock,
    this.unlock,
    this.onPressed,
    this.adminMode = false,
  });

  final bool completed;
  final bool canUnlock;
  final FinalQuizUnlockResult? unlock;
  final VoidCallback? onPressed;
  final bool adminMode;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(
      context.pageHorizontalPadding,
      24,
      context.pageHorizontalPadding,
      24,
    ),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: completed || canUnlock || adminMode
            ? [AppColors.impactDark, AppColors.impact]
            : [AppColors.primaryDeep, AppColors.grey800],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.white,
              size: 30,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                adminMode
                    ? context.tr('admin.courses_final_quiz_preview')
                    : completed
                    ? context.tr('training.certificate_ready')
                    : context.tr('training.final_exam.title'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        if (!completed && !adminMode) ...[
          const SizedBox(height: 12),
          _FinalExamStatusBadge(
            label: finalExamBadgeLabel(
              context,
              courseCompleted: completed,
              canUnlock: canUnlock,
            ),
            completed: completed,
            canUnlock: canUnlock,
          ),
        ],
        const SizedBox(height: 12),
        Text(
          adminMode
              ? context.tr('admin.courses_final_quiz_preview_hint')
              : finalExamUnlockHint(
                  context,
                  unlock: unlock,
                  courseCompleted: completed,
                ),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.white.withValues(alpha: 0.82),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(
              adminMode
                  ? context.tr('admin.courses_view_final_quiz')
                  : completed
                  ? context.tr('training.open_certificate')
                  : context.tr('training.final_exam.cta'),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: completed || canUnlock || adminMode
                  ? AppColors.impactDark
                  : AppColors.primaryDeep,
              disabledBackgroundColor: AppColors.white.withValues(alpha: 0.18),
              disabledForegroundColor: AppColors.white.withValues(alpha: 0.56),
            ),
          ),
        ),
      ],
    ),
  );
}

class _FinalExamStatusBadge extends StatelessWidget {
  const _FinalExamStatusBadge({
    required this.label,
    required this.completed,
    required this.canUnlock,
  });

  final String label;
  final bool completed;
  final bool canUnlock;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.white.withValues(alpha: 0.22)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          completed
              ? Icons.verified_rounded
              : canUnlock
              ? Icons.lock_open_rounded
              : Icons.lock_rounded,
          size: 14,
          color: AppColors.white,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
