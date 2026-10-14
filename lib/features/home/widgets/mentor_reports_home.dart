import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../../reporting/model/report_model.dart';
import '../../reporting/providers/reporting_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_drawer.dart';
import 'maquette_layout.dart';
import 'maquette_role_drawers.dart';

/// Mentore certifiée — onglet Rapports (maquette page 5).
class MentorReportsHome extends ConsumerStatefulWidget {
  const MentorReportsHome({super.key, this.refreshToken = 0});

  final int refreshToken;

  @override
  ConsumerState<MentorReportsHome> createState() => _MentorReportsHomeState();
}

class _MentorReportsHomeState extends ConsumerState<MentorReportsHome> {
  Map<String, dynamic>? _today;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(reportingProvider.notifier).loadMyReports();
      _loadToday();
    });
  }

  @override
  void didUpdateWidget(covariant MentorReportsHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      ref.read(reportingProvider.notifier).loadMyReports();
      _loadToday();
    }
  }

  Future<void> _loadToday() async {
    try {
      final response = await ref.read(apiClientProvider).get(ApiEndpoints.v2Home);
      if (!mounted) return;
      final data = Map<String, dynamic>.from(response.data as Map);
      final panel = Map<String, dynamic>.from(data['mentorHome'] as Map? ?? data['mentor_home'] as Map? ?? {});
      setState(() {
        _today = {
          ...Map<String, dynamic>.from(data['today'] as Map? ?? {}),
          if (panel['menteeCount'] != null || panel['mentee_count'] != null)
            'menteeCount': panel['menteeCount'] ?? panel['mentee_count'],
        };
      });
    } catch (_) {}
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(reportingProvider.notifier).loadMyReports(),
      _loadToday(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportingProvider);
    final reports = [...state.myReports]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final reportDue = '${_today?['actionCode'] ?? _today?['action_code'] ?? ''}' == 'report' &&
        !_hasReportForCurrentWeek(reports);
    final menteeCount = (_today?['menteeCount'] as num?)?.toInt() ??
        (_today?['mentee_count'] as num?)?.toInt();
    final reward = (_today?['reportRewardGerms'] as num?)?.toInt() ?? (_today?['report_reward_germs'] as num?)?.toInt() ?? 0;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: MaquetteLayout.scrollPaddingFor(context),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: Text(
                        'Historique des Rapports',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          height: 1.15,
                          color: Color(0xFF0A2540),
                        ),
                      ),
                    ),
                    LedgeButton(
                      compact: true,
                      color: const Color(0xFFEC5B27),
                      ledge: const Color(0xFFB23B10),
                      label: '+ Nouveau rapport',
                      onPressed: () => showMaquetteReportDrawer(context, ref, rewardGerms: reward, onSubmitted: _refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (state.isLoading && reports.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.errorMessage != null && reports.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      state.errorMessage!,
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70)),
                    ),
                  )
                else ...[
                  if (reportDue) ...[
                    GestureDetector(
                      onTap: () => showMaquetteReportDrawer(context, ref, rewardGerms: reward, onSubmitted: _refresh),
                      child: _PendingReportRow(menteeCount: menteeCount),
                    ),
                    if (reports.isNotEmpty) const SizedBox(height: 8),
                  ],
                  if (reports.isEmpty && !reportDue)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Aucun rapport soumis pour le moment.',
                        style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70)),
                      ),
                    ),
                  for (final (index, week) in _groupByWeek(reports).indexed) ...[
                    if (index > 0 || reportDue) const SizedBox(height: 8),
                    _WeekReportRow(
                      week: week,
                      onTap: () => week.reports.length == 1
                          ? context.push(RoutePaths.reportDetailPath(week.reports.first.id))
                          : _showWeekSessions(context, week),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

}

class _PendingReportRow extends StatelessWidget {
  const _PendingReportRow({required this.menteeCount});

  final int? menteeCount;

  @override
  Widget build(BuildContext context) {
    final week = maquetteIsoWeekNumber(DateTime.now());
    final beneficiaries = menteeCount;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFEDD5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Semaine $week · À soumettre',
                  style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF0A2540)),
                ),
                Text(
                  beneficiaries == null
                      ? 'Avant dimanche'
                      : 'Avant dimanche · $beneficiaries bénéficiaire${beneficiaries > 1 ? 's' : ''} à renseigner',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFFEC5B27)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const NeoChip(label: 'En attente', alert: true, compact: true),
        ],
      ),
    );
  }
}

/// Un seul rapport compte par semaine : les séances de la semaine sont regroupées.
class _ReportWeek {
  _ReportWeek(this.monday, this.reports);

