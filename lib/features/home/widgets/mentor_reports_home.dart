import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../../reporting/model/report_model.dart';
import '../../reporting/providers/reporting_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';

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
      setState(() {
        _today = Map<String, dynamic>.from(response.data['today'] as Map? ?? {});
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
        (_today?['mentee_count'] as num?)?.toInt() ??
        _menteeCountFromReports(reports);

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
                      onPressed: () => context.push(RoutePaths.submitReport),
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
                    _PendingReportRow(menteeCount: menteeCount),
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
                  for (var i = 0; i < reports.length; i++) ...[
                    if (i > 0 || reportDue) const SizedBox(height: 8),
                    _SubmittedReportRow(
                      report: reports[i],
                      onTap: () => context.push(RoutePaths.reportDetailPath(reports[i].id)),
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

  int _menteeCountFromReports(List<ReportModel> reports) {
    if (reports.isEmpty) return 0;
    final latest = reports.first;
    if (latest.sessions.isNotEmpty) return latest.sessions.length;
    return latest.sessionsCount;
  }
}

class _PendingReportRow extends StatelessWidget {
  const _PendingReportRow({required this.menteeCount});

  final int menteeCount;

  @override
  Widget build(BuildContext context) {
    final week = _isoWeek(DateTime.now());
    final beneficiaries = menteeCount > 0 ? menteeCount : 1;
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
                  'Avant dimanche · $beneficiaries bénéficiaire${beneficiaries > 1 ? 's' : ''} à renseigner',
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

class _SubmittedReportRow extends StatelessWidget {
  const _SubmittedReportRow({required this.report, required this.onTap});

  final ReportModel report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final week = _reportWeekLabel(report);
    final present = report.sessions.where((s) => s.status == 'PRESENT').length;
    final sessionTotal = report.sessions.isNotEmpty ? report.sessions.length : report.sessionsCount;
    final note = (report.highlights ?? report.summary ?? report.notes ?? '').trim();
    final subtitle = sessionTotal > 0
        ? '$present présent${present > 1 ? 's' : ''}${note.isNotEmpty ? ' · Note : $note' : ''}'
        : (note.isNotEmpty ? note : 'Rapport hebdomadaire');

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
                      week,
                      style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF0A2540)),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 10, color: Color(0xFF5B6A70)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              NeoChip(label: _statusChipLabel(report.status), done: report.status == 'APPROVED', compact: true),
            ],
          ),
        ),
      ),
    );
  }
}

String _reportWeekLabel(ReportModel report) {
  final weekNum = report.weekStartDate != null
      ? _isoWeek(report.weekStartDate!)
      : _isoWeek(report.createdAt);
  final mode = (report.sessionModeLabel ?? 'Rapport').trim();
  final duration = (report.sessionDurationLabel ?? '').trim();
  final suffix = duration.isNotEmpty ? '$mode ($duration)' : mode;
  return 'Semaine $weekNum · $suffix';
}

String _statusChipLabel(String status) {
  return switch (status) {
    'APPROVED' => 'Validé CS',
    'REJECTED' => 'Refusé',
    'PROCESSING' || 'SYNCING' => 'En cours',
    'FLAGGED_AUTO' => 'Signalé',
    _ => 'En attente',
  };
}

int _isoWeek(DateTime date) {
  final thursday = date.add(Duration(days: DateTime.thursday - date.weekday));
  final first = DateTime(thursday.year, 1, 1);
  return 1 + (thursday.difference(first).inDays / 7).floor();
}

bool _hasReportForCurrentWeek(List<ReportModel> reports) {
  final nowWeek = _isoWeek(DateTime.now());
  final year = DateTime.now().year;
  for (final report in reports) {
    if (report.weekStartDate != null) {
      if (_isoWeek(report.weekStartDate!) == nowWeek && report.weekStartDate!.year == year) return true;
      continue;
    }
    final raw = report.week?.toUpperCase() ?? '';
    if (raw.contains('W$nowWeek') || raw.contains('-W${nowWeek.toString().padLeft(2, '0')}')) return true;
    if (_isoWeek(report.createdAt) == nowWeek && report.createdAt.year == year) return true;
  }
  return false;
}
