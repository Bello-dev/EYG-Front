import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/neo/neo.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../hq_common.dart';

/// Détail des séances et indicateurs de suivi (reprend l’ancienne analytique).
class HqSessionsView extends ConsumerWidget {
  const HqSessionsView({super.key});

  void _refresh(WidgetRef ref) {
    ref
      ..invalidate(adminSessionAnalyticsProvider)
      ..invalidate(adminAnalyticsProvider)
      ..invalidate(adminPerformanceTrendsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(adminSessionAnalyticsProvider);
    final kpis = ref.watch(adminAnalyticsProvider);
    final trends = ref.watch(adminPerformanceTrendsProvider);
    return NeoPageScaffold(
      eyebrow: context.tr('admin.analytics_title'),
      title: context.tr('admin.sessions_title'),
      navIndex: 1,
      onRefresh: () async => _refresh(ref),
      children: [
        OutlinedButton.icon(
          onPressed: () => context.push('/review/mentoring-analytics'),
          icon: const Icon(Icons.groups_outlined),
          label: Text(context.tr('mentor_activity.title')),
        ),
        kpis.when(
          loading: () => const NeoLoadingState(),
          error: (e, _) =>
              NeoErrorState(message: '$e', onRetry: () => _refresh(ref)),
          data: (k) => NeoStatGrid(
            columns: 3,
            tiles: [
              NeoStatTile(
                value: '${k.activeMentors28d}',
                label: context.tr('admin.kpi_active_mentors'),
                icon: Icons.groups,
              ),
              NeoStatTile(
                value: '${k.certifiedMentors}/${k.totalMentors}',
                label: context.tr('admin.kpi_certified'),
                color: NeoColors.green,
                icon: Icons.verified,
              ),
              NeoStatTile(
                value: '${k.totalMentees}',
                label: context.tr('admin.kpi_mentees'),
                icon: Icons.school,
              ),
              NeoStatTile(
                value:
                    '${(k.reportSubmissionRate * (k.reportSubmissionRate <= 1 ? 100 : 1)).round()}%',
                label: context.tr('admin.kpi_submission_rate'),
                icon: Icons.description_outlined,
              ),
              NeoStatTile(
                value:
                    '${(k.approvalRate * (k.approvalRate <= 1 ? 100 : 1)).round()}%',
                label: context.tr('admin.kpi_approval_rate'),
                color: NeoColors.green,
                icon: Icons.task_alt,
              ),
              NeoStatTile(
                value: '${k.dropoutRisksPending}',
                label: context.tr('admin.kpi_dropout_risks'),
                color: NeoColors.accent,
                icon: Icons.warning_amber_rounded,
              ),
            ],
          ),
        ),
        sessions.when(
          loading: () => const SizedBox.shrink(),
          error: (e, _) =>
              NeoErrorState(message: '$e', onRetry: () => _refresh(ref)),
          data: (s) => _SessionsBody(data: s),
        ),
        trends.when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
          data: (t) => _TrendsCard(trends: t),
        ),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoSectionTitle(
                context.tr('admin.exports_csv'),
                icon: Icons.file_download_outlined,
              ),
              const SizedBox(height: 4),
              Text(context.tr('admin.exports_csv_hint'), style: NeoText.muted),
              const SizedBox(height: 8),
              const HqExportChips(),
            ],
          ),
        ),
      ],
    );
  }
}

class _SessionsBody extends StatelessWidget {
  const _SessionsBody({required this.data});

  final SessionAnalyticsModel data;

