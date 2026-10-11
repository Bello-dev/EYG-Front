import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/main_shell_scaffold.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/report_model.dart';
import '../providers/reporting_provider.dart';

/// Pending Risks View — for SECTOR_CHIEF+ to review risk flags
class RisksView extends ConsumerStatefulWidget {
  const RisksView({super.key, this.showShell = true});

  final bool showShell;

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

    final appBar = AppBar(
      title: Text(tr('reporting.risks_title')),
      backgroundColor: AppColors.background,
    );
    final shellBody = DecoratedBox(
      decoration: BoxDecoration(
        color: widget.showShell ? null : const Color(0xFFF2F5FA),
        gradient: widget.showShell
            ? const LinearGradient(
                colors: [
                  AppColors.background,
                  AppColors.surfaceTint,
                  AppColors.backgroundWarm,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              )
            : null,
      ),
      child: widget.showShell
          ? _buildBody(context, state)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                  child: Text(
                    tr('reporting.risks_title'),
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: Color(0xFF0A2540),
                    ),
                  ),
                ),
                Expanded(child: _buildBody(context, state)),
              ],
            ),
    );
    if (!widget.showShell) {
      return Scaffold(
        backgroundColor: const Color(0xFFF2F5FA),
        body: shellBody,
      );
    }
    final body = shellBody;
    return MainShellScaffold(appBar: appBar, body: body, bottomNavIndex: 2);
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
        padding: EdgeInsets.zero,
        itemCount: state.pendingRisks.length,
        itemBuilder: (context, index) {
          final risk = state.pendingRisks[index];
          final severityColor = _severityColor(risk.severity);
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 1),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.symmetric(
                horizontal: BorderSide(
                  color: severityColor.withValues(alpha: 0.2),
                ),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.pageHorizontalPadding,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(
                        _severityIcon(risk.severity),
                        color: severityColor,
                        size: 20,
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                          '${risk.severity.value} ${tr('reporting.risk_suffix')}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: severityColor,
                          ),
                        ),
                      ),
                      if (risk.mentorName != null)
                        Text(
                          risk.mentorName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
