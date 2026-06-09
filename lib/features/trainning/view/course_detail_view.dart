import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
        const SnackBar(
          content: Text(
            'Complete all modules in this section to unlock the quiz.',
          ),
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
        return 'Video';
      case 'AUDIO_MP3':
        return 'Audio';
      case 'PDF_DOC':
        return 'PDF Document';
      case 'TEXT_ARTICLE':
        return 'Text Article';
      default:
        return type;
    }
  }

  void _showTestDebugDialog(BuildContext context, String courseId) {
    final log = <String>[];
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text('🧪 Test: Auto-Complete Course'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'This will auto-complete all modules and section quizzes to test the certification flow.',
                        style: TextStyle(fontSize: 13),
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
                            ? const Center(
                                child: Text(
                                  'Logs will appear here...',
                                  style: TextStyle(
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
                  child: const Text('Close'),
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
                    label: const Text('Start Test'),
                  ),
              ],
            );
          },
        );
      },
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
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(course?.title ?? 'Course'),
        centerTitle: true,
        elevation: 0,
      ),
      body: _buildBody(state),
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
      return const EmptyStateWidget(
        title: 'Course Not Found',
        icon: Icons.search_off_rounded,
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.integrity, AppColors.integrityDark],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (course.description != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    course.description!,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    _StatChip(
                      icon: Icons.book_outlined,
                      label: '${course.moduleCount} modules',
                    ),
                    const SizedBox(width: 8),
                    _StatChip(
                      icon: Icons.view_list_rounded,
                      label: '${course.sectionCount} sections',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // DEBUG: Test auto-completion button (development only)
          if (kDebugMode)
            OutlinedButton.icon(
              onPressed: () => _showTestDebugDialog(context, course.id),
              icon: const Icon(Icons.bug_report_rounded),
              label: const Text('🧪 Test: Complete All'),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.orange.shade400),
              ),
            ),
          const SizedBox(height: 24),
          const Text(
            'Sections',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          ...course.sections.map((section) {
            final requiredCompleted = _hasCompletedSectionModules(
              state,
              section,
            );
            final sectionCompleted = state.completedSectionIds.contains(
              section.id,
            );
            final sectionProgress =
                state.progress?.sectionProgress[section.id] ?? 0;
            final sectionUnlocked = sectionCompleted || requiredCompleted;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            section.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        if (sectionCompleted)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.shade100,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Completed',
                              style: TextStyle(
                                color: Colors.green.shade800,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      section.description ?? 'Section learning path',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: sectionProgress / 100,
                      minHeight: 6,
                      backgroundColor: Colors.grey.shade200,
                      color: sectionCompleted
                          ? Colors.green.shade600
                          : AppColors.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Section progress: $sectionProgress%',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...section.modules.map((module) {
                      final moduleCompleted = state.completedModuleIds.contains(
                        module.id,
                      );
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => _openModule(
                          course: course,
                          section: section,
                          module: module,
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: moduleCompleted
                                ? Colors.green.shade50
                                : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: moduleCompleted
                                  ? Colors.green.shade200
                                  : Colors.grey.shade300,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      module.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_getModuleTypeLabel(module.type)} · Tap to open',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Icon(
                              //   Icons.open_in_new_rounded,
                              //   size: 18,
                              //   color: Colors.grey.shade600,
                              // ),
                              if (moduleCompleted)
                                Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 4),
                    if (sectionCompleted)
                      Text(
                        'Section quiz passed',
                        style: TextStyle(
                          color: Colors.green.shade800,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _openSectionQuiz(
                          course: course,
                          section: section,
                          sectionUnlocked: sectionUnlocked,
                        ),
                        icon: const Icon(Icons.quiz_rounded),
                        label: Text(
                          sectionCompleted
                              ? 'Retake Quiz'
                              : 'Start Section Quiz',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                      ),
                    ),
                    if (!requiredCompleted)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Complete all required modules to unlock the quiz.',
                          style: TextStyle(
                            color: Colors.orange.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: state.courseCompleted
                  ? () => context.push(RoutePaths.certificates)
                  : state.finalUnlockResult?.canUnlock == true
                  ? () => context.push(RoutePaths.finalQuizPath(course.id))
                  : null,
              icon: const Icon(Icons.workspace_premium_rounded),
              label: Text(
                state.courseCompleted ? 'Open certificate' : 'Open final quiz',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                disabledBackgroundColor: Colors.grey.shade300,
              ),
            ),
          ),
          if (state.finalUnlockResult != null &&
              !state.finalUnlockResult!.canUnlock)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                state.finalUnlockResult!.unlockReason ??
                    'Final quiz is locked.',
                style: TextStyle(color: Colors.orange.shade700, fontSize: 12),
              ),
            ),
        ],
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
