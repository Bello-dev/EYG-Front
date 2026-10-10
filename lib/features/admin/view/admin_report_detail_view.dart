import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exceptions.dart';
import '../../../core/theme/app_colors.dart';
import '../../reporting/model/report_model.dart';
import '../../reporting/widgets/report_review_layout.dart';
import '../../reporting/widgets/session_proofs.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';

class AdminReportDetailView extends ConsumerStatefulWidget {
  const AdminReportDetailView({super.key, required this.reportId});

  final String reportId;

  @override
  ConsumerState<AdminReportDetailView> createState() =>
      _AdminReportDetailViewState();
}

class _AdminReportDetailViewState extends ConsumerState<AdminReportDetailView> {
  final _replyController = TextEditingController();
  final _replyFocus = FocusNode();
  Map<String, dynamic>? _report;
  bool _loading = true;
  bool _sending = false;
  bool _composerOpen = false;
  String _pendingStatus = 'MENTION';
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _replyController.dispose();
    _replyFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await ref
          .read(adminRepositoryProvider)
          .getSectorReport(widget.reportId);
      if (!mounted) return;
      setState(() {
        _report = report;
        _replyController.text =
            '${report['reviewNotes'] ?? report['review_notes'] ?? ''}';
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  void _openComposer(String status) {
    setState(() {
      _composerOpen = true;
      _pendingStatus = status;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _replyFocus.requestFocus();
    });
  }

  Future<void> _reply(String status) async {
    final text = _replyController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('admin.report_reply_required'))),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      final report = await ref
          .read(adminRepositoryProvider)
          .reviewSectorReport(
            widget.reportId,
            status: status,
            responseText: text,
          );
      if (!mounted) return;
      setState(() {
        _report = report;
        _sending = false;
        _composerOpen = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('admin.report_reply_sent'))));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          tr('admin.report_detail_title'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _ReportLoadError(message: _error!, onRetry: _load)
          : report == null
          ? const SizedBox.shrink()
          : _ReportBody(
              report: report,
              reply: _replyController,
              replyFocus: _replyFocus,
              sending: _sending,
              composerOpen: _composerOpen,
              onOpenComposer: _openComposer,
              onSend: _sending ? null : () => _reply(_pendingStatus),
            ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({
    required this.report,
    required this.reply,
    required this.replyFocus,
    required this.sending,
    required this.composerOpen,
    required this.onOpenComposer,
    required this.onSend,
  });

  final Map<String, dynamic> report;
  final TextEditingController reply;
  final FocusNode replyFocus;
  final bool sending;
  final bool composerOpen;
  final ValueChanged<String> onOpenComposer;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final status = '${report['status'] ?? ''}';
    final notes = '${report['notes'] ?? ''}'.trim();
    final existingReply =
        '${report['reviewNotes'] ?? report['review_notes'] ?? ''}'.trim();
    final proofs = ((report['proofs'] as List<dynamic>?) ?? const [])
        .whereType<Map>()
        .map((item) => ReportProofModel.fromJson(item.cast<String, dynamic>()))
        .toList();
    final sessions = report['sessions'] as List<dynamic>? ?? const [];

    return ReportMessagePage(
      children: [
        Text(
          '${report['mentorName'] ?? report['mentor_name'] ?? ''}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${report['weekStartDate'] ?? report['week_start_date'] ?? ''}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            ReportStatusChip(label: reportStatusLabel(status), status: status),
          ],
        ),
        if (notes.isNotEmpty) ...[
          const SizedBox(height: 16),
          ReportInfoCard(title: tr('reporting.notes_title'), body: notes),
        ],
        if (proofs.isNotEmpty) ...[
          const SizedBox(height: 16),
          SessionProofGallery(proofs: proofs),
        ],
        if (sessions.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            tr('reporting.sessions_title'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final raw in sessions)
            ReportSessionLine(
              name: '${(raw as Map)['menteeName'] ?? raw['mentee_name'] ?? ''}',
              status: sessionStatusLabel('${raw['status'] ?? ''}'),
            ),
        ],
        if (composerOpen && existingReply.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            tr('admin.report_reply_existing'),
            style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
          ),
        ],
        const SizedBox(height: 12),
        ReportDecisionActions(
          approveLabel: tr('admin.report_approve'),
          rejectLabel: tr('admin.report_reject'),
          mentionLabel: tr('admin.report_mention'),
          onApprove: sending ? null : () => onOpenComposer('APPROVED'),
          onReject: sending ? null : () => onOpenComposer('REJECTED'),
          onMention: sending ? null : () => onOpenComposer('MENTION'),
        ),
        if (composerOpen) ...[
          const SizedBox(height: 12),
          TextField(
            controller: reply,
            focusNode: replyFocus,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: tr('admin.report_reply'),
              hintText: tr('admin.report_reply_hint'),
              alignLabelWithHint: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onSend,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(tr('admin.report_send')),
          ),
        ],
      ],
    );
  }
}

class _ReportLoadError extends StatelessWidget {
  const _ReportLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 36),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: Text(tr('common.retry'))),
        ],
      ),
    ),
  );
}
