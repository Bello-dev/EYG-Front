import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/theme/app_colors.dart';
import '../model/report_model.dart';
import '../widgets/report_review_layout.dart';
import '../widgets/session_proofs.dart';

class MyReportDetailView extends ConsumerStatefulWidget {
  const MyReportDetailView({super.key, required this.reportId});

  final String reportId;

  @override
  ConsumerState<MyReportDetailView> createState() => _MyReportDetailViewState();
}

class _MyReportDetailViewState extends ConsumerState<MyReportDetailView> {
  ReportModel? _report;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await ref
          .read(reportRepositoryProvider)
          .getMyReport(widget.reportId);
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          tr('reporting.report_detail_title'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: AppColors.background,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _load,
                      child: Text(tr('common.retry')),
                    ),
                  ],
                ),
              ),
            )
          : report == null
          ? const SizedBox.shrink()
          : ReportMessagePage(
              children: [
                Text(
                  report.weekStartDate == null
                      ? tr('reporting.reports_title')
                      : DateFormat.yMMMEd(
                          context.locale.toString(),
                        ).format(report.weekStartDate!),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ReportStatusChip(
                    label: reportStatusLabel(report.status),
                    status: report.status,
                  ),
                ),
                if ((report.notes ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  ReportInfoCard(
                    title: tr('reporting.notes_title'),
                    body: report.notes!.trim(),
                  ),
                ],
                if (report.proofs.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SessionProofGallery(proofs: report.proofs),
                ],
                if (report.sessions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    tr('reporting.sessions_title'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final session in report.sessions)
                    ReportSessionLine(
                      name: (session.menteeName ?? '').trim().isEmpty
                          ? tr('reporting.sessions_title')
                          : session.menteeName!,
                      status: sessionStatusLabel(session.status),
                    ),
                ],
                if ((report.reviewNotes ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ReportInfoCard(
                    title: tr('reporting.review_title'),
                    subtitle: (report.reviewerName ?? '').trim().isEmpty
                        ? null
                        : tr(
                            'reporting.reply_by',
                            namedArgs: {'name': report.reviewerName!.trim()},
                          ),
                    body: report.reviewNotes!.trim(),
                    accent: reportStatusColor(report.status),
                  ),
                ],
              ],
            ),
    );
  }
}
