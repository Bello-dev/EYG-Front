import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../trainning/model/training_models.dart';
import '../../trainning/providers/training_provider.dart';
import 'home_neo_styles.dart';

typedef CourseAction = ({CourseModel course, ProgressTrackingModel progress});

final courseDailyActionsProvider = FutureProvider.autoDispose<List<CourseAction>>((
  ref,
) async {
  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null) return [];
  final state = ref.watch(trainingProvider);
  if (state.courses.isEmpty) return [];
  final repository = ref.watch(trainingRepositoryProvider);
  final certificates = await repository.getCertificates();
  final completed = certificates
      .map((certificate) => certificate.courseId)
      .toSet();
  final actions = <CourseAction>[];
  for (final course in state.courses.where((course) => course.isPublished)) {
    if (completed.contains(course.id)) continue;
    try {
      final progress = await repository.getProgress(course.id);
      if (!progress.finalQuizPassed) {
        actions.add((course: course, progress: progress));
      }
    } catch (_) {
      // Unavailable or inaccessible courses must not become false daily tasks.
      continue;
    }
  }
  return actions;
});

class CourseDailyActions extends ConsumerWidget {
  const CourseDailyActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(courseDailyActionsProvider)
      .when(
        loading: () => const SizedBox.shrink(),
        error: (_, _) => const SizedBox.shrink(),
        data: (actions) => actions.isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: NeoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('home_updates.learning_today'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      ResponsiveWrapGrid(
                        minItemWidth: 320,
                        maxColumns: 3,
                        children: [
                          for (final action in actions)
                            _CourseActionRow(
                              action: action,
                              onReturn: () =>
                                  ref.invalidate(courseDailyActionsProvider),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
      );
}

class _CourseActionRow extends StatelessWidget {
  const _CourseActionRow({required this.action, required this.onReturn});
  final CourseAction action;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final details = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            action.course.title,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
              'home_updates.lesson_progress',
              namedArgs: {
                'done': '${action.progress.completedModules}',
                'total': '${action.progress.totalModules}',
              },
            ),
          ),
        ],
      );
      final button = FilledButton.icon(
        icon: const Icon(Icons.school_outlined),
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF1758A6),
          foregroundColor: Colors.white,
        ),
        label: Text(
          context.tr(
            action.progress.finalQuizUnlocked
                ? 'home_updates.take_exam'
                : action.progress.completedModules == 0
                ? 'home_updates.start_course'
                : 'home_updates.continue_course',
          ),
        ),
        onPressed: () async {
          await context.push(
            action.progress.finalQuizUnlocked
                ? RoutePaths.finalQuizPath(action.course.id)
                : RoutePaths.courseDetailPath(action.course.id),
          );
          onReturn();
        },
      );
      return constraints.maxWidth < 440
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [details, const SizedBox(height: 8), button],
            )
          : Row(
              children: [
                Expanded(child: details),
                const SizedBox(width: 16),
                button,
              ],
            );
    },
  );
}
