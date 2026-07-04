/// Admin sessions analytics view.
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../widgets/admin_back_button.dart';
import '../provider/admin_provider.dart';

class AdminSessionsView extends ConsumerWidget {
  const AdminSessionsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsAsync = ref.watch(adminSessionAnalyticsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.sessions_title')),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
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
        child: analyticsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => _ErrorState(
            message: tr('admin.sessions_error', namedArgs: {'error': '$err'}),
            onRetry: () => ref.refresh(adminSessionAnalyticsProvider),
          ),
          data: (analytics) => SafeArea(
            child: RefreshIndicator(
              onRefresh: () async => ref.refresh(adminSessionAnalyticsProvider),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  MediaQuery.of(context).viewPadding.bottom + 28,
                ),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  _OverallStats(analytics: analytics),
                  const SizedBox(height: 24),
                  _WeeklyBreakdown(analytics: analytics),
                  const SizedBox(height: 24),
                  _ByMentorBreakdown(analytics: analytics),
                  if (analytics.byLocation.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _ByLocationBreakdown(analytics: analytics),
                  ],
                  const SizedBox(height: 24),
                  _SessionTypeBreakdown(analytics: analytics),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OverallStats extends StatelessWidget {
  const _OverallStats({required this.analytics});

  final dynamic analytics;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle(tr('admin.overall_stats')),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: context.gridColumns2to4,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.65,
        children: [
          _StatCard(
            title: tr('admin.total_sessions'),
            value: '${analytics.totalSessions}',
            icon: Icons.event_rounded,
            color: AppColors.info,
          ),
          _StatCard(
            title: tr('admin.attendance_rate'),
            value: '${(analytics.attendanceRate * 100).toStringAsFixed(1)}%',
            icon: Icons.verified_rounded,
            color: AppColors.success,
          ),
          _StatCard(
            title: tr('admin.in_person'),
            value: '${analytics.byType.inPerson}',
            icon: Icons.location_on_rounded,
            color: AppColors.warning,
          ),
          _StatCard(
            title: tr('admin.remote'),
            value: '${analytics.byType.remote}',
            icon: Icons.videocam_rounded,
            color: AppColors.empowerment,
          ),
        ],
      ),
    ],
  );
}

class _WeeklyBreakdown extends StatelessWidget {
  const _WeeklyBreakdown({required this.analytics});

  final dynamic analytics;

  @override
  Widget build(BuildContext context) => _AnalyticsSection(
    title: tr('admin.weekly_trend'),
    empty: analytics.byWeek.isEmpty,
    emptyText: tr('admin.no_data'),
    children: (analytics.byWeek as List<dynamic>).map((w) {
      final week = w as dynamic;
      return _MetricRow(
        title: tr(
          'admin.week_of',
          namedArgs: {
            'date': DateFormat('MMM d').format(week.weekStart),
          },
        ),
        subtitle: tr(
          'admin.hours',
          namedArgs: {'hours': week.totalHours.toStringAsFixed(1)},
        ),
        badge: tr(
          'admin.sessions_count',
          namedArgs: {'count': '${week.count}'},
        ),
        color: AppColors.info,
      );
    }).toList(),
  );
}

class _ByMentorBreakdown extends StatelessWidget {
  const _ByMentorBreakdown({required this.analytics});

  final dynamic analytics;

  @override
  Widget build(BuildContext context) => _AnalyticsSection(
    title: tr('admin.by_mentor'),
    empty: analytics.byMentor.isEmpty,
    emptyText: tr('admin.no_mentor_data'),
    children: (analytics.byMentor as List<dynamic>).map((m) {
      final mentor = m as dynamic;
      return _MetricRow(
        title: mentor.mentorName,
        subtitle: tr(
          'admin.hours_total',
          namedArgs: {'hours': mentor.hours.toStringAsFixed(1)},
        ),
        badge: '${mentor.sessions}',
        color: AppColors.success,
      );
    }).toList(),
  );
}

class _ByLocationBreakdown extends StatelessWidget {
  const _ByLocationBreakdown({required this.analytics});

  final dynamic analytics;

  @override
  Widget build(BuildContext context) => _AnalyticsSection(
    title: tr('admin.by_location'),
    empty: false,
    emptyText: tr('admin.no_location_data'),
    children: (analytics.byLocation as List<dynamic>).map((l) {
      final location = l as dynamic;
      final subtitle = location.latitude == null
          ? tr('admin.location_sessions')
          : '${location.latitude}, ${location.longitude}';
      return _MetricRow(
        title: location.location,
        subtitle: subtitle,
        badge: '${location.sessions}',
        color: AppColors.warning,
        icon: Icons.location_on_rounded,
      );
    }).toList(),
  );
}

class _SessionTypeBreakdown extends StatelessWidget {
  const _SessionTypeBreakdown({required this.analytics});

  final dynamic analytics;

  @override
  Widget build(BuildContext context) {
    final total = analytics.byType.total;
    final inPersonPercent = total > 0 ? analytics.byType.inPerson / total : 0.0;
    final remotePercent = total > 0 ? analytics.byType.remote / total : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(tr('admin.type_breakdown')),
        const SizedBox(height: 12),
        _SurfaceCard(
          child: Column(
            children: [
              _TypeRow(
                label: tr('admin.in_person'),
                count: analytics.byType.inPerson,
                percentage: inPersonPercent,
                color: AppColors.warning,
              ),
              const SizedBox(height: 16),
              _TypeRow(
                label: tr('admin.remote'),
                count: analytics.byType.remote,
                percentage: remotePercent,
                color: AppColors.empowerment,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: color.withValues(alpha: 0.16)),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.07),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(icon, color: color, size: 30),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _AnalyticsSection extends StatelessWidget {
  const _AnalyticsSection({
    required this.title,
    required this.empty,
    required this.emptyText,
    required this.children,
  });

  final String title;
  final bool empty;
  final String emptyText;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle(title),
      const SizedBox(height: 12),
      if (empty)
        _SurfaceCard(
          child: Center(
            child: Text(
              emptyText,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        )
      else
        ...children,
    ],
  );
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.color,
    this.icon,
  });

  final String title;
  final String subtitle;
  final String badge;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: _SurfaceCard(
      borderColor: color.withValues(alpha: 0.12),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badge,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({
    required this.label,
    required this.count,
    required this.percentage,
    required this.color,
  });

  final String label;
  final int count;
  final double percentage;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            '$count (${(percentage * 100).toStringAsFixed(0)}%)',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: percentage,
          minHeight: 9,
          backgroundColor: color.withValues(alpha: 0.12),
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ),
    ],
  );
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: borderColor ?? AppColors.primary.withValues(alpha: 0.08),
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.05),
          blurRadius: 22,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: child,
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w900,
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.error),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: Text(tr('common.retry'))),
        ],
      ),
    ),
  );
}
