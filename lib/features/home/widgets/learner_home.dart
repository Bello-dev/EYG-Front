import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../../trainning/model/training_models.dart';
import '../../trainning/providers/training_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_drawer.dart';
import 'maquette_layout.dart';
import 'maquette_motion.dart';
import 'maquette_role_drawers.dart';

class LearnerHome extends ConsumerStatefulWidget {
  const LearnerHome({
    super.key,
    required this.course,
    required this.completedModuleIds,
    this.quote,
    this.quoteAuthor,
    this.progressPercent = 0,
    this.refreshToken = 0,
    this.onLessonValidated,
  });

  final CourseModel? course;
  final Set<String> completedModuleIds;
  final String? quote;
  final String? quoteAuthor;
  final int progressPercent;
  final int refreshToken;
  final VoidCallback? onLessonValidated;

  @override
  ConsumerState<LearnerHome> createState() => _LearnerHomeState();
}

class _LearnerHomeState extends ConsumerState<LearnerHome> {
  Map<String, dynamic>? _today;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant LearnerHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _load();
  }

  Future<void> _load() async {
    try {
      final response = await ref
          .read(apiClientProvider)
          .get(ApiEndpoints.v2Today);
      if (!mounted) return;
      setState(() => _today = Map<String, dynamic>.from(response.data as Map));
    } catch (_) {}
  }

  Future<void> _joker() async {
    final code =
        '${_today?['actionCode'] ?? _today?['action_code'] ?? 'practice'}';
    try {
      await ref
          .read(apiClientProvider)
          .post(
            ApiEndpoints.v2TodayCredit,
            data: {'action_code': code, 'use_joker': true},
          );
      await _load();
      if (!mounted) return;
      showMaquetteToast(
        context,
        context.tr('home.joker_applied'),
        icon: Icons.shield,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<bool> _validateLesson({
    required SectionModel section,
    required ModuleModel module,
    required int sectionIndex,
    required int germsReward,
  }) async {
    final course = widget.course;
    if (course == null) return false;

    if (widget.completedModuleIds.contains(module.id)) {
      showMaquetteToast(
        context,
        context.tr('home.lesson_already_done'),
        icon: Icons.verified,
      );
      return true;
    }

    final trainingState = ref.read(trainingProvider);
    final progress = trainingState.moduleProgresses
        .where((item) => item.moduleId == module.id)
        .firstOrNull;
    final ready =
        progress != null &&
        (progress.isCompleted || progress.scrollPercent >= 85);

    if (!ready) {
      showMaquetteToast(
        context,
        context.tr('home.lesson_progress_first'),
        icon: Icons.info_outline,
      );
      await context.push(
        RoutePaths.moduleDetailPath(
          course.id,
          module.id,
          sectionId: section.id,
        ),
      );
      return false;
    }

    final ok = await ref
        .read(trainingProvider.notifier)
        .completeModule(courseId: course.id, moduleId: module.id);
    if (!ok) {
      if (!mounted) return false;
      final message = ref.read(trainingProvider).errorMessage;
      showMaquetteToast(
        context,
        message ?? context.tr('home.lesson_validation_failed'),
        icon: Icons.error_outline,
      );
      await context.push(
        RoutePaths.moduleDetailPath(
          course.id,
          module.id,
          sectionId: section.id,
        ),
      );
      return false;
    }

    final action = '${_today?['actionCode'] ?? _today?['action_code'] ?? ''}';
    if (action == 'lesson') {
      try {
        await ref
            .read(apiClientProvider)
            .post(ApiEndpoints.v2TodayCredit, data: {'action_code': 'lesson'});
        await _load();
      } catch (_) {}
    }

    ref.invalidate(currentUserProvider);
    widget.onLessonValidated?.call();
    if (!mounted) return true;
    showMaquetteToast(
      context,
      context.tr('home.lesson_validated'),
      icon: Icons.verified,
    );
    return true;
  }

  void _toast(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final week = (_today?['week'] as List?) ?? const [];
    final streak = (_today?['streak'] as num?)?.toInt() ?? 0;
    final goal =
        (_today?['weekGoal'] as num?)?.toInt() ??
        (_today?['week_goal'] as num?)?.toInt() ??
        5;
    final joker =
        _today?['jokerAvailable'] == true || _today?['joker_available'] == true;
    final sections = [...?widget.course?.sections]
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final current = sections.indexWhere(
      (section) => section.modules.any(
        (module) => !widget.completedModuleIds.contains(module.id),
      ),
    );
    final currentIndex = sections.isEmpty
        ? 0
        : (current < 0 ? sections.length - 1 : current);
    final doneCount = sections
        .where(
          (section) =>
              section.modules.isNotEmpty &&
              section.modules.every(
                (module) => widget.completedModuleIds.contains(module.id),
              ),
        )
        .length;
    final total = sections.isNotEmpty
        ? sections.length
        : (widget.course?.moduleCount ?? widget.course?.sectionCount ?? 0);
    final computed = sections.isEmpty
        ? 0
        : ((doneCount / sections.length) * 100).round();
    final percent = widget.progressPercent > 0
        ? widget.progressPercent.clamp(0, 100)
        : computed;
    final moduleLabel = total == 0
        ? (widget.course?.title ?? '')
        : context.tr(
            'home.module_position',
            namedArgs: {
              'current': '${sections.isEmpty ? 1 : currentIndex + 1}',
              'total': '$total',
            },
          );

    final dayDiameter = MaquetteLayout.neoDayDiameter(
      MediaQuery.sizeOf(context).width,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NeoCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final daysWidth = (constraints.maxWidth - 32 - 24 - 52).clamp(
                0.0,
                constraints.maxWidth,
              );
              final diameter = week.isEmpty
                  ? dayDiameter
                  : (daysWidth / week.length).clamp(16.0, dayDiameter);
              return Row(
                children: [
                  GestureDetector(
                    onTap: () => _toast(
                      context.tr(
                        'home.active_streak',
                        namedArgs: {'count': '$streak'},
                      ),
                    ),
                    child: const StreakFlameMark(),
                  ),
                  const SizedBox(width: 12),
                  if (week.isEmpty)
                    const Spacer()
                  else
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final day in week)
                              NeoDay(
                                label: '${day['label'] ?? ''}',
                                value: '${day['day'] ?? ''}',
                                done: day['done'] == true,
                                today: day['today'] == true,
                                diameter: diameter,
                              ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(width: 12),
                  NeoChip(
                    icon: Icons.shield,
                    iconSize: 13,
                    iconColor: const Color(0xFF1758A6),
                    compact: true,
                    label: joker ? '1' : '0',
                    onTap: () => showJokerSheet(
                      context,
                      available: joker,
                      onUse: _joker,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.local_fire_department,
              size: 13,
              color: Color(0xFF1758A6),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: context.tr(
                        'home.streak_days',
                        namedArgs: {'count': '$streak'},
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                    TextSpan(
                      text: context.tr(
                        'home.week_goal',
                        namedArgs: {'count': '$goal'},
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF5B6A70),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: MaquetteLayout.sectionGap),
        if (widget.course != null)
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('home.mentor_certification'),
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: Color(0xFF1758A6),
                            ),
                          ),
                          Text(
                            moduleLabel,
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              height: 1.15,
                              color: Color(0xFF0A2540),
                            ),
                          ),
                        ],
                      ),
                    ),
                    NeoChip(label: '$percent%', compact: true),
                  ],
                ),
                const SizedBox(height: 12),
                NeoProgress(value: percent / 100),
                if (sections.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.only(right: 3, bottom: 4),
                      itemCount: sections.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final section = sections[i];
                        ModuleModel? activeModule;
                        if (i == currentIndex && current >= 0) {
                          for (final item in section.modules) {
                            if (!widget.completedModuleIds.contains(item.id)) {
                              activeModule = item;
                              break;
                            }
                          }
                          activeModule ??= section.modules.isEmpty
                              ? null
                              : section.modules.first;
                        }
                        return _LessonLine(
                          index: i + 1,
                          title: section.title,
                          done:
                              i < currentIndex ||
                              (current < 0 && i < sections.length),
                          current: i == currentIndex && current >= 0,
                          last: i == sections.length - 1,
                          germs: 0,
                          onLocked: () => _toast(
                            i < currentIndex
                                ? context.tr('home.lesson_already_done')
                                : context.tr('home.finish_current_lesson'),
                          ),
                          onAfterCinematic:
                              activeModule == null || widget.course == null
                              ? null
                              : () => _openLessonDrawer(
                                  section: section,
                                  module: activeModule!,
                                  sectionIndex: i + 1,
                                ),
                          onGerms: () => showGermsSheet(context, ref),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: MaquetteLayout.sectionGap),
        NeoChip(
          wide: true,
          signal: true,
          icon: Icons.warning_amber_rounded,
          label: context.tr('home.report_difficulty'),
          onTap: () => showMaquetteLearnerHelpDrawer(context),
        ),
        HomeQuoteFooter(quote: widget.quote, author: widget.quoteAuthor),
      ],
    );
  }

  void _openLessonDrawer({
    required SectionModel section,
    required ModuleModel module,
    required int sectionIndex,
  }) {
    final course = widget.course!;
    showMaquetteLessonDrawer(
      context,
      moduleLabel: context.tr(
        'home.module_named',
        namedArgs: {'number': '$sectionIndex', 'title': section.title},
      ),
      title: module.title,
      subtitle: context.tr('home.lesson_preview_hint'),
      durationSeconds:
          module.durationMinutes != null && module.durationMinutes! > 0
          ? module.durationMinutes! * 60
          : 0,
      germsReward: 0,
      onOpenLesson: () => context.push(
        RoutePaths.moduleDetailPath(
          course.id,
          module.id,
          sectionId: section.id,
        ),
      ),
      onValidateLesson: () => _validateLesson(
        section: section,
        module: module,
        sectionIndex: sectionIndex,
        germsReward: 0,
      ),
    );
  }
}

