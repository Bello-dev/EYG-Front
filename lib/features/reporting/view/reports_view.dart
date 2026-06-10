import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../providers/reporting_provider.dart';

/// Reports View — lists user's submitted reports
class ReportsView extends ConsumerStatefulWidget {
  const ReportsView({super.key});

  @override
  ConsumerState<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends ConsumerState<ReportsView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(reportingProvider.notifier).loadMyReports();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportingProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('reporting.reports_title')),
        backgroundColor: AppColors.background,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(RoutePaths.submitReport),
        icon: const Icon(Icons.add_rounded),
        label: Text(tr('reporting.new_report')),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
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
        child: _buildBody(state),
      ),
    );
  }

  Widget _buildBody(ReportingState state) {
    if (state.errorMessage != null && state.myReports.isEmpty) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () => ref.read(reportingProvider.notifier).loadMyReports(),
      );
    }

    if (state.isLoading && state.myReports.isEmpty) {
      return const ReportsListSkeleton();
    }

    if (state.myReports.isEmpty) {
      return EmptyStateWidget(
        title: tr('reporting.empty_reports_title'),
        subtitle: tr('reporting.empty_reports_subtitle'),
        icon: Icons.assessment_outlined,
        actionLabel: tr('reporting.submit'),
        onAction: () => context.push(RoutePaths.submitReport),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(reportingProvider.notifier).loadMyReports(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        itemCount: state.myReports.length,
        itemBuilder: (context, index) {
          final report = state.myReports[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: AppColors.impact.withValues(alpha: 0.1),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.impact.withValues(alpha: 0.06),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.impact.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          report.sessionsCount == 1
                              ? tr('reporting.sessions_badge_one')
                              : tr(
                                  'reporting.sessions_badge_many',
                                  namedArgs: {
                                    'count': '${report.sessionsCount}',
                                  },
                                ),
                          style: const TextStyle(
                            color: AppColors.impact,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _formatDate(report.createdAt),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (report.summary != null && report.summary!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      report.summary!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }
}
