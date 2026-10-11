import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:omundu/core/layout/responsive.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/main_shell_scaffold.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../providers/reporting_provider.dart';
import '../widgets/report_review_layout.dart';

/// Reports View — lists user's submitted reports
class ReportsView extends ConsumerStatefulWidget {
  const ReportsView({super.key, this.showShell = true});

  final bool showShell;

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

    final appBar = AppBar(
      title: Text(tr('reporting.reports_title')),
      backgroundColor: AppColors.background,
    );
    final fab = FloatingActionButton.extended(
      onPressed: () => context.go('${RoutePaths.home}?tab=2'),
      icon: const Icon(Icons.groups_outlined),
      label: Text(tr('reporting.log_session')),
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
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
          ? _buildBody(state)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                  child: Text(
                    tr('reporting.reports_title'),
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: Color(0xFF0A2540),
                    ),
                  ),
                ),
                Expanded(child: _buildBody(state)),
              ],
            ),
    );
    if (!widget.showShell) {
      return Scaffold(
        backgroundColor: const Color(0xFFF2F5FA),
        floatingActionButton: fab,
        body: shellBody,
      );
    }
    final body = shellBody;
    return MainShellScaffold(appBar: appBar, floatingActionButton: fab, body: body, bottomNavIndex: 1);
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
        actionLabel: tr('reporting.log_session'),
        onAction: () => context.go('${RoutePaths.home}?tab=mentees'),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(reportingProvider.notifier).loadMyReports(),
      child: ListView.builder(
        padding: EdgeInsets.zero,
        itemCount: state.myReports.length,
        itemBuilder: (context, index) {
          final report = state.myReports[index];
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 1),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.symmetric(
                horizontal: BorderSide(
                  color: AppColors.impact.withValues(alpha: 0.1),
                ),
              ),
            ),
            child: InkWell(
              onTap: () => context.push(RoutePaths.reportDetailPath(report.id)),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.pageHorizontalPadding,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ResponsiveMetaWrap(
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
                        Text(
                          _formatDate(report.createdAt),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    if (report.summary != null &&
                        report.summary!.isNotEmpty) ...[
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
                    if ((report.reviewNotes ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        tr('reporting.review_title'),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report.reviewNotes!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    ReportStatusChip(
                      label: reportStatusLabel(report.status),
                      status: report.status,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatDate(DateTime dt) => DateFormat('MMM d, yyyy').format(dt);
}
