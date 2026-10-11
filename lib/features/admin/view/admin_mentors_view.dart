/// Admin mentors list view
///
/// Displays all mentors with their stats:
/// - Certification status
/// - Reports submitted this week
/// - Active mentees
/// - Last active date
/// - Risk flags
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';

class AdminMentorsView extends ConsumerWidget {
  const AdminMentorsView({super.key, this.embeddedInHomeShell = false});

  final bool embeddedInHomeShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mentorsAsync = ref.watch(adminMentorsProvider);

    final list = mentorsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(tr('admin.mentors_error', namedArgs: {'error': '$err'})),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.refresh(adminMentorsProvider),
              child: Text(tr('common.retry')),
            ),
          ],
        ),
      ),
      data: (mentors) => RefreshIndicator(
        onRefresh: () async => ref.refresh(adminMentorsProvider),
        child: mentors.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.people_outline, size: 48, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(tr('admin.mentors_empty'), style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              )
            : ListView.builder(
                padding: embeddedInHomeShell ? const EdgeInsets.fromLTRB(14, 0, 14, 24) : context.listPagePadding,
                itemCount: mentors.length,
                itemBuilder: (context, index) => MentorCard(mentor: mentors[index]),
              ),
      ),
    );

    if (embeddedInHomeShell) {
      return ColoredBox(
        color: const Color(0xFFF2F5FA),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
              child: Text(
                tr('admin.mentors_title'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: Color(0xFF0A2540),
                ),
              ),
            ),
            Expanded(child: list),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.mentors_title')),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.background, AppColors.surfaceTint, AppColors.backgroundWarm],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: list,
      ),
    );
  }
}

class MentorCard extends StatelessWidget {
  const MentorCard({super.key, required this.mentor});
  final MentorStatsModel mentor;

  @override
  Widget build(BuildContext context) => Container(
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
    child: InkWell(
      onTap: () => context.push('/admin/mentors/${mentor.mentorId}'),
      borderRadius: BorderRadius.circular(26),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Name + Certification Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mentor.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w900,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mentor.email,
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
                _CertificationBadge(isCertified: mentor.isCertified),
              ],
            ),
            const SizedBox(height: 12),

            // Stats Grid
            GridView.count(
              crossAxisCount: context.responsiveValue(compact: 2, medium: 2),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.2,
              children: [
                _StatTile(
                  label: tr('admin.stat_reports'),
                  value: '${mentor.totalReports}',
                  secondary: tr(
                    'admin.stat_reports_week',
                    namedArgs: {'count': '${mentor.reportsThisWeek}'},
                  ),
                ),
                _StatTile(
                  label: tr('admin.stat_mentees'),
                  value: '${mentor.activeMentees}/${mentor.totalMentees}',
                  secondary: tr('admin.stat_mentees_ratio'),
                ),
                _StatTile(
                  label: tr('admin.stat_hours'),
                  value: '${mentor.totalHours.toStringAsFixed(1)}h',
                  secondary: tr('admin.stat_hours_secondary'),
                ),
                _StatTile(
                  label: tr('admin.stat_xp'),
                  value: '${mentor.xpBalance}',
                  secondary: tr('admin.stat_xp_secondary'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Last Active & Activities
            ResponsiveMetaWrap(
              children: [
                const Icon(
                  Icons.history,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Text(
                    tr(
                      'admin.last_active',
                      namedArgs: {'date': _formatDate(mentor.lastActive)},
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),

            // Risk Flags (if any)
            if (mentor.hasRisks) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: mentor.riskFlags
                    .map(
                      (flag) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.empowerment.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          flag.typeLabel,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: AppColors.empowermentDark,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],

            // Inactivity warning
            if (mentor.isInactive) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.warning_amber,
                      size: 14,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tr('admin.inactive_warning'),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  String _formatDate(DateTime? date) {
    if (date == null) return tr('common.never');
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0) return tr('common.today');
    if (diff.inDays == 1) return tr('common.yesterday');
    if (diff.inDays < 7) {
      return tr('common.days_ago', namedArgs: {'days': '${diff.inDays}'});
    }
    return DateFormat('MMM d').format(date);
  }
}

class _CertificationBadge extends StatelessWidget {
  const _CertificationBadge({required this.isCertified});
  final bool isCertified;

  @override
  Widget build(BuildContext context) {
    if (!isCertified) {
      return Tooltip(
        message: tr('admin.tooltip_not_certified'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.radio_button_unchecked,
                size: 14,
                color: Colors.grey,
              ),
              const SizedBox(width: 4),
              Text(
                tr('admin.badge_not_cert'),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Tooltip(
      message: tr('admin.tooltip_certified'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.green[100],
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, size: 14, color: Colors.green),
            const SizedBox(width: 4),
            Text(
              tr('admin.badge_certified'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.green[700],
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.secondary,
  });
  final String label;
  final String value;
  final String secondary;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.grey[100],
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: Colors.grey[600]),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(
          secondary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Colors.grey[500],
            fontSize: 9,
          ),
        ),
      ],
    ),
  );
}