class _LessonLine extends StatelessWidget {
  const _LessonLine({
    required this.index,
    required this.title,
    required this.done,
    required this.current,
    required this.last,
    required this.germs,
    required this.onLocked,
    this.onAfterCinematic,
    required this.onGerms,
  });

  final int index;
  final String title;
  final bool done;
  final bool current;
  final bool last;
  final int germs;
  final VoidCallback onLocked;
  final VoidCallback? onAfterCinematic;
  final VoidCallback onGerms;

  @override
  Widget build(BuildContext context) {
    if (current) {
      return GestureDetector(
        onTap: onAfterCinematic == null
            ? null
            : () async {
                final box = context.findRenderObject() as RenderBox?;
                final rect = box != null && box.hasSize
                    ? box.localToGlobal(Offset.zero) & box.size
                    : Rect.fromCenter(
                        center: MediaQuery.sizeOf(context).center(Offset.zero),
                        width: 140,
                        height: 48,
                      );
                await runMaquetteContinueCinematic(
                  context,
                  buttonRect: rect,
                  onComplete: onAfterCinematic!,
                );
              },
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F9FF),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
            boxShadow: const [
              BoxShadow(color: Color(0xFF93C5FD), offset: Offset(0, 3)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  NeoDay(
                    label: '',
                    value: '$index',
                    today: true,
                    showLabel: false,
                    diameter: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$index. $title',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        height: 1.25,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  GestureDetector(
                    onTap: onGerms,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.add_circle,
                          size: 13,
                          color: Color(0xFFFFB804),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          germs > 0 ? '+$germs Germs' : 'Germs',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1758A6),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.help_outline,
                          size: 12,
                          color: Color(0xFF5B6A70),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  ContinueButton(
                    maquetteCinematic: onAfterCinematic != null,
                    onAfterCinematic: onAfterCinematic,
                    onPressed: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
    return InkWell(
      onTap: onLocked,
      child: Opacity(
        opacity: done ? 0.85 : 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              NeoDay(
                label: '',
                value: '$index',
                done: done,
                showLabel: false,
                diameter: 22,
                icon: !done && last
                    ? Icons.workspace_premium
                    : (!done ? Icons.lock : null),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$index. $title',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    decoration: done ? TextDecoration.lineThrough : null,
                    height: 1.25,
                    color: done
                        ? const Color(0xFF5B6A70)
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ),
              NeoChip(
                label: context.tr(
                  done ? 'home.lesson_done' : 'home.lesson_upcoming',
                ),
                done: done,
                locked: !done,
                compact: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
