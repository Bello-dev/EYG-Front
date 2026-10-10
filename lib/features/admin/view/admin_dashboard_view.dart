/// Main admin dashboard view
///
/// Displays weekly overview, quick stats, and navigation to submodules:
/// - Mentor list & stats
/// - Mentee deduplication & engagement
/// - Risk flag board
/// - Session analytics
/// - Performance trends
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/admin_pin_pad.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../notifications/providers/notification_provider.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';

class AdminDashboardView extends ConsumerWidget {
  const AdminDashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekOverviewAsync = ref.watch(weekOverviewProvider);
    final pendingRisksAsync = ref.watch(adminPendingRisksProvider);
    final dailyQuotesAsync = ref.watch(adminDailyQuotesProvider);
    final unreadNotifications = ref.watch(notificationProvider).unreadCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.dashboard_title')),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(fallbackRoute: RoutePaths.settings),
        actions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                tooltip: tr('home.header_notifications'),
                icon: const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.primary,
                ),
                onPressed: () => context.push(RoutePaths.notifications),
              ),
              if (unreadNotifications > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      unreadNotifications > 9 ? '9+' : '$unreadNotifications',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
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
        child: RefreshIndicator(
          onRefresh: () async {
            ref
              ..invalidate(weekOverviewProvider)
              ..invalidate(adminRisksProvider)
              ..invalidate(adminPendingRisksProvider)
              ..invalidate(adminMentorsProvider)
              ..invalidate(adminMenteesProvider)
              ..invalidate(adminDailyQuotesProvider);
            await Future.delayed(const Duration(milliseconds: 500));
          },
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              0,
              0,
              0,
              context.viewPadding.bottom + 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _AdminHero(),
                const SizedBox(height: 20),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.pageHorizontalPadding,
                  ),
                  child: Column(
                    spacing: 24,
                    children: [
                      weekOverviewAsync.when(
                        loading: () => const _LoadingOverview(),
                        error: (err, stack) => _ErrorWidget(error: err),
                        data: (overview) =>
                            _WeekOverviewCards(overview: overview),
                      ),
                      const _QuickActionsRow(),
                      dailyQuotesAsync.when(
                        loading: () => const _LoadingOverview(),
                        error: (err, stack) => _ErrorWidget(error: err),
                        data: (quotes) =>
                            _DailyQuotesAdminSection(quotes: quotes),
                      ),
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
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.primaryDeep,
          AppColors.primaryDark,
          AppColors.primary,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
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
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                tr('admin.hero_badge'),
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              tr('admin.hero_headline'),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w900,
                height: 1.12,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              tr('admin.hero_subtitle'),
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
        tr('admin.overview_title'),
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 12),
      ResponsiveWrapGrid(
        maxColumns: 4,
        minItemWidth: 120,
        children: [
          _StatCard(
            label: tr('admin.stat_reports'),
            value: '${overview.reports.total}',
            subtitle: tr(
              'admin.stat_reports_approved',
              namedArgs: {'count': '${overview.reports.approved}'},
            ),
            color: AppColors.impact,
            icon: Icons.assignment_turned_in,
          ),
          _StatCard(
            label: tr('admin.stat_sessions'),
            value: '${overview.sessions.total}',
            subtitle: '${overview.sessions.totalHours.toStringAsFixed(1)}h',
            color: AppColors.primary,
            icon: Icons.group,
          ),
          _StatCard(
            label: tr('admin.stat_attendance'),
            value:
                '${(overview.sessions.attendanceRate * 100).toStringAsFixed(0)}%',
            subtitle: tr(
              'admin.stat_attendance_present',
              namedArgs: {
                'present': '${overview.sessions.present}',
                'total': '${overview.sessions.total}',
              },
            ),
            color: AppColors.equalityDark,
            icon: Icons.check_circle,
          ),
          _StatCard(
            label: tr('admin.stat_risks'),
            value: '${overview.risks.pending}',
            subtitle: tr('admin.stat_risks_pending'),
            color: AppColors.empowerment,
            icon: Icons.warning,
          ),
        ],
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
    width: double.infinity,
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
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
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
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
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
        tr('admin.quick_actions'),
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 12),
      ResponsiveWrapGrid(
        maxColumns: 3,
        minItemWidth: 120,
        children: [
          _ActionButton(
            label: tr('admin.action_manage_users'),
            icon: Icons.manage_accounts_outlined,
            onTap: () => context.push(RoutePaths.adminUsers),
          ),
          _ActionButton(
            label: tr('admin.action_manage_courses'),
            icon: Icons.school_outlined,
            onTap: () => context.push(RoutePaths.adminCourses),
          ),
          _ActionButton(
            label: tr('admin.action_issue_certificates'),
            icon: Icons.workspace_premium_outlined,
            onTap: () => context.push(RoutePaths.adminCertificates),
          ),
          _ActionButton(
            label: tr('admin.action_view_mentors'),
            icon: Icons.people,
            onTap: () => context.push(RoutePaths.adminMentors),
          ),
          _ActionButton(
            label: tr('admin.action_view_mentees'),
            icon: Icons.girl,
            onTap: () => context.push(RoutePaths.adminMentees),
          ),
          _ActionButton(
            label: tr('admin.action_reports'),
            icon: Icons.description_outlined,
            onTap: () => context.push(RoutePaths.adminReports),
          ),
          _ActionButton(
            label: tr('admin.action_risk_flags'),
            icon: Icons.flag,
            onTap: () => context.push(RoutePaths.adminRisks),
          ),
          _ActionButton(
            label: tr('admin.action_sessions'),
            icon: Icons.calendar_today,
            onTap: () => context.push(RoutePaths.adminSessions),
          ),
          _ActionButton(
            label: tr('admin.action_analytics'),
            icon: Icons.analytics_outlined,
            onTap: () => context.push(RoutePaths.adminAnalytics),
          ),
          _ActionButton(
            label: tr('admin.action_proxy_report'),
            icon: Icons.edit_note_outlined,
            onTap: () => context.push(RoutePaths.adminProxyReport),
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
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
    ),
  );
}

class _DailyQuotesAdminSection extends ConsumerWidget {
  const _DailyQuotesAdminSection({required this.quotes});

  final List<AdminDailyQuoteModel> quotes;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 420;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (compact) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('admin.quotes_title'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr('admin.quotes_subtitle'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _showQuoteDialog(context, ref),
                      icon: const Icon(Icons.add),
                      label: Text(tr('admin.quotes_add')),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('admin.quotes_title'),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr('admin.quotes_subtitle'),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _showQuoteDialog(context, ref),
                    icon: const Icon(Icons.add),
                    label: Text(tr('admin.quotes_add')),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            if (quotes.isEmpty)
              Text(
                tr('admin.quotes_empty'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              )
            else
              ...quotes.map((quote) => _QuoteAdminTile(quote: quote)),
          ],
        );
      },
    ),
  );

  Future<void> _showQuoteDialog(BuildContext context, WidgetRef ref) async {
    final textEnController = TextEditingController();
    final textFrController = TextEditingController();
    final authorController = TextEditingController(text: 'Omundu');

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => LayoutBuilder(
        builder: (context, constraints) {
          final dialogWidth = constraints.maxWidth < 520
              ? constraints.maxWidth
              : 520.0;

          return AlertDialog(
            insetPadding: EdgeInsets.symmetric(
              horizontal: constraints.maxWidth < 520 ? 12 : 24,
              vertical: 20,
            ),
            contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            title: Text(tr('admin.quotes_add')),
            content: SizedBox(
              width: dialogWidth,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: textEnController,
                      minLines: 3,
                      maxLines: 5,
                      decoration: InputDecoration(
                        labelText: tr('admin.quotes_text_en_label'),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: textFrController,
                      minLines: 3,
                      maxLines: 5,
                      decoration: InputDecoration(
                        labelText: tr('admin.quotes_text_fr_label'),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: authorController,
                      decoration: InputDecoration(
                        labelText: tr('admin.quotes_author_label'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            actionsOverflowButtonSpacing: 8,
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(tr('common.cancel')),
              ),
              FilledButton(
                onPressed: () async {
                  final textEn = textEnController.text.trim();
                  final textFr = textFrController.text.trim();
                  if (textEn.isEmpty || textFr.isEmpty) return;
                  final stepUp = await ensureAdminStepUp(
                    dialogContext,
                    ref.read(adminPinServiceProvider),
                  );
                  if (stepUp == null) return;
                  await ref
                      .read(adminRepositoryProvider)
                      .createDailyQuote(
                        textContentEn: textEn,
                        textContentFr: textFr,
                        author: authorController.text.trim(),
                        stepUpToken: stepUp,
                      );
                  ref.invalidate(adminDailyQuotesProvider);
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                },
                child: Text(tr('common.save')),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _QuoteAdminTile extends ConsumerWidget {
  const _QuoteAdminTile({required this.quote});

  final AdminDailyQuoteModel quote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = quote.isActive && !quote.isExpired
        ? AppColors.equalityDark
        : AppColors.textSecondary;
    final expiresLabel = DateFormat.yMMMd(
      context.locale.toString(),
    ).add_Hm().format(quote.expiresAt.toLocal());

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 460;

          final info = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.format_quote_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quote.textContent,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (quote.author.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        quote.author,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'admin.quotes_expires_at',
                        namedArgs: {'date': expiresLabel},
                      ),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final actions = Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: compact ? WrapAlignment.start : WrapAlignment.end,
            children: [
              Switch(
                value: quote.isActive,
                onChanged: (value) async {
                  final stepUp = await ensureAdminStepUp(
                    context,
                    ref.read(adminPinServiceProvider),
                  );
                  if (stepUp == null) return;
                  await ref
                      .read(adminRepositoryProvider)
                      .updateDailyQuote(
                        quote.id,
                        isActive: value,
                        stepUpToken: stepUp,
                      );
                  ref.invalidate(adminDailyQuotesProvider);
                },
              ),
              IconButton(
                tooltip: tr('common.delete'),
                onPressed: () async {
                  final stepUp = await ensureAdminStepUp(
                    context,
                    ref.read(adminPinServiceProvider),
                  );
                  if (stepUp == null) return;
                  await ref
                      .read(adminRepositoryProvider)
                      .deleteDailyQuote(quote.id, stepUpToken: stepUp);
                  ref.invalidate(adminDailyQuotesProvider);
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [info, const SizedBox(height: 12), actions],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: info),
              const SizedBox(width: 12),
              actions,
            ],
          );
        },
      ),
    );
  }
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
                tr('admin.pending_risks_title'),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.empowermentDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr('admin.pending_risks_count', namedArgs: {'count': '$count'}),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.empowerment),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => context.push('/admin/risks'),
          child: Text(tr('admin.review')),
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
          tr('admin.guide_title'),
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        _InfoItem(
          number: '1',
          title: tr('admin.guide_step1_title'),
          description: tr('admin.guide_step1_desc'),
        ),
        _InfoItem(
          number: '2',
          title: tr('admin.guide_step2_title'),
          description: tr('admin.guide_step2_desc'),
        ),
        _InfoItem(
          number: '3',
          title: tr('admin.guide_step3_title'),
          description: tr('admin.guide_step3_desc'),
        ),
        _InfoItem(
          number: '4',
          title: tr('admin.guide_step4_title'),
          description: tr('admin.guide_step4_desc'),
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
        tr('admin.overview_title'),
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
          tr('admin.dashboard_error'),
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
