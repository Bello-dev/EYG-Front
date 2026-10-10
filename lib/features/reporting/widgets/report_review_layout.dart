import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';

/// Readable width for a report and its reply, on phone, tablet, and desktop.
const double reportReadingMaxWidth = 640;

String reportStatusLabel(String status) {
  switch (status) {
    case 'APPROVED':
      return tr('reporting.status_approved');
    case 'REJECTED':
      return tr('reporting.status_rejected');
    case 'FLAGGED_AUTO':
      return tr('reporting.status_flagged');
    case 'DRAFT':
      return tr('reporting.status_draft');
    case 'SYNCING':
      return tr('reporting.status_syncing');
    case 'PROCESSING':
      return tr('reporting.status_processing');
    default:
      return tr('reporting.status_pending');
  }
}

String sessionStatusLabel(String status) {
  switch (status) {
    case 'PRESENT':
      return tr('reporting.session_present');
    case 'ABSENT':
      return tr('reporting.session_absent');
    case 'EXCUSED':
      return tr('reporting.session_excused');
    default:
      return status;
  }
}

Color reportStatusColor(String status) {
  switch (status) {
    case 'APPROVED':
      return AppColors.impact;
    case 'REJECTED':
      return AppColors.error;
    case 'FLAGGED_AUTO':
      return AppColors.empowerment;
    case 'PROCESSING':
    case 'SYNCING':
      return AppColors.info;
    default:
      return AppColors.primary;
  }
}

class ReportStatusChip extends StatelessWidget {
  const ReportStatusChip({
    super.key,
    required this.label,
    required this.status,
  });

  final String label;
  final String status;

  @override
  Widget build(BuildContext context) {
    final color = reportStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 13,
          height: 1.2,
        ),
      ),
    );
  }
}

class ReportInfoCard extends StatelessWidget {
  const ReportInfoCard({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.accent,
  });

  final String title;
  final String? subtitle;
  final String body;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tone = accent ?? AppColors.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tone.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: tone,
              fontWeight: FontWeight.w800,
              fontSize: 13,
              height: 1.3,
            ),
          ),
          if ((subtitle ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: const TextStyle(fontWeight: FontWeight.w700, height: 1.3),
            ),
          ],
          const SizedBox(height: 8),
          Text(body, style: const TextStyle(height: 1.45, fontSize: 15)),
        ],
      ),
    );
  }
}

class ReportSessionLine extends StatelessWidget {
  const ReportSessionLine({
    super.key,
    required this.name,
    required this.status,
  });

  final String name;
  final String status;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.divider),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w700, height: 1.3),
        ),
        const SizedBox(height: 4),
        Text(
          status,
          style: const TextStyle(color: AppColors.textSecondary, height: 1.3),
        ),
      ],
    ),
  );
}

/// Approve and reject share one line. Mention stays a full-width button.
class ReportDecisionActions extends StatelessWidget {
  const ReportDecisionActions({
    super.key,
    required this.approveLabel,
    required this.rejectLabel,
    required this.mentionLabel,
    required this.onApprove,
    required this.onReject,
    required this.onMention,
  });

  final String approveLabel;
  final String rejectLabel;
  final String mentionLabel;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onMention;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _DecisionButton(
                label: approveLabel,
                onPressed: onApprove,
                filled: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DecisionButton(label: rejectLabel, onPressed: onReject),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _DecisionButton(label: mentionLabel, onPressed: onMention),
      ],
    );
  }
}

class _DecisionButton extends StatelessWidget {
  const _DecisionButton({
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final child = Text(label, textAlign: TextAlign.center);
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
    if (filled) {
      return FilledButton(style: style, onPressed: onPressed, child: child);
    }
    return OutlinedButton(style: style, onPressed: onPressed, child: child);
  }
}

class ReportMessagePage extends StatelessWidget {
  const ReportMessagePage({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bottom = context.viewInsets.bottom + context.viewPadding.bottom + 24;
    final horizontal = context.pageHorizontalPadding;
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth - (horizontal * 2)
            : reportReadingMaxWidth;
        final width = available.clamp(0, reportReadingMaxWidth).toDouble();
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontal, 12, horizontal, bottom),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              key: const Key('reading-width'),
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        );
      },
    );
  }
}
