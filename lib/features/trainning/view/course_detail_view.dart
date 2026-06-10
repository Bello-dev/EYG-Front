import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/layout/responsive.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';

/// Course Detail View — shows course modules & quiz info
class CourseDetailView extends ConsumerStatefulWidget {
  const CourseDetailView({super.key, required this.courseId});
  final String courseId;

  @override
  ConsumerState<CourseDetailView> createState() => _CourseDetailViewState();
}

class _CourseDetailViewState extends ConsumerState<CourseDetailView> {
  bool _hasCompletedSectionModules(TrainingState state, SectionModel section) =>
      section.modules.every(
        (module) => state.completedModuleIds.contains(module.id),
      );

  void _openSectionQuiz({
    required CourseModel course,
    required SectionModel section,
    required bool sectionUnlocked,
  }) {
    if (!sectionUnlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('training.unlock_quiz_snackbar')),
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
  }) {
    ref.read(trainingProvider.notifier).setActiveSection(section.id);
    context.push(
      RoutePaths.moduleDetailPath(course.id, module.id, sectionId: section.id),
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

  void _showTestDebugDialog(BuildContext context, String courseId) {
    final log = <String>[];
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(tr('training.debug_title')),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('training.debug_body'),
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.maxFinite,
                    height: 200,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: log.isEmpty
                        ? Center(
                            child: Text(
                              tr('training.debug_logs_placeholder'),
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: log.length,
                            itemBuilder: (_, idx) => Text(
                              log[idx],
                              style: const TextStyle(
                                fontSize: 12,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: log.isEmpty ? null : () => Navigator.pop(ctx),
              child: Text(tr('common.close')),
            ),
            if (log.isEmpty)
              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    log.add('⏳ Starting auto-completion...');
                  });
                  // ignore: unawaited_futures
                  ref
                      .read(trainingProvider.notifier)
                      .testCompleteAllModulesForCertification(
                        courseId: courseId,
                        onProgress: (msg) {
                          setState(() {
                            log.add(msg);
                          });
                        },
                      );
                },
                icon: const Icon(Icons.flash_on_rounded),
                label: Text(tr('training.debug_start')),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(trainingProvider.notifier).loadCourseDetail(widget.courseId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final course = state.selectedCourse;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(course?.title ?? tr('training.course_fallback')),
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
    if (state.errorMessage != null && state.selectedCourse == null) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(trainingProvider.notifier)
            .loadCourseDetail(widget.courseId),
      );
    }

    if (state.isLoading && state.selectedCourse == null) {
      return const CourseDetailSkeleton();
    }

    final course = state.selectedCourse;
    if (course == null) {
      return EmptyStateWidget(
        title: tr('training.course_not_found'),
        icon: Icons.search_off_rounded,
      );
    }

    return ListView(
      padding: context.listPagePadding,
      children: [
        _CourseHero(course: course),
        const SizedBox(height: 18),
        if (kDebugMode) ...[
          OutlinedButton.icon(
            onPressed: () => _showTestDebugDialog(context, course.id),
            icon: const Icon(Icons.bug_report_rounded),
            label: Text(tr('training.debug_button')),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.warning,
              side: const BorderSide(color: AppColors.warning),
            ),
          ),
          const SizedBox(height: 22),
        ],
        _SectionHeader(
          title: tr('training.sections_title'),
          subtitle: tr('training.sections_subtitle'),
        ),
        const SizedBox(height: 14),
        ...course.sections.map((section) {
          final requiredCompleted = _hasCompletedSectionModules(state, section);
          final sectionCompleted = state.completedSectionIds.contains(
            section.id,
          );
          final sectionProgress =
              state.progress?.sectionProgress[section.id] ?? 0;
          final sectionUnlocked = sectionCompleted || requiredCompleted;

          return _SectionCard(
            section: section,
            progress: sectionProgress,
            completed: sectionCompleted,
            unlocked: sectionUnlocked,
            requiredCompleted: requiredCompleted,
            completedModuleIds: state.completedModuleIds,
            moduleTypeLabel: _getModuleTypeLabel,
            onModuleTap: (module) =>
                _openModule(course: course, section: section, module: module),
            onQuizTap: () => _openSectionQuiz(
              course: course,
              section: section,
              sectionUnlocked: sectionUnlocked,
            ),
          );
        }),
        const SizedBox(height: 8),
        _FinalQuizPanel(
          completed: state.courseCompleted,
          canUnlock: state.finalUnlockResult?.canUnlock == true,
          lockedReason: state.finalUnlockResult?.unlockReason,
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

class _CourseHero extends StatelessWidget {
  const _CourseHero({required this.course});

  final CourseModel course;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [
          AppColors.primaryDeep,
          AppColors.primaryDark,
          AppColors.primary,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(30),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.2),
          blurRadius: 30,
          offset: const Offset(0, 16),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: -34,
          top: -42,
          child: Container(
            height: 132,
            width: 132,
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        tr('training.learning_flow'),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
          height: 1.4,
        ),
      ),
    ],
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.section,
    required this.progress,
    required this.completed,
    required this.unlocked,
    required this.requiredCompleted,
    required this.completedModuleIds,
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
  final String Function(String type) moduleTypeLabel;
  final ValueChanged<ModuleModel> onModuleTap;
  final VoidCallback onQuizTap;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(
        color: completed
            ? AppColors.impact.withValues(alpha: 0.18)
            : AppColors.primary.withValues(alpha: 0.08),
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.07),
          blurRadius: 26,
          offset: const Offset(0, 12),
        ),
      ],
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
          tr(
            'training.section_progress',
            namedArgs: {'percent': '$progress'},
          ),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        ...section.modules.map((module) {
          final moduleCompleted = completedModuleIds.contains(module.id);
          return _ModuleRow(
            module: module,
            completed: moduleCompleted,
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
              tr('training.unlock_quiz_hint'),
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
    required this.typeLabel,
    required this.onTap,
  });

  final ModuleModel module;
  final bool completed;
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
              : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: completed
                ? AppColors.impact.withValues(alpha: 0.18)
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
                    : AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                completed
                    ? Icons.check_rounded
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
                      namedArgs: {'type': typeLabel},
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
    required this.lockedReason,
    required this.onPressed,
  });

  final bool completed;
  final bool canUnlock;
  final String? lockedReason;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: completed || canUnlock
            ? [AppColors.impactDark, AppColors.impact]
            : [AppColors.primaryDeep, AppColors.grey800],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(26),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.workspace_premium_rounded,
          color: AppColors.white,
          size: 30,
        ),
        const SizedBox(height: 12),
        Text(
          completed
              ? tr('training.certificate_ready')
              : tr('training.final_cert_title'),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          completed
              ? tr('training.certificate_available')
              : lockedReason ?? tr('training.final_unlock_default'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.white.withValues(alpha: 0.82),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(
              completed
                  ? tr('training.open_certificate')
                  : tr('training.open_final_quiz'),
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
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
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
