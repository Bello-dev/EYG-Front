/// Admin risk flags board view
///
/// Displays pending risk flags with:
/// - Risk type, severity, and status
/// - Action buttons: Mark for follow-up, Intervention started, Resolved
/// - Related entity (mentor/mentee/report)
/// - Audit trail of resolutions

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../model/admin_models.dart';
import '../provider/admin_provider.dart';

class AdminRisksView extends ConsumerWidget {
  const AdminRisksView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final risksAsync = ref.watch(adminPendingRisksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Risk Flags'),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                risksAsync.maybeWhen(
                  data: (risks) => '${risks.length} pending',
                  orElse: () => '',
                ),
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
        ],
      ),
      body: risksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Failed to load risks: $err'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(adminPendingRisksProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (risks) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(adminPendingRisksProvider);
            ref.invalidate(adminRisksProvider);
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
                        color: Colors.green,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No pending risks',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'All flagged issues are resolved',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: risks.length,
                  itemBuilder: (context, index) {
                    final risk = risks[index];
                    return RiskFlagCard(
                      risk: risk,
                      onActionTaken: () {
                        ref.invalidate(adminPendingRisksProvider);
                        ref.invalidate(adminRisksProvider);
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class RiskFlagCard extends ConsumerStatefulWidget {
  final RiskFlagModel risk;
  final VoidCallback? onActionTaken;

  const RiskFlagCard({Key? key, required this.risk, this.onActionTaken})
    : super(key: key);

  @override
  ConsumerState<RiskFlagCard> createState() => _RiskFlagCardState();
}

class _RiskFlagCardState extends ConsumerState<RiskFlagCard> {
  bool _isExpanded = false;
  bool _isProcessing = false;

  String _actionLabel(String action) {
    switch (action) {
      case 'follow_up':
        return 'Needs Follow-up';
      case 'intervention_started':
        return 'Intervention Started';
      case 'resolved':
        return 'Resolved';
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
            content: Text('Risk marked as: ${_actionLabel(action)}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $e'),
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
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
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
                          color: Colors.blue[100],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          widget.risk.typeLabel,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Colors.blue[700],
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
                          ).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          widget.risk.severityLabel,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: _getSeverityColor(widget.risk.severity),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      const Spacer(),

                      // Expand icon
                      Icon(
                        _isExpanded ? Icons.expand_less : Icons.expand_more,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                  if (widget.risk.notes != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      widget.risk.notes!,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.schedule, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        'Created: ${_formatDate(widget.risk.createdAt)}',
                        style: Theme.of(
                          context,
                        ).textTheme.labelSmall?.copyWith(color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Expanded content
          if (_isExpanded) ...[
            Divider(height: 1, color: Colors.grey[300]),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Details
                  if (widget.risk.mentorId != null)
                    _DetailRow(
                      label: 'Mentor ID',
                      value: widget.risk.mentorId!,
                    ),
                  if (widget.risk.menteeId != null)
                    _DetailRow(
                      label: 'Mentee ID',
                      value: widget.risk.menteeId!,
                    ),
                  if (widget.risk.reportId != null)
                    _DetailRow(
                      label: 'Report ID',
                      value: widget.risk.reportId!,
                    ),
                  if (widget.risk.notes != null)
                    _DetailRow(
                      label: 'Notes',
                      value: widget.risk.notes!,
                      isLong: true,
                    ),

                  // Resolution history
                  if (widget.risk.resolution != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Resolution',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: Colors.green[700],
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
                              'Resolved: ${_formatDate(widget.risk.resolvedAt!)}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: Colors.green[600]),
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
                      'Mark Action:',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        _ActionButton(
                          label: 'Needs Follow-up',
                          isProcessing: _isProcessing,
                          onPressed: () => _markAction('follow_up'),
                        ),
                        _ActionButton(
                          label: 'Intervention Started',
                          isProcessing: _isProcessing,
                          onPressed: () => _markAction('intervention_started'),
                        ),
                        _ActionButton(
                          label: 'Resolved',
                          isProcessing: _isProcessing,
                          color: Colors.green,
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
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toUpperCase()) {
      case 'CRITICAL':
        return Colors.red;
      case 'HIGH':
        return Colors.orange;
      case 'MEDIUM':
        return Colors.amber;
      case 'LOW':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) return 'Today at ${DateFormat('HH:mm').format(date)}';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return DateFormat('MMM d, HH:mm').format(date);
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLong;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isLong = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(4),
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
}

class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isProcessing;
  final Color color;

  const _ActionButton({
    required this.label,
    required this.onPressed,
    this.isProcessing = false,
    this.color = Colors.blue,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: isProcessing ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        disabledBackgroundColor: Colors.grey[300],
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
}