  @override
  Widget build(BuildContext context) {
    final type = data.byType;
    final typeTotal = (type.inPerson + type.remote).clamp(1, 1 << 30);
    final maxWeek = data.byWeek.fold<int>(
      1,
      (m, w) => w.count > m ? w.count : m,
    );
    final mentors = [...data.byMentor]
      ..sort((a, b) => b.sessions.compareTo(a.sessions));
    final maxMentor = mentors.fold<int>(
      1,
      (m, r) => r.sessions > m ? r.sessions : m,
    );
    return Column(
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoSectionTitle(
                context.tr('admin.sessions_title'),
                icon: Icons.event_available,
                trailing: Text(
                  '${data.totalSessions}',
                  style: NeoText.heading.copyWith(color: NeoColors.primary),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr(
                  'admin.average_attendance',
                  namedArgs: {
                    'percent':
                        '${(data.attendanceRate * (data.attendanceRate <= 1 ? 100 : 1)).round()}',
                  },
                ),
                style: NeoText.muted,
              ),
              const SizedBox(height: 10),
              _bar(
                context.tr('admin.in_person'),
                type.inPerson,
                type.inPerson / typeTotal,
                NeoColors.primary,
              ),
              _bar(
                context.tr('admin.remote'),
                type.remote,
                type.remote / typeTotal,
                NeoColors.green,
              ),
            ],
          ),
        ),
        if (data.byWeek.isNotEmpty) ...[
          const SizedBox(height: MaquetteLayout.sectionGap),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(
                  context.tr('admin.by_week'),
                  icon: Icons.calendar_view_week,
                ),
                const SizedBox(height: 8),
                for (final week in data.byWeek)
                  _bar(
                    context.tr(
                      'admin.week_of',
                      namedArgs: {
                        'date': DateFormat(
                          'd MMM',
                          context.locale.toString(),
                        ).format(week.weekStart.toLocal()),
                      },
                    ),
                    week.count,
                    week.count / maxWeek,
                    NeoColors.primary,
                    suffix: '${week.totalHours.round()} h',
                  ),
              ],
            ),
          ),
        ],
        if (mentors.isNotEmpty) ...[
          const SizedBox(height: MaquetteLayout.sectionGap),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(
                  context.tr('admin.by_mentor'),
                  icon: Icons.person_outline,
                ),
                const SizedBox(height: 8),
                for (final m in mentors.take(15))
                  _bar(
                    m.mentorName,
                    m.sessions,
                    m.sessions / maxMentor,
                    NeoColors.amber,
                    suffix: '${m.hours.round()} h',
                  ),
              ],
            ),
          ),
        ],
        if (data.byLocation.isNotEmpty) ...[
          const SizedBox(height: MaquetteLayout.sectionGap),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(
                  context.tr('admin.by_location'),
                  icon: Icons.place_outlined,
                ),
                const SizedBox(height: 4),
                for (final l in data.byLocation)
                  NeoListRow(
                    title: l.location,
                    trailing: NeoStatusPill(
                      label: context.tr(
                        'admin.sessions_count',
                        namedArgs: {'count': '${l.sessions}'},
                      ),
                      tone: NeoTone.info,
                    ),
                    showDivider: l != data.byLocation.last,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _bar(
    String label,
    int value,
    double ratio,
    Color color, {
    String? suffix,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NeoText.strong.copyWith(fontSize: 11.5),
              ),
            ),
            Text(
              suffix == null ? '$value' : '$value · $suffix',
              style: NeoText.muted.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 3),
        NeoBar3DTrack(progress: ratio, color: color, height: 10),
      ],
    ),
  );
}

class _TrendsCard extends StatelessWidget {
  const _TrendsCard({required this.trends});

  final PerformanceTrendModel trends;

  @override
  Widget build(BuildContext context) {
    final series = {
      context.tr('admin.reports_title'): trends.reportsTrend,
      context.tr('admin.sessions_title'): trends.sessionsTrend,
      context.tr('admin.mentees_title'): trends.menteesTrend,
      context.tr('admin.risks_title'): trends.risksTrend,
    }..removeWhere((_, points) => points.isEmpty);
    if (series.isEmpty) return const SizedBox.shrink();
    return NeoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NeoSectionTitle(
            context.tr('admin.trends_section'),
            icon: Icons.trending_up,
          ),
          const SizedBox(height: 4),
          for (final entry in series.entries)
            NeoListRow(
              title: entry.key,
              subtitle: context.tr(
                'admin.latest_point',
                namedArgs: {
                  'date': DateFormat(
                    'd MMM',
                    context.locale.toString(),
                  ).format(entry.value.last.date.toLocal()),
                },
              ),
              trailing: Text(
                entry.value.last.value.round().toString(),
                style: NeoText.heading.copyWith(color: NeoColors.primary),
              ),
              showDivider: entry.key != series.keys.last,
            ),
        ],
      ),
    );
  }
}
