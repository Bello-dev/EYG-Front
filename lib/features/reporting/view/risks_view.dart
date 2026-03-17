import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/report_model.dart';
import '../providers/reporting_provider.dart';

/// Pending Risks View — for SECTOR_CHIEF+ to review risk flags
class RisksView extends ConsumerStatefulWidget {
  const RisksView({super.key});

  @override
  ConsumerState<RisksView> createState() => _RisksViewState();
}

class _RisksViewState extends ConsumerState<RisksView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(reportingProvider.notifier).loadPendingRisks();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportingProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Pending Risks'),
        centerTitle: true,
        elevation: 0,
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(ReportingState state) {
    if (state.isLoading && state.pendingRisks.isEmpty) {
      return const ReportsListSkeleton();
    }

    if (state.pendingRisks.isEmpty) {
      return const EmptyStateWidget(
        title: 'No Pending Risks',
        subtitle: 'All risk flags have been resolved.',
        icon: Icons.shield_outlined,
      );
    }

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(reportingProvider.notifier).loadPendingRisks(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: state.pendingRisks.length,
        itemBuilder: (context, index) {
          final risk = state.pendingRisks[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.orange.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _severityIcon(risk.severity),
                        color: _severityColor(risk.severity),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${risk.severity.value} Risk',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _severityColor(risk.severity),
                          ),
                        ),
                      ),
                      if (risk.mentorName != null)
                        Text(
                          risk.mentorName!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                  if (risk.reason != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      risk.reason!,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () => _showResolveDialog(risk.id),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Resolve'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showResolveDialog(String riskId) {
    final noteCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resolve Risk'),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Resolution note...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(reportingProvider.notifier).resolveRisk(
                    riskId: riskId,
                    resolutionNote: noteCtrl.text.trim(),
                  );
            },
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
  }

  Color _severityColor(RiskSeverity severity) {
    switch (severity) {
      case RiskSeverity.low:
        return Colors.blue;
      case RiskSeverity.medium:
        return Colors.orange;
      case RiskSeverity.high:
        return Colors.red;
      case RiskSeverity.critical:
        return Colors.red.shade900;
    }
  }

  IconData _severityIcon(RiskSeverity severity) {
    switch (severity) {
      case RiskSeverity.low:
        return Icons.info_outline;
      case RiskSeverity.medium:
        return Icons.warning_amber_rounded;
      case RiskSeverity.high:
        return Icons.error_outline;
      case RiskSeverity.critical:
        return Icons.dangerous_outlined;
    }
  }
}
