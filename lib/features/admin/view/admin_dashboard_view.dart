/// Main admin dashboard view
///
/// Displays weekly overview, quick stats, and navigation to submodules:
/// - Mentor list & stats
/// - Mentee deduplication & engagement
/// - Risk flag board
/// - Session analytics
/// - Performance trends
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../provider/admin_provider.dart';

class AdminDashboardView extends ConsumerWidget {
  const AdminDashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekOverviewAsync = ref.watch(weekOverviewProvider);
    final pendingRisksAsync = ref.watch(adminPendingRisksProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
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
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(weekOverviewProvider);
            ref.invalidate(adminRisksProvider);
            ref.invalidate(adminPendingRisksProvider);
            ref.invalidate(adminMentorsProvider);
            ref.invalidate(adminMenteesProvider);
            await Future.delayed(const Duration(milliseconds: 500));
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
            child: Column(
              spacing: 24,
              children: [
                const _AdminHero(),
                weekOverviewAsync.when(
                  loading: () => const _LoadingOverview(),
                  error: (err, stack) => _ErrorWidget(error: err),
                  data: (overview) => _WeekOverviewCards(overview: overview),
                ),
                const _QuickActionsRow(),
                pendingRisksAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (risks) {
                    if (risks.isEmpty) return const SizedBox.shrink();
                    return _PendingRisksAlert(count: risks.length);
                  },
                ),
                const _DashboardInfoSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminHero extends StatelessWidget {
  const _AdminHero();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [
          AppColors.primaryDeep,
          AppColors.primaryDark,
          AppColors.primary,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(30),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.2),
          blurRadius: 30,
          offset: const Offset(0, 16),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: -34,
          top: -40,
          child: Container(
            height: 130,
            width: 130,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'HQ supervision',
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Monitor mentors, sessions, risks and certification flow.',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w900,
                height: 1.12,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Use this dashboard to detect gaps early and coordinate follow-up actions.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.white.withValues(alpha: 0.84),
                height: 1.45,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

// ===================================================================
// Week Overview Cards
// ===================================================================

class _WeekOverviewCards extends StatelessWidget {
  const _WeekOverviewCards({required this.overview});
  final dynamic overview;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'This Week\'s Overview',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 12,
          children: [
            _StatCard(
              label: 'Reports',
              value: '${overview.reports.total}',
              subtitle: '${overview.reports.approved} approved',
              color: AppColors.impact,
              icon: Icons.assignment_turned_in,
            ),
            _StatCard(
              label: 'Sessions',
              value: '${overview.sessions.total}',
              subtitle: '${overview.sessions.totalHours.toStringAsFixed(1)}h',
              color: AppColors.primary,
              icon: Icons.group,
            ),
            _StatCard(
              label: 'Attendance',
              value:
                  '${(overview.sessions.attendanceRate * 100).toStringAsFixed(0)}%',
              subtitle:
                  '${overview.sessions.present}/${overview.sessions.total} present',
              color: AppColors.equalityDark,
              icon: Icons.check_circle,
            ),
            _StatCard(
              label: 'Risks',
              value: '${overview.risks.pending}',
              subtitle: 'pending attention',
              color: AppColors.empowerment,
              icon: Icons.warning,
            ),
          ],
        ),
      ),
    ],
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
  });
  final String label;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: color.withValues(alpha: 0.16)),
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.08),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

// ===================================================================
// Quick Actions
// ===================================================================

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Quick Actions',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _ActionButton(
            label: 'View Mentors',
            icon: Icons.people,
            onTap: () => context.push(RoutePaths.adminMentors),
          ),
          _ActionButton(
            label: 'View Mentees',
            icon: Icons.girl,
            onTap: () => context.push(RoutePaths.adminMentees),
          ),
          _ActionButton(
            label: 'Risk Flags',
            icon: Icons.flag,
            onTap: () => context.push(RoutePaths.adminRisks),
          ),
          _ActionButton(
            label: 'Sessions',
            icon: Icons.calendar_today,
            onTap: () => context.push(RoutePaths.adminSessions),
          ),
        ],
      ),
    ],
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.07),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

// ===================================================================
// Pending Risks Alert
// ===================================================================

class _PendingRisksAlert extends StatelessWidget {
  const _PendingRisksAlert({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.empowerment.withValues(alpha: 0.08),
      border: Border.all(color: AppColors.empowerment.withValues(alpha: 0.18)),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        const Icon(Icons.warning, color: AppColors.empowerment, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pending Risks Alert',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.empowermentDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$count risks require attention',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.empowerment),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => context.push('/admin/risks'),
          child: const Text('Review'),
        ),
      ],
    ),
  );
}

// ===================================================================
// Dashboard Info Section
// ===================================================================

class _DashboardInfoSection extends StatelessWidget {
  const _DashboardInfoSection();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Admin Dashboard Guide',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        const _InfoItem(
          number: '1',
          title: 'Monitor Mentors',
          description:
              'View mentor activity, reports, and certification status',
        ),
        const _InfoItem(
          number: '2',
          title: 'Track Mentees',
          description: 'Identify duplicates and monitor engagement',
        ),
        const _InfoItem(
          number: '3',
          title: 'Respond to Risks',
          description: 'Flag at-risk mentors/mentees and trigger interventions',
        ),
        const _InfoItem(
          number: '4',
          title: 'Analyze Trends',
          description: 'Review performance metrics and attendance patterns',
        ),
      ],
    ),
  );
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({
    required this.number,
    required this.title,
    required this.description,
  });
  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(description, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    ),
  );
}

// ===================================================================
// Loading & Error States
// ===================================================================

class _LoadingOverview extends StatelessWidget {
  const _LoadingOverview();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'This Week\'s Overview',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 12,
          children: List.generate(
            4,
            (_) => Container(
              width: 150,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _ErrorWidget extends StatelessWidget {
  const _ErrorWidget({required this.error});
  final dynamic error;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.empowerment.withValues(alpha: 0.08),
      border: Border.all(color: AppColors.empowerment.withValues(alpha: 0.18)),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Failed to load dashboard',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: AppColors.empowermentDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          error.toString(),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.empowerment),
        ),
      ],
    ),
  );
}
