/// Admin mentees deduplication view
///
/// Displays deduplicated mentee list with:
/// - School status
/// - Primary mentor
/// - Duplicate detection (appears in multiple rosters)
/// - Last attendance
/// - Risk status
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../reporting/widgets/flag_risk_dialog.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';

class AdminMenteesView extends ConsumerWidget {
  const AdminMenteesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menteesAsync = ref.watch(adminMenteesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.mentees_title')),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
        actions: [
          TextButton.icon(
            onPressed: () => context.push(RoutePaths.offlineLearners),
            icon: const Icon(Icons.school_outlined, size: 18),
            label: Text(tr('admin.mentees_offline_action')),
          ),
        ],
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
        child: menteesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text(tr('admin.mentees_error', namedArgs: {'error': '$err'})),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.refresh(adminMenteesProvider),
                  child: Text(tr('common.retry')),
                ),
              ],
            ),
          ),
          data: (mentees) => RefreshIndicator(
            onRefresh: () async => ref.refresh(adminMenteesProvider),
            child: ListView(
              padding: context.listPagePadding,
              children: [
                _OfflineMenteesEntryCard(
                  onTap: () => context.push(RoutePaths.offlineLearners),
                ),
                const SizedBox(height: 16),
                if (mentees.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.person_outline,
                          size: 48,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          tr('admin.mentees_empty'),
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else
                  ...mentees.map((mentee) => MenteeCard(mentee: mentee)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineMenteesEntryCard extends StatelessWidget {
  const _OfflineMenteesEntryCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.14)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.school_outlined,
                  color: AppColors.primaryDeep,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('admin.mentees_offline_title'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('admin.mentees_offline_subtitle'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    ),
  );
}

class MenteeCard extends ConsumerWidget {
  const MenteeCard({super.key, required this.mentee});
  final MenteeStatsModel mentee;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.07),
          blurRadius: 26,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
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
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w900,
                                ),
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
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              tr(
                                'admin.age_badge',
                                namedArgs: {'age': '${mentee.age}'},
                              ),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: AppColors.primaryDark,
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
                          color: AppColors.textSecondary,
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
                    color: AppColors.empowerment.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.warning_amber,
                        size: 14,
                        color: AppColors.empowerment,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        tr('admin.at_risk'),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.empowermentDark,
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
              color: _getSchoolStatusColor(
                mentee.schoolStatus,
              ).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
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
              const Icon(
                Icons.person,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr(
                    'admin.primary_mentor',
                    namedArgs: {'name': mentee.primaryMentor},
                  ),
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
                color: AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.info,
                        size: 14,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        tr('admin.also_mentored_by'),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.warning,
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
                          color: AppColors.warning,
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
          Wrap(
            spacing: 24,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('admin.last_attendance'),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      _formatDate(mentee.lastAttendanceDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      tr('admin.sessions_30d'),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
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
              ),
            ],
          ),

          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final saved = await showFlagRiskDialog(
                  context: context,
                  ref: ref,
                  menteeId: mentee.menteeId,
                  menteeName: mentee.name,
                );
                if (saved && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(tr('admin.flag_risk_success'))),
                  );
                  ref.invalidate(adminMenteesProvider);
                }
              },
              icon: const Icon(Icons.flag_outlined),
              label: Text(tr('admin.flag_risk')),
            ),
          ),

          // Overdue warning
          if (mentee.isOverdue) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.empowerment.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.alarm,
                    size: 14,
                    color: AppColors.empowerment,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tr(
                        'admin.overdue_attendance',
                        namedArgs: {
                          'days': '${mentee.daysSinceLastAttendance}',
                        },
                      ),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.empowermentDark,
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

  Color _getSchoolStatusColor(String status) {
    switch (status) {
      case 'IN_SCHOOL':
        return AppColors.impact;
      case 'OUT_OF_SCHOOL':
        return AppColors.warning;
      case 'DROPOUT_RISK':
        return AppColors.empowerment;
      case 'GRADUATED':
        return AppColors.primary;
      default:
        return AppColors.textSecondary;
    }
  }

  String _formatSchoolStatus(String status) {
    switch (status) {
      case 'IN_SCHOOL':
        return tr('admin.school_in_school');
      case 'OUT_OF_SCHOOL':
        return tr('admin.school_out_of_school');
      case 'DROPOUT_RISK':
        return tr('admin.school_dropout_risk');
      case 'GRADUATED':
        return tr('admin.school_graduated');
      default:
        return status;
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return tr('common.never');
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) return tr('common.today');
    if (diff.inDays == 1) return tr('common.yesterday');
    if (diff.inDays < 7) {
      return tr('common.days_ago', namedArgs: {'days': '${diff.inDays}'});
    }
    return DateFormat('MMM d, yyyy').format(date);
  }
}
