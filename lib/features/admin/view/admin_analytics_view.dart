import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';

/// Admin analytics dashboard with KPIs and CSV export.
class AdminAnalyticsView extends ConsumerWidget {
  const AdminAnalyticsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsAsync = ref.watch(adminAnalyticsProvider);
    final trendsAsync = ref.watch(adminPerformanceTrendsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.analytics_title')),
        backgroundColor: AppColors.background,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(adminAnalyticsProvider)
            ..invalidate(adminPerformanceTrendsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: context.listPagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              analyticsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text(tr('admin.analytics_error')),
                data: (analytics) => _KpiGrid(analytics: analytics),
              ),
              const SizedBox(height: 24),
              Text(
                tr('admin.export_section'),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ExportButton(
                    type: 'reports',
                    label: tr('admin.export_reports'),
                  ),
                  _ExportButton(
                    type: 'mentors',
                    label: tr('admin.export_mentors'),
                  ),
                  _ExportButton(type: 'risks', label: tr('admin.export_risks')),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                tr('admin.trends_section'),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              trendsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => Text(tr('admin.trends_error')),
                data: (trends) => _TrendSummary(trends: trends),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.analytics});

  final AdminAnalyticsModel analytics;

  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: context.gridColumns2to4,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 1.4,
    children: [
      _KpiCard(
        label: tr('admin.kpi_active_mentors'),
        value: '${analytics.activeMentors28d}',
      ),
      _KpiCard(
        label: tr('admin.kpi_certified'),
        value: '${analytics.certifiedMentors}',
      ),
      _KpiCard(
        label: tr('admin.kpi_mentees'),
        value: '${analytics.totalMentees}',
      ),
      _KpiCard(
        label: tr('admin.kpi_submission_rate'),
        value: '${analytics.reportSubmissionRate.toStringAsFixed(1)}%',
      ),
      _KpiCard(
        label: tr('admin.kpi_dropout_risks'),
        value: '${analytics.dropoutRisksPending}',
      ),
      _KpiCard(
        label: tr('admin.kpi_approval_rate'),
        value: '${analytics.approvalRate.toStringAsFixed(1)}%',
      ),
    ],
  );
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    ),
  );
}

class _ExportButton extends ConsumerWidget {
  const _ExportButton({required this.type, required this.label});

  final String type;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton.icon(
    onPressed: () async {
      try {
        final bytes = await ref
            .read(adminRepositoryProvider)
            .downloadExport(type: type);
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/mentorher_$type.csv');
        await file.writeAsBytes(bytes);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                tr('admin.export_saved', namedArgs: {'path': file.path}),
              ),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(tr('admin.export_failed'))));
        }
      }
    },
    icon: const Icon(Icons.download_outlined),
    label: Text(label),
  );
}

class _TrendSummary extends StatelessWidget {
  const _TrendSummary({required this.trends});

  final PerformanceTrendModel trends;

  @override
  Widget build(BuildContext context) {
    final latestReports = trends.reportsTrend.isNotEmpty
        ? trends.reportsTrend.last.value
        : 0.0;
    final latestSessions = trends.sessionsTrend.isNotEmpty
        ? trends.sessionsTrend.last.value
        : 0.0;

    return Column(
      children: [
        _TrendRow(label: tr('admin.trend_reports_today'), value: latestReports),
        _TrendRow(
          label: tr('admin.trend_sessions_today'),
          value: latestSessions,
        ),
      ],
    );
  }
}

class _TrendRow extends StatelessWidget {
  const _TrendRow({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Text(
        value.toStringAsFixed(0),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ),
  );
}
