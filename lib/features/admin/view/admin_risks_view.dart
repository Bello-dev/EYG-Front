/// Admin risk flags board view
///
/// Displays pending risk flags with:
/// - Risk type, severity, and status
/// - Action buttons: Mark for follow-up, Intervention started, Resolved
/// - Related entity (mentor/mentee/report)
/// - Audit trail of resolutions
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../widgets/admin_back_button.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';

class AdminRisksView extends ConsumerWidget {
  const AdminRisksView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final risksAsync = ref.watch(adminPendingRisksProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.risks_title')),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                risksAsync.maybeWhen(
                  data: (risks) => tr(
                    'admin.risks_pending_count',
                    namedArgs: {'count': '${risks.length}'},
                  ),
                  orElse: () => '',
                ),
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.background,
              AppColors.surfaceTint,
              AppColors.backgroundWarm,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: risksAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text(tr('admin.risks_error', namedArgs: {'error': '$err'})),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.refresh(adminPendingRisksProvider),
                  child: Text(tr('common.retry')),
                ),
              ],
            ),
          ),
          data: (risks) => RefreshIndicator(
            onRefresh: () async {
              ref
                ..invalidate(adminPendingRisksProvider)
                ..invalidate(adminRisksProvider);
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: risks.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 48,
                          color: AppColors.impact,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          tr('admin.risks_empty_title'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr('admin.risks_empty_subtitle'),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: context.listPagePadding,
                    itemCount: risks.length,
                    itemBuilder: (context, index) {
                      final risk = risks[index];
                      return RiskFlagCard(
                        risk: risk,
                        onActionTaken: () {
                          ref
                            ..invalidate(adminPendingRisksProvider)
                            ..invalidate(adminRisksProvider);
                        },
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

class RiskFlagCard extends ConsumerStatefulWidget {
  const RiskFlagCard({super.key, required this.risk, this.onActionTaken});
  final RiskFlagModel risk;
  final VoidCallback? onActionTaken;

  @override
  ConsumerState<RiskFlagCard> createState() => _RiskFlagCardState();
}

class _RiskFlagCardState extends ConsumerState<RiskFlagCard> {
  bool _isExpanded = false;
  bool _isProcessing = false;

  String _actionLabel(String action) {
    switch (action) {
      case 'follow_up':
        return tr('admin.action_follow_up');
      case 'intervention_started':
        return tr('admin.action_intervention');
      case 'resolved':
        return tr('admin.action_resolved');
      default:
        return action;
    }
  }

  Future<void> _markAction(String action) async {
    setState(() => _isProcessing = true);
    try {
      await ref.read(resolveRiskProvider((widget.risk.id, action)).future);
      widget.onActionTaken?.call();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'admin.risk_marked',
                namedArgs: {'action': _actionLabel(action)},
              ),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('admin.risk_failed', namedArgs: {'error': '$e'})),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: AppColors.empowerment.withValues(alpha: 0.12)),
      boxShadow: [
        BoxShadow(
          color: AppColors.empowerment.withValues(alpha: 0.07),
          blurRadius: 26,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Column(
      children: [
        // Header (clickable)
        InkWell(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Row 1: Type + Severity + Status
                Row(
                  children: [
                    // Type badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        widget.risk.typeLabel,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Severity badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getSeverityColor(
                          widget.risk.severity,
                        ).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        widget.risk.severityLabel,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: _getSeverityColor(widget.risk.severity),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Expand icon
                    Icon(
                      _isExpanded ? Icons.expand_less : Icons.expand_more,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
                if (widget.risk.notes != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    widget.risk.notes!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tr(
                        'admin.risk_created',
                        namedArgs: {'date': _formatDate(widget.risk.createdAt)},
                      ),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Expanded content
        if (_isExpanded) ...[
          Divider(height: 1, color: AppColors.primary.withValues(alpha: 0.08)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Details
                if (widget.risk.mentorId != null)
                  _DetailRow(
                    label: tr('admin.detail_mentor_id'),
                    value: widget.risk.mentorId!,
                  ),
                if (widget.risk.menteeId != null)
                  _DetailRow(
                    label: tr('admin.detail_mentee_id'),
                    value: widget.risk.menteeId!,
                  ),
                if (widget.risk.reportId != null)
                  _DetailRow(
                    label: tr('admin.detail_report_id'),
                    value: widget.risk.reportId!,
                  ),
                if (widget.risk.notes != null)
                  _DetailRow(
                    label: tr('admin.detail_notes'),
                    value: widget.risk.notes!,
                    isLong: true,
                  ),

                // Resolution history
                if (widget.risk.resolution != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.impact.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('admin.resolution_title'),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: AppColors.impactDark,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.risk.resolution!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (widget.risk.resolvedAt != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            tr(
                              'admin.resolved_at',
                              namedArgs: {
                                'date': _formatDate(widget.risk.resolvedAt!),
                              },
                            ),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.impactDark),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                // Action buttons
                if (widget.risk.isPending) ...[
                  const SizedBox(height: 12),
                  Text(
                    tr('admin.mark_action'),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      _ActionButton(
                        label: tr('admin.action_follow_up'),
                        isProcessing: _isProcessing,
                        onPressed: () => _markAction('follow_up'),
                      ),
                      _ActionButton(
                        label: tr('admin.action_intervention'),
                        isProcessing: _isProcessing,
                        onPressed: () => _markAction('intervention_started'),
                      ),
                      _ActionButton(
                        label: tr('admin.action_resolved'),
                        isProcessing: _isProcessing,
                        color: AppColors.impact,
                        onPressed: () => _markAction('resolved'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    ),
  );

  Color _getSeverityColor(String severity) {
    switch (severity.toUpperCase()) {
      case 'CRITICAL':
        return AppColors.empowerment;
      case 'HIGH':
        return AppColors.warning;
      case 'MEDIUM':
        return AppColors.equalityDark;
      case 'LOW':
        return AppColors.impact;
      default:
        return AppColors.textSecondary;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) {
      return tr(
        'common.today_at',
        namedArgs: {'time': DateFormat('HH:mm').format(date)},
      );
    }
    if (diff.inDays == 1) return tr('common.yesterday');
    if (diff.inDays < 7) {
      return tr('common.days_ago', namedArgs: {'days': '${diff.inDays}'});
    }
    return DateFormat('MMM d, HH:mm').format(date);
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isLong = false,
  });
  final String label;
  final String value;
  final bool isLong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: isLong ? 3 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.onPressed,
    this.isProcessing = false,
    this.color = AppColors.primary,
  });
  final String label;
  final VoidCallback onPressed;
  final bool isProcessing;
  final Color color;

  @override
  Widget build(BuildContext context) => ElevatedButton(
    onPressed: isProcessing ? null : onPressed,
    style: ElevatedButton.styleFrom(
      backgroundColor: color,
      disabledBackgroundColor: AppColors.grey300,
    ),
    child: isProcessing
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          )
        : Text(label),
  );
}
