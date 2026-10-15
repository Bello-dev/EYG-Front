import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../reporting/widgets/neo_report_body.dart';
import '../../reporting/widgets/report_review_layout.dart';
import '../supervision_providers.dart';

enum _ReviewFilter { pending, approved, rejected, all }

/// Rapports du secteur à relire (chef, directeur régional, admin).
class SectorReportsView extends ConsumerStatefulWidget {
  const SectorReportsView({super.key, this.mentorId, this.mentorName});

  final String? mentorId;
  final String? mentorName;

  @override
  ConsumerState<SectorReportsView> createState() => _SectorReportsViewState();
}

class _SectorReportsViewState extends ConsumerState<SectorReportsView> {
  var _filter = _ReviewFilter.pending;
  var _query = '';

  bool _keep(Map<String, dynamic> row) {
    final status = '${row['status'] ?? ''}';
    final okFilter = switch (_filter) {
      _ReviewFilter.pending => reportNeedsReview(row),
      _ReviewFilter.approved => status == 'APPROVED',
      _ReviewFilter.rejected => status == 'REJECTED',
      _ReviewFilter.all => true,
    };
    if (!okFilter) return false;
    if (_query.isEmpty) return true;
    final hay = '${row['mentorName'] ?? row['mentor_name'] ?? ''} ${row['weekStartDate'] ?? row['week_start_date'] ?? ''}'.toLowerCase();
    return hay.contains(_query.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(sectorReportsProvider(widget.mentorId));
    final rows = async.valueOrNull ?? const <Map<String, dynamic>>[];
    final pending = rows.where(reportNeedsReview).length;
    final visible = rows.where(_keep).toList();
    return NeoPageScaffold(
      eyebrow: 'Relecture',
      title: widget.mentorName == null ? 'Rapports du secteur' : 'Rapports de ${widget.mentorName}',
      subtitle: rows.isEmpty ? null : '$pending à valider · ${rows.length} au total',
      navIndex: 1,
      onRefresh: () async {
        ref.invalidate(sectorReportsProvider(widget.mentorId));
        await ref.read(sectorReportsProvider(widget.mentorId).future);
      },
      children: [
        if (async.isLoading && rows.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && rows.isEmpty)
          NeoErrorState(message: '${async.error}', onRetry: () => ref.invalidate(sectorReportsProvider(widget.mentorId)))
        else ...[
          if (widget.mentorId == null) NeoSearchField(hint: 'Mentore ou date…', onChanged: (v) => setState(() => _query = v.trim())),
          NeoFilterChips<_ReviewFilter>(
            value: _filter,
            options: {
              _ReviewFilter.pending: 'À valider ($pending)',
              _ReviewFilter.approved: 'Approuvés',
              _ReviewFilter.rejected: 'Rejetés',
              _ReviewFilter.all: 'Tous',
            },
            onChanged: (v) => setState(() => _filter = v),
          ),
          if (visible.isEmpty)
            NeoEmptyState(
              icon: Icons.fact_check_outlined,
              title: _filter == _ReviewFilter.pending ? 'Tout est relu' : 'Aucun rapport',
              message: _filter == _ReviewFilter.pending ? 'Aucun rapport n’attend votre validation.' : 'Aucun rapport pour ce filtre.',
            )
          else
            NeoCard(
              child: Column(
                children: [
                  for (var i = 0; i < visible.length; i++)
                    Builder(
                      builder: (context) {
                        final report = reportFromDashboard(visible[i]);
                        final present = report.sessions.where((s) => s.status == 'PRESENT').length;
                        return NeoListRow(
                          leading: NeoInitials(report.mentorName ?? '?'),
                          title: report.mentorName ?? 'Mentore',
                          subtitle: [
                            reportDateLabel(report),
                            if (report.sessions.isNotEmpty) '$present/${report.sessions.length} présentes',
                            if (report.proofs.isNotEmpty) '${report.proofs.length} photo(s)',
                          ].join(' · '),
                          trailing: NeoStatusPill(label: reportStatusLabel(report.status), tone: reportStatusTone(report.status)),
                          showDivider: i < visible.length - 1,
                          onTap: () => context.push(RoutePaths.reviewReportPath(report.id)),
                        );
                      },
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
