import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('reporting.risks_title')),
        backgroundColor: AppColors.background,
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
        child: _buildBody(context, state),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ReportingState state) {
    if (state.isLoading && state.pendingRisks.isEmpty) {
      return const ReportsListSkeleton();
    }

    if (state.pendingRisks.isEmpty) {
      return EmptyStateWidget(
        title: tr('reporting.empty_risks_title'),
        subtitle: tr('reporting.empty_risks_subtitle'),
        icon: Icons.shield_outlined,
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(reportingProvider.notifier).loadPendingRisks(),
      child: ListView.builder(
        padding: context.listPagePadding,
        itemCount: state.pendingRisks.length,
        itemBuilder: (context, index) {
          final risk = state.pendingRisks[index];
          final severityColor = _severityColor(risk.severity);
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: severityColor.withValues(alpha: 0.2)),
              boxShadow: [
                BoxShadow(
                  color: severityColor.withValues(alpha: 0.07),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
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
                        color: severityColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${risk.severity.value} ${tr('reporting.risk_suffix')}',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: severityColor,
                          ),
                        ),
                      ),
                      if (risk.mentorName != null)
                        Text(
                          risk.mentorName!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  if (risk.reason != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      risk.reason!,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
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
                      label: Text(tr('reporting.resolve')),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.success,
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
        title: Text(tr('reporting.resolve_title')),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: tr('reporting.resolution_note_hint'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('reporting.cancel')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(reportingProvider.notifier)
                  .resolveRisk(
                    riskId: riskId,
                    resolutionNote: noteCtrl.text.trim(),
                  );
            },
            child: Text(tr('reporting.resolve')),
          ),
        ],
      ),
    );
  }

  Color _severityColor(RiskSeverity severity) {
    switch (severity) {
      case RiskSeverity.low:
        return AppColors.info;
      case RiskSeverity.medium:
        return AppColors.warning;
      case RiskSeverity.high:
        return AppColors.error;
      case RiskSeverity.critical:
        return AppColors.primaryDeep;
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
