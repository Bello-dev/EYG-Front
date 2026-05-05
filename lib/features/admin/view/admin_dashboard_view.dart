/// Main admin dashboard view
///
/// Displays weekly overview, quick stats, and navigation to submodules:
/// - Mentor list & stats
/// - Mentee deduplication & engagement
/// - Risk flag board
/// - Session analytics
/// - Performance trends

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../provider/admin_provider.dart';

class AdminDashboardView extends ConsumerWidget {
  const AdminDashboardView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekOverviewAsync = ref.watch(weekOverviewProvider);
    final pendingRisksAsync = ref.watch(adminPendingRisksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        elevation: 0,
        centerTitle: false,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(weekOverviewProvider);
          ref.invalidate(adminRisksProvider);
          ref.invalidate(adminPendingRisksProvider);
          ref.invalidate(adminMentorsProvider);
          ref.invalidate(adminMenteesProvider);
          // Wait a bit for UI to update
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 24,
            children: [
              // Week Overview Cards
              weekOverviewAsync.when(
                loading: () => const _LoadingOverview(),
                error: (err, stack) => _ErrorWidget(error: err),
                data: (overview) => _WeekOverviewCards(overview: overview),
              ),

              // Quick Actions Row
              _QuickActionsRow(),

              // Pending Risks Alert
              pendingRisksAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (risks) {
                  if (risks.isEmpty) return const SizedBox.shrink();
                  return _PendingRisksAlert(count: risks.length);
                },
              ),

              // Recent Activity & Next Steps
              const _DashboardInfoSection(),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================================================================
// Week Overview Cards
// ===================================================================

class _WeekOverviewCards extends StatelessWidget {
  final dynamic overview;

  const _WeekOverviewCards({required this.overview});

  @override
  Widget build(BuildContext context) {
    return Column(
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
            children: [
              _StatCard(
                label: 'Reports',
                value: '${overview.reports.total}',
                subtitle: '${overview.reports.approved} approved',
                color: Colors.green,
                icon: Icons.assignment_turned_in,
              ),
              _StatCard(
                label: 'Sessions',
                value: '${overview.sessions.total}',
                subtitle: '${overview.sessions.totalHours.toStringAsFixed(1)}h',
                color: Colors.blue,
                icon: Icons.group,
              ),
              _StatCard(
                label: 'Attendance',
                value:
                    '${(overview.sessions.attendanceRate * 100).toStringAsFixed(0)}%',
                subtitle:
                    '${overview.sessions.present}/${overview.sessions.total} present',
                color: Colors.orange,
                icon: Icons.check_circle,
              ),
              _StatCard(
                label: 'Risks',
                value: '${overview.risks.pending}',
                subtitle: 'pending attention',
                color: Colors.red,
                icon: Icons.warning,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border.all(color: color.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(12),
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
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

// ===================================================================
// Quick Actions
// ===================================================================

class _QuickActionsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick Actions', style: Theme.of(context).textTheme.titleMedium),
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
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[100],
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: Colors.blue),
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
}

// ===================================================================
// Pending Risks Alert
// ===================================================================

class _PendingRisksAlert extends StatelessWidget {
  final int count;

  const _PendingRisksAlert({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        border: Border.all(color: Colors.red[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.warning, color: Colors.red[700], size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pending Risks Alert',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Colors.red[700],
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count risks require attention',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.red[600]),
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
}

// ===================================================================
// Dashboard Info Section
// ===================================================================

class _DashboardInfoSection extends StatelessWidget {
  const _DashboardInfoSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        border: Border.all(color: Colors.blue[200]!),
        borderRadius: BorderRadius.circular(12),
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
          _InfoItem(
            number: '1',
            title: 'Monitor Mentors',
            description:
                'View mentor activity, reports, and certification status',
          ),
          _InfoItem(
            number: '2',
            title: 'Track Mentees',
            description: 'Identify duplicates and monitor engagement',
          ),
          _InfoItem(
            number: '3',
            title: 'Respond to Risks',
            description:
                'Flag at-risk mentors/mentees and trigger interventions',
          ),
          _InfoItem(
            number: '4',
            title: 'Analyze Trends',
            description: 'Review performance metrics and attendance patterns',
          ),
        ],
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final String number;
  final String title;
  final String description;

  const _InfoItem({
    required this.number,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.blue,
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
}

// ===================================================================
// Loading & Error States
// ===================================================================

class _LoadingOverview extends StatelessWidget {
  const _LoadingOverview();

  @override
  Widget build(BuildContext context) {
    return Column(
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
}

class _ErrorWidget extends StatelessWidget {
  final dynamic error;

  const _ErrorWidget({required this.error});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        border: Border.all(color: Colors.red[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Failed to load dashboard',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.red[700],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error.toString(),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.red[600]),
          ),
        ],
      ),
    );
  }
}
