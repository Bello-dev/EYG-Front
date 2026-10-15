import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/auth/access_control.dart';
import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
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
    final canOpenMentee = user != null && AccessControl.hasMentorWorkspace(user);

    if (mentor == null) {
      return NeoPageScaffold(
        eyebrow: 'Équipe',
        title: 'Fiche mentore',
        navIndex: 1,
        children: [
          if (detail.hasError)
            NeoErrorState(message: '${detail.error}', onRetry: () => _refresh(ref))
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
      eyebrow: 'Équipe',
      title: mentor.name,
      subtitle: [if (mentor.city.isNotEmpty) mentor.city, mentor.isCertified ? 'Mentore certifiée' : 'En formation'].join(' · '),
      navIndex: 1,
      onRefresh: () async => _refresh(ref),
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  NeoInitials(mentor.name, size: 52),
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
                            NeoStatusPill(label: mentor.isCertified ? 'Certifiée' : 'Non certifiée', tone: mentor.isCertified ? NeoTone.success : NeoTone.warning),
                            NeoStatusPill(
                              label: mentor.reportsThisWeek > 0 ? 'Rapport envoyé cette semaine' : 'Rapport attendu',
                              tone: mentor.reportsThisWeek > 0 ? NeoTone.success : NeoTone.danger,
                            ),
                          ],
                        ),
                        if (lastActive != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text('Active le ${DateFormat('d MMM yyyy', 'fr').format(lastActive.toLocal())}', style: NeoText.muted),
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
                    WhatsAppButton(onPressed: () => launchUrl(Uri.parse('https://wa.me/$phone'), mode: LaunchMode.externalApplication)),
                    const SizedBox(width: 8),
                    NeoChip(label: 'Appeler', icon: Icons.call_outlined, onTap: () => launchUrl(Uri(scheme: 'tel', path: phone))),
                  ],
                ),
              ],
            ],
          ),
        ),
        NeoStatGrid(
          tiles: [
            NeoStatTile(value: '${mentor.totalReports}', label: 'Rapports envoyés', icon: Icons.description_outlined),
            NeoStatTile(value: '${mentor.activeMentees}/${mentor.totalMentees}', label: 'Bénéficiaires actives', color: NeoColors.green, icon: Icons.groups_2_outlined),
            NeoStatTile(value: '${mentor.totalHours.round()} h', label: 'Heures de mentorat', color: NeoColors.amber, icon: Icons.schedule),
            NeoStatTile(value: '${mentor.riskFlags.length}', label: 'Signalements', color: NeoColors.accent, icon: Icons.warning_amber_rounded),
          ],
        ),
        LedgeButton(
          expand: true,
          icon: Icons.edit_note,
          label: 'Saisir un rapport pour elle',
          color: NeoColors.primary,
          ledge: NeoColors.ledgeBlue,
          onPressed: () async {
            if (await showProxyReportDrawer(context, mentorId: mentorId)) _refresh(ref);
          },
        ),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NeoSectionTitle('Formation', icon: Icons.school_outlined),
              const SizedBox(height: 8),
              progress.when(
                loading: () => const LinearProgressIndicator(minHeight: 3),
                error: (e, _) => Text('Progression indisponible.', style: NeoText.muted),
                data: (payload) {
                  final courses = (payload['courses'] as List<dynamic>? ?? const []).whereType<Map>().toList();
                  if (courses.isEmpty) return Text('Aucun cours commencé.', style: NeoText.muted);
                  return Column(
                    children: [
                      for (final course in courses)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Builder(
                            builder: (context) {
                              final percent = ((course['progressPercent'] ?? course['progress_percent'] ?? 0) as num).toDouble();
                              final done = course['completedModules'] ?? course['completed_modules'] ?? 0;
                              final total = course['totalModules'] ?? course['total_modules'] ?? 0;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(child: Text('${course['title'] ?? ''}', style: NeoText.strong)),
                                      Text('${percent.round()}%', style: NeoText.strong.copyWith(color: NeoColors.primary)),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  NeoBar3DTrack(progress: percent / 100, color: percent >= 100 ? NeoColors.green : NeoColors.primary, height: 10),
                                  const SizedBox(height: 2),
                                  Text('$done/$total modules', style: NeoText.muted),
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
              const NeoSectionTitle('Bénéficiaires', icon: Icons.groups_2_outlined),
              const SizedBox(height: 4),
              mentees.when(
                loading: () => const LinearProgressIndicator(minHeight: 3),
                error: (e, _) => Text('Liste indisponible.', style: NeoText.muted),
                data: (rows) {
                  if (rows.isEmpty) return Text('Aucune bénéficiaire enregistrée.', style: NeoText.muted);
                  return Column(
                    children: [
                      for (var i = 0; i < rows.length; i++)
                        NeoListRow(
                          leading: NeoInitials('${rows[i]['name'] ?? ''}', size: 30),
                          title: '${rows[i]['name'] ?? ''}',
                          subtitle: [
                            '${rows[i]['schoolName'] ?? rows[i]['school_name'] ?? ''}',
                            '${rows[i]['schoolStatus'] ?? rows[i]['school_status'] ?? ''}',
                          ].where((s) => s.isNotEmpty).join(' · '),
                          showDivider: i < rows.length - 1,
                          trailing: NeoChip(
                            label: 'Signaler',
                            compact: true,
                            signal: true,
                            onTap: () async {
                              await ref.read(mentorshipProvider.notifier).loadMentees();
                              if (context.mounted) {
                                await showMaquetteRiskDrawer(context, ref, menteeId: '${rows[i]['id']}');
                              }
                            },
                          ),
                          onTap: canOpenMentee ? () => context.push(RoutePaths.menteeDetailPath('${rows[i]['id']}')) : null,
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
                'Rapports',
                icon: Icons.description_outlined,
                trailing: NeoChip(
                  label: 'Tout voir',
                  compact: true,
                  onTap: () => context.push(RoutePaths.sectorReportsPath(mentorId: mentorId, mentorName: mentor.name)),
                ),
              ),
              const SizedBox(height: 4),
              reports.when(
                loading: () => const LinearProgressIndicator(minHeight: 3),
                error: (e, _) => Text('Rapports indisponibles.', style: NeoText.muted),
                data: (rows) {
                  if (rows.isEmpty) return Text('Aucun rapport envoyé.', style: NeoText.muted);
                  final shown = rows.take(5).map(reportFromDashboard).toList();
                  return Column(
                    children: [
                      for (var i = 0; i < shown.length; i++)
                        NeoListRow(
                          title: reportDateLabel(shown[i]),
                          subtitle: shown[i].sessions.isEmpty ? null : '${shown[i].sessions.where((s) => s.status == 'PRESENT').length}/${shown[i].sessions.length} présentes',
                          trailing: NeoStatusPill(label: reportStatusLabel(shown[i].status), tone: reportStatusTone(shown[i].status)),
                          showDivider: i < shown.length - 1,
                          onTap: () => context.push(RoutePaths.reviewReportPath(shown[i].id)),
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
