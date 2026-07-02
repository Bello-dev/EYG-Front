import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/config/env_config.dart';
import 'package:mentor_her/core/layout/responsive.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../../../repositories/training_repository.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';
import '../ui/final_exam_copy.dart';
import '../ui/section_card_v2.dart';
import '../ui/training_hero.dart';

/// Course Detail View — shows course modules & quiz info
class CourseDetailView extends ConsumerStatefulWidget {
  const CourseDetailView({super.key, required this.courseId});
  final String courseId;

  @override
  ConsumerState<CourseDetailView> createState() => _CourseDetailViewState();
}

class _CourseDetailViewState extends ConsumerState<CourseDetailView> {
  bool _isResettingProgress = false;

  bool _hasCompletedSectionModules(TrainingState state, SectionModel section) =>
      section.modules.every(
        (module) => state.completedModuleIds.contains(module.id),
      );

  bool _isSectionLocked(
    TrainingState state,
    CourseModel course,
    int sectionIndex,
  ) {
    if (sectionIndex == 0) return false;

    final section = course.sections[sectionIndex];
    final sectionProgress = state.progress?.sectionProgress[section.id] ?? 0;
    final hasLocalProgress = section.modules.any(
      (module) =>
          state.completedModuleIds.contains(module.id) ||
          state.inProgressModuleIds.contains(module.id),
    );
    if (hasLocalProgress || sectionProgress > 0) return false;

    final previousSection = course.sections[sectionIndex - 1];
    return state.progress?.sectionQuizzesPassed[previousSection.id] != true;
  }

  void _openSectionQuiz({
    required CourseModel course,
    required SectionModel section,
    required bool quizUnlocked,
  }) {
    if (!quizUnlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('training.course_steps.quiz_locked_snackbar')),
        ),
      );
      return;
    }

    ref.read(trainingProvider.notifier).setActiveSection(section.id);
    context.push(RoutePaths.quizPath(course.id, sectionId: section.id));
  }

  void _openModule({
    required CourseModel course,
    required SectionModel section,
    required ModuleModel module,
    required bool sectionLocked,
  }) {
    if (sectionLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('training.status_locked')),
        ),
      );
      return;
    }

    ref.read(trainingProvider.notifier).setActiveSection(section.id);
    context.push(
      RoutePaths.moduleDetailPath(course.id, module.id, sectionId: section.id),
    );
  }

  Future<void> _confirmResetCourseProgress(CourseModel course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Réinitialiser la progression ?'),
        content: Text(
          'Remet à zéro modules, quizzes et certificat pour « ${course.title} ». '
          'Action réservée au dev.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(tr('common.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Réinitialiser'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isResettingProgress = true);
    final success = await ref
        .read(trainingProvider.notifier)
        .resetCourseProgress(course.id);
    if (!mounted) return;
    setState(() => _isResettingProgress = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Progression réinitialisée.'
              : ref.read(trainingProvider).errorMessage ??
                    'Échec de la réinitialisation.',
        ),
      ),
    );
  }

  String _getModuleTypeLabel(String type) {
    switch (type) {
      case 'VIDEO_MP4':
        return tr('training.module_type_video');
      case 'AUDIO_MP3':
        return tr('training.module_type_audio');
      case 'PDF_DOC':
        return tr('training.module_type_pdf');
      case 'TEXT_ARTICLE':
        return tr('training.module_type_text');
      default:
        return type;
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(trainingProvider.notifier).loadCourseDetail(widget.courseId);
    });
  }

  @override
  void didUpdateWidget(covariant CourseDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.courseId != widget.courseId) {
      Future.microtask(() {
        ref.read(trainingProvider.notifier).loadCourseDetail(widget.courseId);
      });
    }
  }

  bool _courseMatchesSelection(TrainingState state) =>
      state.selectedCourse?.id == widget.courseId;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final course = _courseMatchesSelection(state) ? state.selectedCourse : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(course?.title ?? tr('training.course_fallback')),
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
              return;
            }
            context.go(RoutePaths.courses);
          },
        ),
        actions: [
          if (EnvConfig.isDev && course != null)
            IconButton(
              tooltip: 'Réinitialiser progression (dev)',
              onPressed: _isResettingProgress
                  ? null
                  : () => _confirmResetCourseProgress(course),
              icon: _isResettingProgress
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.restart_alt_rounded),
            ),
        ],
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
    final courseMatches = _courseMatchesSelection(state);

    if (state.errorMessage != null &&
        (state.selectedCourse == null || !courseMatches)) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(trainingProvider.notifier)
            .loadCourseDetail(widget.courseId),
      );
    }

    if (state.isLoading && !courseMatches) {
      return const CourseDetailSkeleton();
    }

    final course = courseMatches ? state.selectedCourse : null;
    if (course == null) {
      return EmptyStateWidget(
        title: tr('training.course_not_found'),
        icon: Icons.search_off_rounded,
      );
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        TrainingHero(
          course: course,
          globalProgressPercent: state.progress?.progressPercent ?? 0,
          sectionQuizzesPassedCount: state.progress?.sectionQuizzesPassed.values
                  .where((v) => v)
                  .length ??
              0,
          sectionQuizzesTotal: course.sections.where((s) => s.quiz != null).length,
          finalUnlocked:
              state.finalUnlockResult?.canUnlock == true ||
              state.progress?.finalQuizUnlocked == true,
        ),
        const SizedBox(height: 24),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.pageHorizontalPadding,
          ),
          child: const _SectionHeader(),
        ),
        const SizedBox(height: 14),
        ...course.sections.asMap().entries.map((entry) {
          final sectionIndex = entry.key;
          final section = entry.value;
          final requiredCompleted = _hasCompletedSectionModules(state, section);
          final sectionCompleted = state.completedSectionIds.contains(section.id);
          final sectionProgress =
              state.progress?.sectionProgress[section.id] ?? 0;
          final sectionLocked = _isSectionLocked(state, course, sectionIndex);
          final quizUnlocked = requiredCompleted;

          return SectionCardV2(
            section: section,
            progressPercent: sectionProgress,
            completed: sectionCompleted,
            sectionLocked: sectionLocked,
            quizUnlocked: quizUnlocked,
            requiredCompleted: requiredCompleted,
            quizPassed: state.progress?.sectionQuizzesPassed[section.id] == true,
            completedModuleIds: state.completedModuleIds,
            inProgressModuleIds: state.inProgressModuleIds,
            moduleTypeLabel: _getModuleTypeLabel,
            onModuleTap: (module) => _openModule(
              course: course,
              section: section,
              module: module,
              sectionLocked: sectionLocked,
            ),
            onQuizTap: () => _openSectionQuiz(
              course: course,
              section: section,
              quizUnlocked: quizUnlocked,
            ),
          );
        }),
        const SizedBox(height: 8),
        _FinalQuizPanel(
          completed: state.courseCompleted,
          canUnlock: state.finalUnlockResult?.canUnlock == true,
          unlock: state.finalUnlockResult,
          onPressed: state.courseCompleted
              ? () => context.push(RoutePaths.certificates)
              : state.finalUnlockResult?.canUnlock == true
              ? () => context.push(RoutePaths.finalQuizPath(course.id))
              : null,
        ),
      ],
    );
  }
}

