import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../trainning/model/training_models.dart';
import '../../trainning/providers/training_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';

/// Mentorée — onglet Formation (maquette page 2, hub + carte zigzag).
class LearnerFormationHome extends ConsumerStatefulWidget {
  const LearnerFormationHome({
    super.key,
    required this.course,
    required this.completedModuleIds,
    this.progressPercent = 0,
  });

  final CourseModel? course;
  final Set<String> completedModuleIds;
  final int progressPercent;

  @override
  ConsumerState<LearnerFormationHome> createState() =>
      _LearnerFormationHomeState();
}

class _LearnerFormationHomeState extends ConsumerState<LearnerFormationHome> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_ensureSections);
  }

  @override
  void didUpdateWidget(covariant LearnerFormationHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    final stillEmpty = widget.course?.sections.isEmpty ?? true;
    if (stillEmpty && oldWidget.course?.id != widget.course?.id) {
      Future.microtask(_ensureSections);
    }
  }

  Future<void> _ensureSections() async {
    final current = widget.course;
    if (current != null && current.sections.isNotEmpty) return;
    final notifier = ref.read(trainingProvider.notifier);
    if (ref.read(trainingProvider).courses.isEmpty) {
      await notifier.loadCourses();
    }
    final courses = ref.read(trainingProvider).courses;
    final target =
        current ??
        courses.where((course) => course.isCertificationCourse).firstOrNull ??
        (courses.isEmpty ? null : courses.first);
    if (target == null || target.sections.isNotEmpty) return;
    await notifier.loadCourseDetail(target.id);
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(trainingProvider).selectedCourse;
    final course =
        (loaded != null &&
            loaded.id == widget.course?.id &&
            loaded.sections.isNotEmpty)
        ? loaded
        : (loaded != null &&
              widget.course == null &&
              loaded.sections.isNotEmpty)
        ? loaded
        : widget.course;
    final sections = [...?course?.sections]
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final doneCount = sections
        .where(
          (s) =>
              s.modules.isNotEmpty &&
              s.modules.every((m) => widget.completedModuleIds.contains(m.id)),
        )
        .length;
    final total = sections.isNotEmpty
        ? sections.length
        : (course?.moduleCount ?? course?.sectionCount ?? 0);
    final percent = sections.isEmpty
        ? widget.progressPercent.clamp(0, 100)
        : ((doneCount / sections.length) * 100).round();
    final currentIndex = sections.indexWhere(
      (s) => s.modules.any((m) => !widget.completedModuleIds.contains(m.id)),
    );
    final moduleNum = sections.isEmpty
        ? 1
        : (currentIndex < 0 ? total : currentIndex + 1);
    final currentTitle = sections.isEmpty
        ? ''
        : sections[currentIndex < 0 ? sections.length - 1 : currentIndex].title;

    final allCourses = ref.watch(trainingProvider).courses;
    final specialized = allCourses
        .where((c) => !c.isCertificationCourse)
        .toList();

    return ListView(
      padding: MaquetteLayout.scrollPaddingFor(context),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        NeoCard(
          gradient: const LinearGradient(
            colors: [Color(0xFFEFF6FF), Colors.white],
          ),
          borderColor: const Color(0xFF1758A6).withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('formation_map.current_training'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: Color(0xFF1758A6),
                      ),
                    ),
                  ),
                  NeoChip(
                    label: context.tr(
                      'formation_map.completed_percent',
                      namedArgs: {'percent': '$percent'},
                    ),
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                course?.title ?? context.tr('formation_map.no_course'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  height: 1.25,
                  color: Color(0xFF0A2540),
                ),
              ),
              if (currentTitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'formation_map.current_module_summary',
                    namedArgs: {
                      'current': '$moduleNum',
                      'title': currentTitle,
                      'total': '$total',
                    },
                  ),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.4,
                    color: Color(0xFF5B6A70),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              LedgeButton(
                expand: true,
                icon: Icons.menu_book_rounded,
                label: context.tr('courses.open_course'),
                onPressed: course == null || course.sections.isEmpty
                    ? () {}
                    : () =>
                          context.push(RoutePaths.courseDetailPath(course.id)),
              ),
              if (course != null && course.sections.isEmpty) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(minHeight: 3),
                const SizedBox(height: 6),
                Text(
                  context.tr('formation_map.loading_modules'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Color(0xFF5B6A70),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: MaquetteLayout.sectionGap),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('formation_map.specialized_courses'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 10),
              if (specialized.isEmpty)
                Text(
                  context.tr('formation_map.no_specialized_courses'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Color(0xFF5B6A70),
                  ),
                )
              else
                for (var i = 0; i < specialized.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _SpecializedRow(course: specialized[i]),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SpecializedRow extends StatelessWidget {
  const _SpecializedRow({required this.course});

  final CourseModel course;

  @override
  Widget build(BuildContext context) {
    final chipLabel = context.tr('formation_map.view');
    void open() => context.push(RoutePaths.courseDetailPath(course.id));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: open,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5EAF2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: Color(0xFF0A2540),
                    ),
                  ),
                  Text(
                    course.description?.trim().isNotEmpty == true
                        ? course.description!.trim()
                        : course.title,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF5B6A70),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            NeoChip(label: chipLabel, compact: true, onTap: open),
          ],
        ),
      ),
    );
  }
}
