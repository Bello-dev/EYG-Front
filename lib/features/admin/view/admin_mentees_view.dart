/// Admin mentees deduplication view
///
/// Displays deduplicated mentee list with:
/// - School status
/// - Primary mentor
/// - Duplicate detection (appears in multiple rosters)
/// - Last attendance
/// - Risk status

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../model/admin_models.dart';
import '../provider/admin_provider.dart';

class AdminMenteesView extends ConsumerWidget {
  const AdminMenteesView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menteesAsync = ref.watch(adminMenteesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mentees'),
        elevation: 0,
      ),
      body: menteesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Failed to load mentees: $err'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(adminMenteesProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (mentees) => RefreshIndicator(
          onRefresh: () async => ref.refresh(adminMenteesProvider),
          child: mentees.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person_outline, size: 48, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text(
                        'No mentees found',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: mentees.length,
                  itemBuilder: (context, index) {
                    final mentee = mentees[index];
                    return MenteeCard(mentee: mentee);
                  },
                ),
        ),
      ),
    );
  }
}

class MenteeCard extends StatelessWidget {
  final MenteeStatsModel mentee;

  const MenteeCard({
    Key? key,
    required this.mentee,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Name + Age + Risk Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              mentee.name,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (mentee.age != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue[100],
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Age ${mentee.age}',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: Colors.blue[700],
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (mentee.phone != null)
                        Text(
                          mentee.phone!,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (mentee.isAtRisk)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red[100],
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.warning_amber, size: 14, color: Colors.red),
                        const SizedBox(width: 4),
                        Text(
                          'At Risk',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Colors.red[700],
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // School Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: _getSchoolStatusColor(mentee.schoolStatus).withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _formatSchoolStatus(mentee.schoolStatus),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: _getSchoolStatusColor(mentee.schoolStatus),
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            const SizedBox(height: 12),

            // Mentor Info
            Row(
              children: [
                Icon(Icons.person, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Primary: ${mentee.primaryMentor}',
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            // Duplicate mentors (if any)
            if (mentee.isDuplicate) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange[100],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info, size: 14, color: Colors.orange[700]),
                        const SizedBox(width: 6),
                        Text(
                          'Also mentored by:',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Colors.orange[700],
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ...mentee.otherMentors.map(
                      (mentor) => Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '• $mentor',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.orange[700],
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Attendance Info
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last Attendance',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                    Text(
                      _formatDate(mentee.lastAttendanceDate),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Sessions (30d)',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                    Text(
                      '${mentee.sessionsInPastMonth}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ],
            ),

            // Overdue warning
            if (mentee.isOverdue) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red[100],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(Icons.alarm, size: 14, color: Colors.red[700]),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'No attendance for ${mentee.daysSinceLastAttendance} days',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.red[700],
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getSchoolStatusColor(String status) {
    switch (status) {
      case 'IN_SCHOOL':
        return Colors.green;
      case 'OUT_OF_SCHOOL':
        return Colors.orange;
      case 'DROPOUT_RISK':
        return Colors.red;
      case 'GRADUATED':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  String _formatSchoolStatus(String status) {
    switch (status) {
      case 'IN_SCHOOL':
        return '🏫 In School';
      case 'OUT_OF_SCHOOL':
        return '📍 Out of School';
      case 'DROPOUT_RISK':
        return '⚠️ Dropout Risk';
      case 'GRADUATED':
        return '✅ Graduated';
      default:
        return status;
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Never';
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return DateFormat('MMM d, yyyy').format(date);
  }
}
