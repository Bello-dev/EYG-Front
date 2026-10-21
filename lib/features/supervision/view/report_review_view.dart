import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/neo/neo.dart';
import '../../../core/network/api_exceptions.dart';
import '../../admin/provider/admin_provider.dart';
import '../../reporting/model/report_model.dart';
import '../../reporting/widgets/neo_report_body.dart';
import '../supervision_providers.dart';

/// Relecture 3D d’un rapport : approuver, rejeter ou mentionner avec un commentaire.
class ReportReviewView extends ConsumerStatefulWidget {
  const ReportReviewView({super.key, required this.reportId});

  final String reportId;

  @override
  ConsumerState<ReportReviewView> createState() => _ReportReviewViewState();
}

class _ReportReviewViewState extends ConsumerState<ReportReviewView> {
  ReportModel? _report;
  bool _loading = true;
  bool _sending = false;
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
      final raw = await ref
          .read(adminRepositoryProvider)
          .getSectorReport(widget.reportId);
      if (!mounted) return;
      setState(() {
        _report = reportFromDashboard(raw);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is ApiException ? error.message : '$error';
      });
    }
  }

  Future<void> _decide(String status) async {
    final report = _report;
    if (report == null || _sending) return;
    final (title, hint, color, ledge, label) = switch (status) {
      'APPROVED' => (
        context.tr('admin.report_approve_title'),
        context.tr('admin.report_approve_hint'),
        NeoColors.green,
        NeoColors.ledgeGreen,
        context.tr('admin.report_approve'),
      ),
      'REJECTED' => (
        context.tr('admin.report_reject_title'),
        context.tr('admin.report_reject_hint'),
        NeoColors.accent,
        NeoColors.ledgeOrange,
        context.tr('admin.report_reject'),
      ),
      _ => (
        context.tr('admin.report_mention'),
        context.tr('admin.report_reply_hint'),
        NeoColors.primary,
        NeoColors.ledgeBlue,
        context.tr('admin.report_send'),
      ),
    };
    final text = await showNeoTextPrompt(
      context,
      eyebrow: report.mentorName ?? context.tr('admin.report_fallback'),
      title: title,
      message: context.tr('admin.report_reply_delivery'),
      hint: hint,
      initial: report.reviewNotes ?? '',
      minLength: 2,
      confirmLabel: label,
      color: color,
      ledge: ledge,
    );
    if (text == null || !mounted) return;
    setState(() => _sending = true);
    try {
      final raw = await ref
          .read(adminRepositoryProvider)
          .reviewSectorReport(
            widget.reportId,
            status: status,
            responseText: text,
          );
      ref.invalidate(sectorReportsProvider);
      if (!mounted) return;
      setState(() => _report = reportFromDashboard(raw));
      showMaquetteToast(
        context,
        context.tr('admin.report_reply_sent'),
        icon: Icons.send,
      );
    } catch (error) {
      if (mounted) {
        showMaquetteToast(
          context,
          error is ApiException ? error.message : '$error',
          icon: Icons.error_outline,
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return NeoPageScaffold(
      eyebrow: context.tr('admin.review'),
      title: report?.mentorName ?? context.tr('admin.report_detail_title'),
      navIndex: 1,
      onRefresh: _load,
      bottomBar: report == null
          ? null
          : _sending
          ? const LinearProgressIndicator(minHeight: 4)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: LedgeButton(
                        expand: true,
                        icon: Icons.check,
                        label: context.tr('admin.report_approve'),
                        color: NeoColors.green,
                        ledge: NeoColors.ledgeGreen,
                        onPressed: () => _decide('APPROVED'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: LedgeButton(
                        expand: true,
                        icon: Icons.close,
                        label: context.tr('admin.report_reject'),
                        onPressed: () => _decide('REJECTED'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                NeoChip(
                  label: context.tr('admin.report_mention'),
                  icon: Icons.alternate_email,
                  wide: true,
                  onTap: () => _decide('MENTION'),
                ),
              ],
            ),
      children: [
        if (_loading && report == null)
          NeoLoadingState(label: context.tr('admin.sector_reports_loading'))
        else if (_error != null && report == null)
          NeoErrorState(message: _error!, onRetry: _load)
        else if (report != null)
          NeoReportBody(report: report, showMentor: true),
      ],
    );
  }
}