@Deprecated('Replaced by TrainingHero')
// ignore: unused_element
class _CourseHero extends StatelessWidget {
  const _CourseHero({required this.course});

  final CourseModel course;

  @override
  Widget build(BuildContext context) {
    final compact = context.screenWidth < 380;
    final bubbleSize = compact ? 92.0 : 132.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
        vertical: compact ? 22 : 26,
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
      child: Stack(
        children: [
          Positioned(
            right: -34,
            top: -42,
            child: Container(
              height: bubbleSize,
              width: bubbleSize,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tr('training.certification_path'),
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                course.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w900,
                  height: 1.12,
                  fontSize: compact ? 22 : null,
                ),
              ),
              if ((course.description ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  course.description!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.84),
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _StatChip(
                    icon: Icons.book_outlined,
                    label: tr(
                      'training.modules_count',
                      namedArgs: {'count': '${course.moduleCount}'},
                    ),
                  ),
                  _StatChip(
                    icon: Icons.view_list_rounded,
                    label: tr(
                      'training.sections_count',
                      namedArgs: {'count': '${course.sectionCount}'},
                    ),
                  ),
                  _StatChip(
                    icon: Icons.workspace_premium_outlined,
                    label: tr(
                      'training.final_at',
                      namedArgs: {'percent': '${course.minGlobalProgress}'},
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader();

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

@Deprecated('Replaced by SectionCardV2')
// ignore: unused_element
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.section,
    required this.progress,
    required this.completed,
    required this.unlocked,
    required this.requiredCompleted,
    required this.completedModuleIds,
    required this.inProgressModuleIds,
    required this.moduleTypeLabel,
    required this.onModuleTap,
    required this.onQuizTap,
  });

  final SectionModel section;
  final int progress;
  final bool completed;
  final bool unlocked;
  final bool requiredCompleted;
  final Set<String> completedModuleIds;
  final Set<String> inProgressModuleIds;
  final String Function(String type) moduleTypeLabel;
  final ValueChanged<ModuleModel> onModuleTap;
  final VoidCallback onQuizTap;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 1),
    padding: EdgeInsets.symmetric(
      horizontal: context.pageHorizontalPadding,
      vertical: 18,
    ),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.symmetric(
        horizontal: BorderSide(
          color: completed
              ? AppColors.impact.withValues(alpha: 0.18)
              : AppColors.primary.withValues(alpha: 0.08),
        ),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w900,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    section.description ?? tr('training.section_fallback_desc'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _StatusBadge(completed: completed, unlocked: unlocked),
          ],
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress.clamp(0, 100) / 100,
            minHeight: 8,
            backgroundColor: AppColors.surfaceVariant,
            color: completed ? AppColors.impact : AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr('training.section_progress', namedArgs: {'percent': '$progress'}),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        ...section.modules.map((module) {
          final moduleCompleted = completedModuleIds.contains(module.id);
          final moduleInProgress = inProgressModuleIds.contains(module.id);
          return _ModuleRow(
            module: module,
            completed: moduleCompleted,
            inProgress: moduleInProgress,
            typeLabel: moduleTypeLabel(module.type),
            onTap: () => onModuleTap(module),
          );
        }),
        if (completed) ...[
          const SizedBox(height: 4),
          Text(
            tr('training.quiz_passed'),
            style: const TextStyle(
              color: AppColors.impactDark,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onQuizTap,
            icon: const Icon(Icons.quiz_rounded),
            label: Text(
              completed
                  ? tr('training.retake_quiz')
                  : tr('training.start_section_quiz'),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: unlocked ? AppColors.primary : AppColors.grey400,
              foregroundColor: AppColors.white,
            ),
          ),
        ),
        if (!requiredCompleted)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Text(
              context.tr('training.course_steps.quiz_locked_hint'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.warning,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    ),
  );
}

class _ModuleRow extends StatelessWidget {
  const _ModuleRow({
    required this.module,
    required this.completed,
    required this.inProgress,
    required this.typeLabel,
    required this.onTap,
  });

  final ModuleModel module;
  final bool completed;
  final bool inProgress;
  final String typeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: completed
              ? AppColors.impact.withValues(alpha: 0.08)
              : inProgress
              ? AppColors.primary.withValues(alpha: 0.08)
              : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: completed
                ? AppColors.impact.withValues(alpha: 0.18)
                : inProgress
                ? AppColors.primary.withValues(alpha: 0.18)
                : AppColors.primary.withValues(alpha: 0.06),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: completed
                    ? AppColors.impact.withValues(alpha: 0.12)
                    : inProgress
                    ? AppColors.primary.withValues(alpha: 0.16)
                    : AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                completed
                    ? Icons.check_rounded
                    : inProgress
                    ? Icons.play_arrow_rounded
                    : _iconForModuleType(module.type),
                color: completed ? AppColors.impactDark : AppColors.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr(
                      'training.module_tap_hint',
                      namedArgs: {
                        'type': completed
                            ? tr('training.module_status_completed')
                            : inProgress
                            ? tr('training.module_status_in_progress')
                            : typeLabel,
                      },
                    ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.textHint,
              size: 14,
            ),
          ],
        ),
      ),
    ),
  );
}

