import 'package:easy_localization/easy_localization.dart';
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
      final response = await ref
          .read(apiClientProvider)
          .get(ApiEndpoints.v2Home);
      if (!mounted) return;
      final data = Map<String, dynamic>.from(response.data as Map);
      final panel = Map<String, dynamic>.from(
        data['mentorHome'] as Map? ?? data['mentor_home'] as Map? ?? {},
      );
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
    final reports = [...state.myReports]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final reportDue =
        '${_today?['actionCode'] ?? _today?['action_code'] ?? ''}' ==
            'report' &&
        !_hasReportForCurrentWeek(reports);
    final menteeCount =
        (_today?['menteeCount'] as num?)?.toInt() ??
        (_today?['mentee_count'] as num?)?.toInt();
    final reward =
        (_today?['reportRewardGerms'] as num?)?.toInt() ??
        (_today?['report_reward_germs'] as num?)?.toInt() ??
        0;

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
                    Expanded(
                      child: Text(
                        context.tr('home.report_history'),
                        style: const TextStyle(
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
                      label: context.tr('home.new_report'),
                      onPressed: () => showMaquetteReportDrawer(
                        context,
                        ref,
                        rewardGerms: reward,
                        onSubmitted: _refresh,
                      ),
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
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: Color(0xFF5B6A70),
                      ),
                    ),
                  )
                else ...[
                  if (reportDue) ...[
                    GestureDetector(
                      onTap: () => showMaquetteReportDrawer(
                        context,
                        ref,
                        rewardGerms: reward,
                        onSubmitted: _refresh,
                      ),
                      child: _PendingReportRow(menteeCount: menteeCount),
                    ),
                    if (reports.isNotEmpty) const SizedBox(height: 8),
                  ],
                  if (reports.isEmpty && !reportDue)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        context.tr('home.no_submitted_report'),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: Color(0xFF5B6A70),
                        ),
                      ),
                    ),
                  for (final (index, week) in _groupByWeek(
                    reports,
                  ).indexed) ...[
                    if (index > 0 || reportDue) const SizedBox(height: 8),
                    _WeekReportRow(
                      week: week,
                      onTap: () => week.reports.length == 1
                          ? context.push(
                              RoutePaths.reportDetailPath(
                                week.reports.first.id,
                              ),
                            )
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
                  context.tr(
                    'home.pending_report_week',
                    namedArgs: {'week': '$week'},
                  ),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: Color(0xFF0A2540),
                  ),
                ),
                Text(
                  beneficiaries == null
                      ? context.tr('home.before_sunday_short')
                      : context.tr(
                          'home.before_sunday_mentees',
                          namedArgs: {'count': '$beneficiaries'},
                        ),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFEC5B27),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          NeoChip(
            label: context.tr('home.analytics_pending'),
            alert: true,
            compact: true,
          ),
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

  int get meetings =>
      {for (final report in reports) _day(_sessionDate(report))}.length;

  int get presentMentees => {
    for (final report in reports)
      for (final session in report.sessions)
        if (session.status == 'PRESENT') session.menteeId,
  }.length;

  String get note {
    for (final report in reports) {
      final text = (report.highlights ?? report.summary ?? report.notes ?? '')
          .trim();
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String statusLabel(BuildContext context) {
    if (validated) return context.tr('home.report_status_validated');
    if (reports.any((r) => r.status == 'FLAGGED_AUTO')) {
      return context.tr('home.report_status_flagged');
    }
    if (reports.any((r) => r.status == 'APPROVED')) {
      return context.tr('home.report_status_sent');
    }
    if (reports.every((r) => r.status == 'REJECTED')) {
      return context.tr('home.report_status_rejected');
    }
    return context.tr('home.report_status_in_progress');
  }

  bool get validated => reports.any(
    (r) => r.status == 'APPROVED' && (r.reviewerName?.isNotEmpty ?? false),
  );
}

DateTime _sessionDate(ReportModel report) =>
    report.weekStartDate ?? report.createdAt;

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

List<_ReportWeek> _groupByWeek(List<ReportModel> reports) {
  final byWeek = <DateTime, List<ReportModel>>{};
  for (final report in reports) {
    byWeek
        .putIfAbsent(maquetteWeekStart(_sessionDate(report)), () => [])
        .add(report);
  }
  final mondays = byWeek.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final monday in mondays) _ReportWeek(monday, byWeek[monday]!)];
}

void _showWeekSessions(BuildContext context, _ReportWeek week) {
  final reports = [...week.reports]
    ..sort((a, b) => _sessionDate(a).compareTo(_sessionDate(b)));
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
              Expanded(
                child: Text(
                  context.tr('home.weekly_report'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: Color(0xFF1758A6),
                  ),
                ),
              ),
              const MaquetteDrawerIconClose(),
            ],
          ),
          Text(
            context.tr(
              'home.week_sessions',
              namedArgs: {
                'week': '${maquetteIsoWeekNumber(week.monday)}',
                'count': '${week.meetings}',
              },
            ),
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: Color(0xFF0A2540),
            ),
          ),
          Text(
            context.tr(
              'home.week_present_mentees',
              namedArgs: {'count': '${week.presentMentees}'},
            ),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.4,
              color: Color(0xFF5B6A70),
            ),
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
    final format = [
      if (mode.isNotEmpty) mode,
      if (duration.isNotEmpty) duration,
    ].join(' · ');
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
            boxShadow: const [
              BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    'home.session_on_date',
                    namedArgs: {
                      'date': DateFormat.yMd(
                        context.locale.toLanguageTag(),
                      ).format(date),
                      'format': format.isNotEmpty ? ' · $format' : '',
                    },
                  ),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: Color(0xFF0A2540),
                  ),
                ),
              ),
              Text(
                context.tr(
                  'home.present_count',
                  namedArgs: {'count': '$present'},
                ),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  color: Color(0xFF259F4A),
                ),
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
    final title = context.tr(
      'home.report_week_title',
      namedArgs: {
        'week': '${maquetteIsoWeekNumber(week.monday)}',
        'count': '$meetings',
      },
    );
    final note = week.note;
    final subtitle = note.isEmpty
        ? context.tr(
            'home.report_week_attendance',
            namedArgs: {'count': '$present'},
          )
        : context.tr(
            'home.report_week_attendance_note',
            namedArgs: {'count': '$present', 'note': note},
          );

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
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        color: Color(0xFF5B6A70),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              NeoChip(
                label: week.statusLabel(context),
                done: week.validated,
                compact: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool _hasReportForCurrentWeek(List<ReportModel> reports) {
  final monday = maquetteWeekStart(DateTime.now());
  return reports.any(
    (report) => maquetteWeekStart(_sessionDate(report)) == monday,
  );
}
