import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/auth/access_control.dart';
import '../../../core/di/current_user_provider.dart';
import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/whatsapp_contact.dart';
import '../../admin/provider/admin_provider.dart';
import '../../home/widgets/maquette_role_drawers.dart';
import '../../mentorship/providers/mentorship_provider.dart';
import '../../reporting/widgets/neo_report_body.dart';
import '../../reporting/widgets/report_review_layout.dart';
import '../supervision_providers.dart';
import '../widgets/proxy_report_drawer.dart';

/// Fiche 3D d’une mentore pour le chef : activité, formation, bénéficiaires, rapports.
class MentorProfileView extends ConsumerWidget {
  const MentorProfileView({super.key, required this.mentorId});

  final String mentorId;

  void _refresh(WidgetRef ref) {
    ref
      ..invalidate(adminMentorDetailProvider(mentorId))
      ..invalidate(mentorMenteesProvider(mentorId))
      ..invalidate(mentorProgressProvider(mentorId))
      ..invalidate(sectorReportsProvider(mentorId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(adminMentorDetailProvider(mentorId));
    final mentor = detail.valueOrNull;
    final user = ref.watch(currentUserProvider).valueOrNull;
    final canOpenMentee =
        user != null && AccessControl.hasMentorWorkspace(user);

    if (mentor == null) {
      return NeoPageScaffold(
        eyebrow: context.tr('admin.mentor_team'),
        title: context.tr('admin.mentor_detail_title'),
        navIndex: 1,
        children: [
          if (detail.hasError)
            NeoErrorState(
              message: '${detail.error}',
              onRetry: () => _refresh(ref),
            )
          else
            const NeoLoadingState(),
        ],
      );
    }

    final phone = (mentor.phone ?? '').replaceAll(RegExp('[^0-9]'), '');
    final mentees = ref.watch(mentorMenteesProvider(mentorId));
    final progress = ref.watch(mentorProgressProvider(mentorId));
    final reports = ref.watch(sectorReportsProvider(mentorId));
    final lastActive = mentor.lastActive;

    return NeoPageScaffold(
      eyebrow: context.tr('admin.mentor_team'),
      title: mentor.name,
      subtitle: [
        if (mentor.city.isNotEmpty) mentor.city,
        context.tr(
          mentor.isCertified
              ? 'admin.mentor_certified'
              : 'admin.mentor_in_training',
        ),
      ].join(' · '),
      navIndex: 1,
      onRefresh: () async => _refresh(ref),
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  NeoInitials(mentor.name, photoUrl: mentor.photoUrl, size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(mentor.name, style: NeoText.heading),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            NeoStatusPill(
                              label: context.tr(
                                mentor.isCertified
                                    ? 'admin.badge_certified'
                                    : 'admin.badge_not_cert',
                              ),
                              tone: mentor.isCertified
                                  ? NeoTone.success
                                  : NeoTone.warning,
                            ),
                            NeoStatusPill(
                              label: context.tr(
                                mentor.reportsThisWeek > 0
                                    ? 'admin.mentor_report_sent'
                                    : 'admin.mentor_report_expected',
                              ),
                              tone: mentor.reportsThisWeek > 0
                                  ? NeoTone.success
                                  : NeoTone.danger,
                            ),
                          ],
                        ),
                        if (lastActive != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              context.tr(
                                'admin.mentor_active_on',
                                namedArgs: {
                                  'date': DateFormat(
                                    'd MMM yyyy',
                                    context.locale.toString(),
                                  ).format(lastActive.toLocal()),
                                },
                              ),
                              style: NeoText.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (phone.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    WhatsAppButton(
                      onPressed: () => openWhatsAppDraft(
                        context,
                        phone: phone,
                        name: mentor.name,
                        topic: 'mentor',
                      ),
                    ),
                    const SizedBox(width: 8),
                    NeoChip(
                      label: context.tr('mentee_detail.call'),
                      icon: Icons.call_outlined,
                      onTap: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        NeoStatGrid(
          tiles: [
            NeoStatTile(
              value: '${mentor.totalReports}',
              label: context.tr('admin.mentor_reports_sent'),
              icon: Icons.description_outlined,
            ),
            NeoStatTile(
              value: '${mentor.activeMentees}/${mentor.capacity}',
              label: context.tr('admin.mentor_active_mentees'),
              color: NeoColors.green,
              icon: Icons.groups_2_outlined,
            ),
            NeoStatTile(
              value: '${mentor.reportComplianceRate}%',
              label: context.tr('admin.mentor_report_compliance'),
              color: NeoColors.green,
              icon: Icons.fact_check_outlined,
            ),
            NeoStatTile(
              value: '${mentor.sessions}',
              label: context.tr('admin.mentor_sessions'),
              icon: Icons.event_available_outlined,
            ),
            NeoStatTile(
              value: '${mentor.totalHours.round()} h',
              label: context.tr('admin.mentor_hours'),
              color: NeoColors.amber,
              icon: Icons.schedule,
            ),
            NeoStatTile(
              value: '${mentor.riskFlags.length}',
              label: context.tr('admin.risks_title'),
              color: NeoColors.accent,
              icon: Icons.warning_amber_rounded,
            ),
          ],
        ),
        LedgeButton(
          expand: true,
          icon: Icons.edit_note,
          label: context.tr('admin.mentor_proxy_report'),
          color: NeoColors.primary,
          ledge: NeoColors.ledgeBlue,
          onPressed: () async {
            if (await showProxyReportDrawer(context, mentorId: mentorId)) {
              _refresh(ref);
            }
          },
        ),
        if (mentor.menteeActivity.isNotEmpty)
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(context.tr('mentor_activity.title')),
                for (final activity in mentor.menteeActivity)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${activity['name'] ?? ''}',
                          style: NeoText.strong,
                        ),
                        Text(
                          context.tr(
                            'mentor_activity.summary',
                            namedArgs: {
                              'sessions': '${activity['sessions'] ?? 0}',
                              'present': '${activity['present'] ?? 0}',
                              'absent': '${activity['absent'] ?? 0}',
                              'risks':
                                  '${activity['openRisks'] ?? activity['open_risks'] ?? 0}',
                            },
                          ),
                          style: NeoText.muted,
                        ),
                        if (activity['lastActivity'] != null ||
                            activity['last_activity'] != null)
                          Text(
                            '${activity['lastActivity'] ?? activity['last_activity']}',
                            style: NeoText.muted,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoSectionTitle(
                context.tr('admin.mentor_training'),
                icon: Icons.school_outlined,
              ),
              const SizedBox(height: 8),
              progress.when(
                loading: () => const LinearProgressIndicator(minHeight: 3),
                error: (e, _) => Text(
                  context.tr('admin.mentor_progress_unavailable'),
                  style: NeoText.muted,
                ),
                data: (payload) {
                  final courses =
                      (payload['courses'] as List<dynamic>? ?? const [])
                          .whereType<Map>()
                          .toList();
                  if (courses.isEmpty) {
                    return Text(
                      context.tr('admin.mentor_no_courses'),
                      style: NeoText.muted,
                    );
                  }
                  return Column(
                    children: [
                      for (final course in courses)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Builder(
                            builder: (context) {
                              final percent =
                                  ((course['progressPercent'] ??
                                              course['progress_percent'] ??
                                              0)
                                          as num)
                                      .toDouble();
                              final done =
                                  course['completedModules'] ??
                                  course['completed_modules'] ??
                                  0;
                              final total =
                                  course['totalModules'] ??
                                  course['total_modules'] ??
                                  0;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${course['title'] ?? ''}',
                                          style: NeoText.strong,
                                        ),
                                      ),
                                      Text(
                                        '${percent.round()}%',
                                        style: NeoText.strong.copyWith(
                                          color: NeoColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  NeoBar3DTrack(
                                    progress: percent / 100,
                                    color: percent >= 100
                                        ? NeoColors.green
                                        : NeoColors.primary,
                                    height: 10,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$done/$total modules',
                                    style: NeoText.muted,
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoSectionTitle(
                context.tr('admin.mentees_title'),
                icon: Icons.groups_2_outlined,
              ),
              const SizedBox(height: 4),
              mentees.when(
                loading: () => const LinearProgressIndicator(minHeight: 3),
                error: (e, _) => Text(
                  context.tr('admin.mentor_list_unavailable'),
                  style: NeoText.muted,
                ),
                data: (rows) {
                  if (rows.isEmpty) {
                    return Text(
                      context.tr('admin.mentor_no_mentees'),
                      style: NeoText.muted,
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < rows.length; i++)
                        NeoListRow(
                          leading: NeoInitials(
                            '${rows[i]['name'] ?? ''}',
                            photoUrl:
                                '${rows[i]['photo_url'] ?? rows[i]['photoUrl'] ?? ''}',
                            size: 30,
                          ),
                          title: '${rows[i]['name'] ?? ''}',
                          subtitle: [
                            '${rows[i]['schoolName'] ?? rows[i]['school_name'] ?? ''}',
                            '${rows[i]['schoolStatus'] ?? rows[i]['school_status'] ?? ''}',
                          ].where((s) => s.isNotEmpty).join(' · '),
                          showDivider: i < rows.length - 1,
                          trailing: NeoChip(
                            label: context.tr('mentee_detail.report_risk'),
                            compact: true,
                            signal: true,
                            onTap: () async {
                              await ref
                                  .read(mentorshipProvider.notifier)
                                  .loadMentees();
                              if (context.mounted) {
                                await showMaquetteRiskDrawer(
                                  context,
                                  ref,
                                  menteeId: '${rows[i]['id']}',
                                );
                              }
                            },
                          ),
                          onTap: canOpenMentee
                              ? () => context.push(
                                  RoutePaths.menteeDetailPath(
                                    '${rows[i]['id']}',
                                  ),
                                )
                              : null,
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoSectionTitle(
                context.tr('admin.reports_title'),
                icon: Icons.description_outlined,
                trailing: NeoChip(
                  label: context.tr('admin.mentor_view_all'),
                  compact: true,
                  onTap: () => context.push(
                    RoutePaths.sectorReportsPath(
                      mentorId: mentorId,
                      mentorName: mentor.name,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              reports.when(
                loading: () => const LinearProgressIndicator(minHeight: 3),
                error: (e, _) => Text(
                  context.tr('admin.mentor_reports_unavailable'),
                  style: NeoText.muted,
                ),
                data: (rows) {
                  if (rows.isEmpty) {
                    return Text(
                      context.tr('admin.mentor_no_reports'),
                      style: NeoText.muted,
                    );
                  }
                  final shown = rows.take(5).map(reportFromDashboard).toList();
                  return Column(
                    children: [
                      for (var i = 0; i < shown.length; i++)
                        NeoListRow(
                          title: reportDateLabel(shown[i]),
                          subtitle: shown[i].sessions.isEmpty
                              ? null
                              : context.tr(
                                  'reporting.present_count',
                                  namedArgs: {
                                    'present':
                                        '${shown[i].sessions.where((s) => s.status == 'PRESENT').length}',
                                    'total': '${shown[i].sessions.length}',
                                  },
                                ),
                          trailing: NeoStatusPill(
                            label: reportStatusLabel(shown[i].status),
                            tone: reportStatusTone(shown[i].status),
                          ),
                          showDivider: i < shown.length - 1,
                          onTap: () => context.push(
                            RoutePaths.reviewReportPath(shown[i].id),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
