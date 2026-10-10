import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../../trainning/model/training_models.dart';
import 'home_neo_styles.dart';

class LearnerHome extends ConsumerStatefulWidget {
  const LearnerHome({
    super.key,
    required this.course,
    required this.completedModuleIds,
    this.quote,
    this.quoteAuthor,
    this.progressPercent = 0,
    this.refreshToken = 0,
  });

  final CourseModel? course;
  final Set<String> completedModuleIds;
  final String? quote;
  final String? quoteAuthor;
  final int progressPercent;
  final int refreshToken;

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
      final response = await ref.read(apiClientProvider).get(ApiEndpoints.v2Today);
      if (!mounted) return;
      setState(() => _today = Map<String, dynamic>.from(response.data as Map));
    } catch (_) {}
  }

  Future<void> _joker() async {
    final code = '${_today?['actionCode'] ?? _today?['action_code'] ?? 'practice'}';
    try {
      await ref.read(apiClientProvider).post(ApiEndpoints.v2TodayCredit, data: {'action_code': code, 'use_joker': true});
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final week = (_today?['week'] as List?) ?? const [];
    final streak = (_today?['streak'] as num?)?.toInt() ?? 0;
    final goal = (_today?['weekGoal'] as num?)?.toInt() ?? (_today?['week_goal'] as num?)?.toInt() ?? 5;
    final joker = _today?['jokerAvailable'] == true || _today?['joker_available'] == true;
    final sections = [...?widget.course?.sections]..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final current = sections.indexWhere((section) => section.modules.any((module) => !widget.completedModuleIds.contains(module.id)));
    final currentIndex = sections.isEmpty ? 0 : (current < 0 ? sections.length - 1 : current);
    final doneCount = sections.where((section) => section.modules.isNotEmpty && section.modules.every((module) => widget.completedModuleIds.contains(module.id))).length;
    final total = sections.isNotEmpty ? sections.length : (widget.course?.moduleCount ?? widget.course?.sectionCount ?? 0);
    final percent = sections.isEmpty ? widget.progressPercent.clamp(0, 100) : ((doneCount / sections.length) * 100).round();
    final moduleLabel = total == 0 ? (widget.course?.title ?? '') : 'Module ${sections.isEmpty ? 1 : currentIndex + 1} sur $total';

    return Column(
      children: [
        DemoCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final daysWidth = (constraints.maxWidth - 32 - 24 - 52).clamp(0.0, constraints.maxWidth);
              final diameter = week.isEmpty ? 22.0 : (daysWidth / week.length).clamp(16.0, 27.0);
              return Row(
            children: [
              GestureDetector(
                onTap: () => _toast(streak == 1 ? 'Série active : 1 jour consécutif' : 'Série active : $streak jours consécutifs'),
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
                        DemoDay(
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
              DemoChip(
                icon: Icons.shield,
                iconSize: 13,
                iconColor: const Color(0xFF1758A6),
                compact: true,
                label: joker ? '1' : '0',
                onTap: () => showJokerSheet(context, available: joker, onUse: _joker),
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
            const Icon(Icons.local_fire_department, size: 13, color: Color(0xFF1758A6)),
            const SizedBox(width: 4),
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '$streak jours d\'affilée', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0A2540))),
                    TextSpan(text: ' · Objectif : $goal jours cette semaine'),
                  ],
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w500, color: Color(0xFF5B6A70)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (widget.course != null)
          DemoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CERTIFICATION MENTORE',
                            style: TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: Color(0xFF1758A6)),
                          ),
                          Text(
                            moduleLabel,
                            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 14, height: 1.15, color: Color(0xFF0A2540)),
                          ),
                        ],
                      ),
                    ),
                    DemoChip(label: '$percent%', compact: true),
                  ],
                ),
                const SizedBox(height: 12),
                DemoProgress(value: percent / 100),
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
                    itemBuilder: (context, i) => _LessonLine(
                          index: i + 1,
                          title: sections[i].title,
                          done: i < currentIndex || (current < 0 && i < sections.length),
                          current: i == currentIndex && current >= 0,
                          last: i == sections.length - 1,
                          germs: widget.course?.rewardGerms ?? 0,
                          onLocked: () => _toast(i < currentIndex ? 'Leçon déjà validée.' : 'Complète la leçon en cours pour débloquer celle-ci.'),
                          onContinue: () => _openCurrent(sections[currentIndex]),
                          onGerms: () => showGermsSheet(context),
                        ),
                  ),
                ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 14),
        DemoChip(
          wide: true,
          signal: true,
          icon: Icons.warning_amber_rounded,
          iconSize: 16,
          label: 'Signaler un problème ou une difficulté',
          onTap: () => context.push(RoutePaths.risks),
        ),
        HomeQuoteFooter(quote: widget.quote, author: widget.quoteAuthor),
      ],
    );
  }

  void _openCurrent(SectionModel section) {
    ModuleModel? module;
    for (final item in section.modules) {
      if (!widget.completedModuleIds.contains(item.id)) {
        module = item;
        break;
      }
    }
    module ??= section.modules.isEmpty ? null : section.modules.first;
    if (module == null || widget.course == null) return;
    context.push(RoutePaths.moduleDetailPath(widget.course!.id, module.id, sectionId: section.id));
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
    required this.onContinue,
    required this.onGerms,
  });

  final int index;
  final String title;
  final bool done;
  final bool current;
  final bool last;
  final int germs;
  final VoidCallback onLocked;
  final VoidCallback onContinue;
  final VoidCallback onGerms;

  @override
  Widget build(BuildContext context) {
    if (current) {
      return Container(
        padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F9FF),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
          boxShadow: const [BoxShadow(color: Color(0xFF93C5FD), offset: Offset(0, 3))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DemoDay(label: '', value: '$index', today: true, showLabel: false, diameter: 22),
                const SizedBox(width: 8),
                Expanded(child: Text('$index. $title', style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 13, height: 1.25, color: Color(0xFF0A2540)))),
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
                      Icon(Icons.add_circle, size: 13, color: Color(0xFFFFB804)),
                      SizedBox(width: 4),
                      Text('+$germs Germs', style: TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF1758A6))),
                      SizedBox(width: 2),
                      Icon(Icons.help_outline, size: 12, color: Color(0xFF5B6A70)),
                    ],
                  ),
                ),
                const Spacer(),
                ContinueButton(onPressed: onContinue),
              ],
            ),
          ],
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
            DemoDay(
              label: '',
              value: '$index',
              done: done,
              showLabel: false,
              diameter: 22,
              icon: !done && last ? Icons.workspace_premium : (!done ? Icons.lock : null),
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
                  color: done ? const Color(0xFF5B6A70) : const Color(0xFF94A3B8),
                ),
              ),
            ),
            DemoChip(label: done ? 'Validé' : 'À venir', done: done, locked: !done, compact: true),
          ],
        ),
        ),
      ),
    );
  }
}
