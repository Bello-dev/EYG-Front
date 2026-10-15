import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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
      eyebrow: 'Analytique',
      title: 'Séances et suivi',
      navIndex: 1,
      onRefresh: () async => _refresh(ref),
      children: [
        kpis.when(
          loading: () => const NeoLoadingState(),
          error: (e, _) => NeoErrorState(message: '$e', onRetry: () => _refresh(ref)),
          data: (k) => NeoStatGrid(
            columns: 3,
            tiles: [
              NeoStatTile(value: '${k.activeMentors28d}', label: 'Mentores actives (28 j)', icon: Icons.groups),
              NeoStatTile(value: '${k.certifiedMentors}/${k.totalMentors}', label: 'Certifiées', color: NeoColors.green, icon: Icons.verified),
              NeoStatTile(value: '${k.totalMentees}', label: 'Bénéficiaires', icon: Icons.school),
              NeoStatTile(value: '${(k.reportSubmissionRate * (k.reportSubmissionRate <= 1 ? 100 : 1)).round()}%', label: 'Rapports envoyés', color: NeoColors.primary, icon: Icons.description_outlined),
              NeoStatTile(value: '${(k.approvalRate * (k.approvalRate <= 1 ? 100 : 1)).round()}%', label: 'Rapports approuvés', color: NeoColors.green, icon: Icons.task_alt),
              NeoStatTile(value: '${k.dropoutRisksPending}', label: 'Risques de décrochage', color: NeoColors.accent, icon: Icons.warning_amber_rounded),
            ],
          ),
        ),
        sessions.when(
          loading: () => const SizedBox.shrink(),
          error: (e, _) => NeoErrorState(message: '$e', onRetry: () => _refresh(ref)),
          data: (s) => _SessionsBody(data: s),
        ),
        trends.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (t) => _TrendsCard(trends: t),
        ),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NeoSectionTitle('Exports CSV', icon: Icons.file_download_outlined),
              const SizedBox(height: 4),
              Text('Fichiers pour Excel ou Google Sheets.', style: NeoText.muted),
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
    final maxWeek = data.byWeek.fold<int>(1, (m, w) => w.count > m ? w.count : m);
    final mentors = [...data.byMentor]..sort((a, b) => b.sessions.compareTo(a.sessions));
    final maxMentor = mentors.fold<int>(1, (m, r) => r.sessions > m ? r.sessions : m);
    return Column(
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoSectionTitle(
                'Séances',
                icon: Icons.event_available,
                trailing: Text('${data.totalSessions}', style: NeoText.heading.copyWith(color: NeoColors.primary)),
              ),
              const SizedBox(height: 4),
              Text('Présence moyenne : ${(data.attendanceRate * (data.attendanceRate <= 1 ? 100 : 1)).round()} %', style: NeoText.muted),
              const SizedBox(height: 10),
              _bar('Présentiel', type.inPerson, type.inPerson / typeTotal, NeoColors.primary),
              _bar('En ligne / WhatsApp', type.remote, type.remote / typeTotal, NeoColors.green),
            ],
          ),
        ),
        if (data.byWeek.isNotEmpty) ...[
          const SizedBox(height: MaquetteLayout.sectionGap),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NeoSectionTitle('Par semaine', icon: Icons.calendar_view_week),
                const SizedBox(height: 8),
                for (final week in data.byWeek)
                  _bar(
                    'Sem. du ${DateFormat('d MMM', 'fr').format(week.weekStart.toLocal())}',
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
                const NeoSectionTitle('Par mentore', icon: Icons.person_outline),
                const SizedBox(height: 8),
                for (final m in mentors.take(15)) _bar(m.mentorName, m.sessions, m.sessions / maxMentor, NeoColors.amber, suffix: '${m.hours.round()} h'),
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
                const NeoSectionTitle('Par lieu', icon: Icons.place_outlined),
                const SizedBox(height: 4),
                for (final l in data.byLocation)
                  NeoListRow(title: l.location, trailing: NeoStatusPill(label: '${l.sessions} séances', tone: NeoTone.info), showDivider: l != data.byLocation.last),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _bar(String label, int value, double ratio, Color color, {String? suffix}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: NeoText.strong.copyWith(fontSize: 11.5))),
                Text(suffix == null ? '$value' : '$value · $suffix', style: NeoText.muted.copyWith(fontWeight: FontWeight.w700)),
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
      'Rapports': trends.reportsTrend,
      'Séances': trends.sessionsTrend,
      'Bénéficiaires': trends.menteesTrend,
      'Signalements': trends.risksTrend,
    }..removeWhere((_, points) => points.isEmpty);
    if (series.isEmpty) return const SizedBox.shrink();
    return NeoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NeoSectionTitle('Tendances sur 28 jours', icon: Icons.trending_up),
          const SizedBox(height: 4),
          for (final entry in series.entries)
            NeoListRow(
              title: entry.key,
              subtitle: 'Dernier point le ${DateFormat('d MMM', 'fr').format(entry.value.last.date.toLocal())}',
              trailing: Text(entry.value.last.value.round().toString(), style: NeoText.heading.copyWith(color: NeoColors.primary)),
              showDivider: entry.key != series.keys.last,
            ),
        ],
      ),
    );
  }
}
