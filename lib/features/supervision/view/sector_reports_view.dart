import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../reporting/model/report_model.dart';
import '../../reporting/widgets/neo_report_body.dart';
import '../../reporting/widgets/report_review_layout.dart';
import '../supervision_providers.dart';

enum ReviewFilter { all, pending, approved, rejected }

enum _Period { all, today, week, month, day, range }

/// Rapports du réseau (admin) ou de l’équipe suivie (chef) : récents d’abord,
/// recherche par personne, filtres de période et de statut.
class SectorReportsView extends ConsumerStatefulWidget {
  const SectorReportsView({
    super.key,
    this.mentorId,
    this.mentorName,
    this.initialFilter = ReviewFilter.all,
  });

  final String? mentorId;
  final String? mentorName;
  final ReviewFilter initialFilter;

  @override
  ConsumerState<SectorReportsView> createState() => _SectorReportsViewState();
}

class _Row {
  const _Row(this.report, this.raw, this.date);

  final ReportModel report;
  final Map<String, dynamic> raw;
  final DateTime date;
}

class _SectorReportsViewState extends ConsumerState<SectorReportsView> {
  late var _filter = widget.initialFilter;
  var _period = _Period.all;
  var _query = '';
  DateTime? _day;
  DateTimeRange? _range;

  DateTime _onlyDate(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _inPeriod(DateTime date) {
    final today = _onlyDate(DateTime.now());
    final d = _onlyDate(date.toLocal());
    return switch (_period) {
      _Period.all => true,
      _Period.today => d == today,
      _Period.week =>
        !d.isBefore(today.subtract(const Duration(days: 6))) &&
            !d.isAfter(today),
      _Period.month => d.year == today.year && d.month == today.month,
      _Period.day => _day != null && d == _onlyDate(_day!),
      _Period.range =>
        _range != null &&
            !d.isBefore(_onlyDate(_range!.start)) &&
            !d.isAfter(_onlyDate(_range!.end)),
    };
  }

  bool _matches(_Row row) {
    final status = row.report.status;
    final okStatus = switch (_filter) {
      ReviewFilter.all => true,
      ReviewFilter.pending => !reviewedStatuses.contains(status),
      ReviewFilter.approved => status == 'APPROVED',
      ReviewFilter.rejected => status == 'REJECTED',
    };
    if (!okStatus || !_inPeriod(row.date)) return false;
    if (_query.isEmpty) return true;
    final hay = [
      row.report.mentorName ?? '',
      '${row.raw['mentorCity'] ?? row.raw['mentor_city'] ?? ''}',
      for (final s in row.report.sessions) s.menteeName ?? '',
      row.report.notes ?? '',
      reportDateLabel(row.report),
    ].join(' ').toLowerCase();
    return _query.toLowerCase().split(RegExp(r'\s+')).every(hay.contains);
  }

  Future<void> _pickPeriod(_Period period) async {
    final now = DateTime.now();
    if (period == _Period.day) {
      final picked = await showDatePicker(
        context: context,
        initialDate: _day ?? now,
        firstDate: DateTime(2023),
        lastDate: now,
      );
      if (picked == null) return;
      setState(() {
        _day = picked;
        _period = _Period.day;
      });
      return;
    }
    if (period == _Period.range) {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2023),
        lastDate: now,
        initialDateRange:
            _range ??
            DateTimeRange(
              start: now.subtract(const Duration(days: 30)),
              end: now,
            ),
      );
      if (picked == null) return;
      setState(() {
        _range = picked;
        _period = _Period.range;
      });
      return;
    }
    setState(() => _period = period);
  }

  String _dayHeader(DateTime date) {
    final today = _onlyDate(DateTime.now());
    final d = _onlyDate(date.toLocal());
    if (d == today) return context.tr('common.today');
    if (d == today.subtract(const Duration(days: 1))) {
      return context.tr('common.yesterday');
    }
    final label = DateFormat(
      'EEEE d MMMM yyyy',
      context.locale.toString(),
    ).format(d);
    return '${label[0].toUpperCase()}${label.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(sectorReportsProvider(widget.mentorId));
    final rawRows = async.valueOrNull ?? const <Map<String, dynamic>>[];
    final rows =
        [
          for (final raw in rawRows)
            () {
              final report = reportFromDashboard(raw);
              return _Row(
                report,
                raw,
                report.weekStartDate ?? report.createdAt,
              );
            }(),
        ]..sort((a, b) {
          final byDate = b.date.compareTo(a.date);
          return byDate != 0
              ? byDate
              : b.report.createdAt.compareTo(a.report.createdAt);
        });
    final pending = rows
        .where((r) => !reviewedStatuses.contains(r.report.status))
        .length;
    final visible = rows.where(_matches).toList();

    final periodLabels = <_Period, String>{
      _Period.all: context.tr('admin.certificates_period_all'),
      _Period.today: context.tr('common.today'),
      _Period.week: context.tr('admin.certificates_period_week'),
      _Period.month: context.tr('admin.certificates_period_month'),
      _Period.day: _period == _Period.day && _day != null
          ? DateFormat('d MMM yyyy', context.locale.toString()).format(_day!)
          : context.tr('admin.certificates_period_day'),
      _Period.range: _period == _Period.range && _range != null
          ? '${DateFormat('d MMM', context.locale.toString()).format(_range!.start)} → ${DateFormat('d MMM', context.locale.toString()).format(_range!.end)}'
          : context.tr('admin.certificates_period_range'),
    };

    final children = <Widget>[];
    String? lastHeader;
    for (final row in visible) {
      final header = _dayHeader(row.date);
      if (header != lastHeader) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 2, left: 2),
            child: Text(
              header,
              style: NeoText.eyebrow.copyWith(color: NeoColors.primary),
            ),
          ),
        );
        lastHeader = header;
      }
      children.add(_ReportCard(row: row));
    }

    return NeoPageScaffold(
      eyebrow: context.tr('admin.reports_title'),
      title: widget.mentorName == null
          ? context.tr('admin.sector_reports_title')
          : context.tr(
              'admin.sector_reports_for',
              namedArgs: {'name': widget.mentorName!},
            ),
      subtitle: rows.isEmpty
          ? null
          : context.tr(
              'admin.sector_reports_summary',
              namedArgs: {'count': '${rows.length}', 'pending': '$pending'},
            ),
      navIndex: 0,
      onRefresh: () async {
        ref.invalidate(sectorReportsProvider(widget.mentorId));
        await ref.read(sectorReportsProvider(widget.mentorId).future);
      },
      children: [
        if (async.isLoading && rows.isEmpty)
          NeoLoadingState(label: context.tr('admin.sector_reports_loading'))
        else if (async.hasError && rows.isEmpty)
          NeoErrorState(
            message: '${async.error}',
            onRetry: () =>
                ref.invalidate(sectorReportsProvider(widget.mentorId)),
          )
        else ...[
          NeoSearchField(
            hint: context.tr('admin.reports_search_hint'),
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
          NeoCard(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoFieldLabel(context.tr('admin.sector_reports_period')),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in periodLabels.entries)
                      NeoChip(
                        label: entry.value,
                        icon:
                            entry.key == _Period.day ||
                                entry.key == _Period.range
                            ? Icons.event
                            : null,
                        primary: entry.key == _period,
                        compact: true,
                        onTap: () => _pickPeriod(entry.key),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                NeoFieldLabel(context.tr('admin.courses_status')),
                NeoFilterChips<ReviewFilter>(
                  value: _filter,
                  options: {
                    ReviewFilter.all: context.tr(
                      'admin.users_filter_all_statuses',
                    ),
                    ReviewFilter.pending: context.tr(
                      'admin.sector_reports_pending',
                      namedArgs: {'count': '$pending'},
                    ),
                    ReviewFilter.approved: context.tr(
                      'reporting.status_approved',
                    ),
                    ReviewFilter.rejected: context.tr(
                      'reporting.status_rejected',
                    ),
                  },
                  onChanged: (v) => setState(() => _filter = v),
                ),
              ],
            ),
          ),
          Text(
            context.tr(
              'admin.sector_reports_visible',
              namedArgs: {'count': '${visible.length}'},
            ),
            style: NeoText.muted.copyWith(fontWeight: FontWeight.w700),
          ),
          if (visible.isEmpty)
            NeoEmptyState(
              icon: Icons.manage_search,
              title: context.tr('admin.report_empty'),
              message: context.tr('admin.sector_reports_empty_hint'),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
        ],
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.row});

  final _Row row;

  @override
  Widget build(BuildContext context) {
    final report = row.report;
    final city = '${row.raw['mentorCity'] ?? row.raw['mentor_city'] ?? ''}';
    final present = report.sessions
        .where((s) => s.status == 'PRESENT')
        .map((s) => s.menteeName ?? '')
        .where((n) => n.isNotEmpty)
        .toList();
    final presentCount =
        (row.raw['presentCount'] ?? row.raw['present_count'] ?? present.length)
            as num;
    final total =
        (row.raw['sessionCount'] ??
                row.raw['session_count'] ??
                report.sessions.length)
            as num;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push(RoutePaths.reviewReportPath(report.id)),
        child: NeoCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  NeoInitials(
                    report.mentorName ?? '?',
                    photoUrl: report.mentorPhotoUrl,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.mentorName ??
                              context.tr('admin.unknown_mentor'),
                          style: NeoText.strong,
                        ),
                        Text(
                          [
                            if (city.isNotEmpty) city,
                            reportDateLabel(report),
                          ].join(' · '),
                          style: NeoText.muted,
                        ),
                      ],
                    ),
                  ),
                  NeoStatusPill(
                    label: reportStatusLabel(report.status),
                    tone: reportStatusTone(report.status),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  NeoStatusPill(
                    label: context.tr(
                      'reporting.present_count',
                      namedArgs: {
                        'present': '$presentCount',
                        'total': '$total',
                      },
                    ),
                    tone: NeoTone.info,
                  ),
                  if (report.proofs.isNotEmpty)
                    NeoStatusPill(
                      label: context.tr(
                        'reporting.photo_count',
                        namedArgs: {'count': '${report.proofs.length}'},
                      ),
                    ),
                  if (row.raw['isProxySubmission'] == true ||
                      row.raw['is_proxy_submission'] == true)
                    NeoStatusPill(
                      label: context.tr('admin.sector_reports_proxy'),
                      tone: NeoTone.warning,
                    ),
                  if ((report.reviewerName ?? '').isNotEmpty)
                    NeoStatusPill(
                      label: context.tr(
                        'admin.sector_reports_reviewed_by',
                        namedArgs: {'name': '${report.reviewerName}'},
                      ),
                      tone: NeoTone.success,
                    ),
                ],
              ),
              if (present.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'admin.sector_reports_present_names',
                    namedArgs: {'names': present.join(', ')},
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: NeoText.muted,
                ),
              ],
              if ((report.notes ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '« ${report.notes!.trim()} »',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: NeoText.body.copyWith(
                    fontSize: 11.5,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
