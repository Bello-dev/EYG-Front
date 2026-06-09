/// Admin sessions analytics view
///
/// Displays session data aggregated by:
/// - Weekly trends
/// - By mentor
/// - By location
/// - Session type breakdown
/// - Attendance rate

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../provider/admin_provider.dart';

class AdminSessionsView extends ConsumerWidget {
  const AdminSessionsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsAsync = ref.watch(adminSessionAnalyticsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Session Analytics'), elevation: 0),
      body: analyticsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Failed to load analytics: $err'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(adminSessionAnalyticsProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (analytics) {
          return SafeArea(
            child: RefreshIndicator(
              onRefresh: () async => ref.refresh(adminSessionAnalyticsProvider),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  MediaQuery.of(context).viewPadding.bottom + 24,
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
          );
        },
      ),
    );
  }
}

class _OverallStats extends StatelessWidget {
  final dynamic analytics;

  const _OverallStats({required this.analytics});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Overall Statistics',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.8,
          children: [
            _StatCard(
              title: 'Total Sessions',
              value: '${analytics.totalSessions}',
              icon: Icons.event,
              color: Colors.blue,
            ),
            _StatCard(
              title: 'Attendance Rate',
              value: '${(analytics.attendanceRate * 100).toStringAsFixed(1)}%',
              icon: Icons.check_circle,
              color: Colors.green,
            ),
            _StatCard(
              title: 'In-Person',
              value: '${analytics.byType.inPerson}',
              icon: Icons.location_on,
              color: Colors.orange,
            ),
            _StatCard(
              title: 'Remote',
              value: '${analytics.byType.remote}',
              icon: Icons.videocam,
              color: Colors.purple,
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border.all(color: color.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
          
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              
              Icon(icon, color: color, size: 40),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
             
            ],
          ),
           Text(
            title,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyBreakdown extends StatelessWidget {
  final dynamic analytics;

  const _WeeklyBreakdown({required this.analytics});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weekly Trend', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        if (analytics.byWeek.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                'No data available',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
              ),
            ),
          )
        else
          Column(
            children: (analytics.byWeek as List<dynamic>)
                .map((w) {
                  final week = w as dynamic;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Week of ${DateFormat('MMM d').format(week.weekStart)}',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${week.totalHours.toStringAsFixed(1)} hours',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: Colors.grey),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue[100],
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${week.count} sessions',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: Colors.blue[700],
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                })
                .cast<Widget>()
                .toList(),
          ),
      ],
    );
  }
}

class _ByMentorBreakdown extends StatelessWidget {
  final dynamic analytics;

  const _ByMentorBreakdown({required this.analytics});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('By Mentor', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        if (analytics.byMentor.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                'No mentor data available',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
              ),
            ),
          )
        else
          Column(
            children: (analytics.byMentor as List<dynamic>)
                .map((m) {
                  final mentor = m as dynamic;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mentor.mentorName,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${mentor.hours.toStringAsFixed(1)}h total',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green[100],
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${mentor.sessions}',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: Colors.green[700],
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                })
                .cast<Widget>()
                .toList(),
          ),
      ],
    );
  }
}

class _ByLocationBreakdown extends StatelessWidget {
  final dynamic analytics;

  const _ByLocationBreakdown({required this.analytics});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('By Location', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Column(
          children: (analytics.byLocation as List<dynamic>)
              .map((l) {
                final location = l as dynamic;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on,
                                    size: 16,
                                    color: Colors.red,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      location.location,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              if (location.latitude != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  '${location.latitude}, ${location.longitude}',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: Colors.grey),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange[100],
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${location.sessions}',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: Colors.orange[700],
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              })
              .cast<Widget>()
              .toList(),
        ),
      ],
    );
  }
}

class _SessionTypeBreakdown extends StatelessWidget {
  final dynamic analytics;

  const _SessionTypeBreakdown({required this.analytics});

  @override
  Widget build(BuildContext context) {
    final total = analytics.byType.total;
    final inPersonPercent = total > 0
        ? (analytics.byType.inPerson / total)
        : 0.0;
    final remotePercent = total > 0 ? (analytics.byType.remote / total) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Session Type Breakdown',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // In-Person
                _TypeRow(
                  label: 'In-Person',
                  count: analytics.byType.inPerson,
                  percentage: inPersonPercent,
                  color: Colors.orange,
                ),
                const SizedBox(height: 16),

                // Remote
                _TypeRow(
                  label: 'Remote',
                  count: analytics.byType.remote,
                  percentage: remotePercent,
                  color: Colors.purple,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TypeRow extends StatelessWidget {
  final String label;
  final int count;
  final double percentage;
  final Color color;

  const _TypeRow({
    required this.label,
    required this.count,
    required this.percentage,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              '$count (${(percentage * 100).toStringAsFixed(0)}%)',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: percentage,
          minHeight: 8,
          backgroundColor: color.withOpacity(0.1),
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ],
    );
  }
}