  final DateTime monday;
  final List<ReportModel> reports;

  int get meetings => {for (final report in reports) _day(_sessionDate(report))}.length;

  int get presentMentees => {
        for (final report in reports)
          for (final session in report.sessions)
            if (session.status == 'PRESENT') session.menteeId,
      }.length;

  String get note {
    for (final report in reports) {
      final text = (report.highlights ?? report.summary ?? report.notes ?? '').trim();
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String get statusLabel {
    if (reports.any((r) => r.status == 'APPROVED' && (r.reviewerName?.isNotEmpty ?? false))) return 'Validé CS';
    if (reports.any((r) => r.status == 'FLAGGED_AUTO')) return 'Signalé';
    if (reports.any((r) => r.status == 'APPROVED')) return 'Envoyé';
    if (reports.every((r) => r.status == 'REJECTED')) return 'Refusé';
    return 'En cours';
  }

  bool get validated => statusLabel == 'Validé CS';
}

DateTime _sessionDate(ReportModel report) => report.weekStartDate ?? report.createdAt;

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

List<_ReportWeek> _groupByWeek(List<ReportModel> reports) {
  final byWeek = <DateTime, List<ReportModel>>{};
  for (final report in reports) {
    byWeek.putIfAbsent(maquetteWeekStart(_sessionDate(report)), () => []).add(report);
  }
  final mondays = byWeek.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final monday in mondays) _ReportWeek(monday, byWeek[monday]!)];
}

void _showWeekSessions(BuildContext context, _ReportWeek week) {
  final reports = [...week.reports]..sort((a, b) => _sessionDate(a).compareTo(_sessionDate(b)));
  showMaquetteDrawer<void>(
    context,
    builder: (ctx) => MaquetteDrawerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const MaquetteDrawerHandle(),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Rapport hebdomadaire',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.4, color: Color(0xFF1758A6)),
                ),
              ),
              const MaquetteDrawerIconClose(),
            ],
          ),
          Text(
            'Semaine ${maquetteIsoWeekNumber(week.monday)} · ${week.meetings} séances',
            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0A2540)),
          ),
          Text(
            '${week.presentMentees} bénéficiaire${week.presentMentees > 1 ? 's' : ''} présente${week.presentMentees > 1 ? 's' : ''} sur la semaine, comptée${week.presentMentees > 1 ? 's' : ''} une seule fois.',
            style: const TextStyle(fontFamily: 'Inter', fontSize: 12, height: 1.4, color: Color(0xFF5B6A70)),
          ),
          const SizedBox(height: 12),
          for (final report in reports) ...[
            _SessionLine(
              report: report,
              onTap: () {
                Navigator.of(ctx).pop();
                context.push(RoutePaths.reportDetailPath(report.id));
              },
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    ),
  );
}

class _SessionLine extends StatelessWidget {
  const _SessionLine({required this.report, required this.onTap});

  final ReportModel report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = _sessionDate(report);
    final present = report.sessions.where((s) => s.status == 'PRESENT').length;
    final mode = (report.sessionModeLabel ?? '').trim();
    final duration = (report.sessionDurationLabel ?? '').trim();
    final format = [if (mode.isNotEmpty) mode, if (duration.isNotEmpty) duration].join(' · ');
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
            boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 3))],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Séance du ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}'
                  '${format.isNotEmpty ? ' · $format' : ''}',
                  style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF0A2540)),
                ),
              ),
              Text(
                '$present présente${present > 1 ? 's' : ''}',
                style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w800, fontSize: 11, color: Color(0xFF259F4A)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekReportRow extends StatelessWidget {
  const _WeekReportRow({required this.week, required this.onTap});

  final _ReportWeek week;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meetings = week.meetings;
    final present = week.presentMentees;
    final title = 'Semaine ${maquetteIsoWeekNumber(week.monday)} · $meetings séance${meetings > 1 ? 's' : ''}';
    final note = week.note;
    final subtitle = '$present présente${present > 1 ? 's' : ''}${note.isNotEmpty ? ' · Note : $note' : ''}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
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
                      title,
                      style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF0A2540)),
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 10, color: Color(0xFF5B6A70)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              NeoChip(label: week.statusLabel, done: week.validated, compact: true),
            ],
          ),
        ),
      ),
    );
  }
}

bool _hasReportForCurrentWeek(List<ReportModel> reports) {
  final monday = maquetteWeekStart(DateTime.now());
  return reports.any((report) => maquetteWeekStart(_sessionDate(report)) == monday);
}