class _FinalQuizPanel extends StatelessWidget {
  const _FinalQuizPanel({
    required this.completed,
    required this.canUnlock,
    required this.unlock,
    required this.onPressed,
  });

  final bool completed;
  final bool canUnlock;
  final FinalQuizUnlockResult? unlock;
  final VoidCallback? onPressed;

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
        colors: completed || canUnlock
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
                completed
                    ? context.tr('training.certificate_ready')
                    : context.tr('training.final_exam.title'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        if (!completed) ...[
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
          finalExamUnlockHint(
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
              completed
                  ? context.tr('training.open_certificate')
                  : context.tr('training.final_exam.cta'),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: completed || canUnlock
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.completed, required this.unlocked});

  final bool completed;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final label = completed
        ? tr('training.status_completed')
        : unlocked
        ? tr('training.status_quiz_open')
        : tr('training.status_locked');
    final color = completed
        ? AppColors.impactDark
        : unlocked
        ? AppColors.primaryDark
        : AppColors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white, size: 16),
        const SizedBox(width: 6),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width < 380 ? 190 : 260,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

IconData _iconForModuleType(String type) {
  switch (type) {
    case 'VIDEO_MP4':
      return Icons.play_circle_outline_rounded;
    case 'AUDIO_MP3':
      return Icons.graphic_eq_rounded;
    case 'PDF_DOC':
      return Icons.picture_as_pdf_outlined;
    case 'TEXT_ARTICLE':
      return Icons.article_outlined;
    default:
      return Icons.menu_book_outlined;
  }
}
