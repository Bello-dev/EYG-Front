import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../../home/widgets/maquette_role_drawers.dart';
import '../hq_common.dart';

enum _MenteeFilter { all, atRisk, overdue, duplicate }

/// Toutes les bénéficiaires du réseau : risques, doublons, assiduité.
class HqMenteesView extends ConsumerStatefulWidget {
  const HqMenteesView({super.key});

  @override
  ConsumerState<HqMenteesView> createState() => _HqMenteesViewState();
}

class _HqMenteesViewState extends ConsumerState<HqMenteesView> {
  var _filter = _MenteeFilter.all;
  var _query = '';

  bool _keep(MenteeStatsModel m) {
    final ok = switch (_filter) {
      _MenteeFilter.all => true,
      _MenteeFilter.atRisk => m.isAtRisk,
      _MenteeFilter.overdue => m.isOverdue,
      _MenteeFilter.duplicate => m.isDuplicate,
    };
    if (!ok) return false;
    if (_query.isEmpty) return true;
    return '${m.name} ${m.primaryMentor} ${m.phone ?? ''}'.toLowerCase().contains(_query.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminMenteesProvider);
    final all = async.valueOrNull ?? const <MenteeStatsModel>[];
    final shown = all.where(_keep).toList();
    return NeoPageScaffold(
      eyebrow: 'Réseau',
      title: 'Bénéficiaires',
      subtitle: async.hasValue ? '${all.length} suivies dans le réseau' : null,
      navIndex: 2,
      onRefresh: () async {
        ref.invalidate(adminMenteesProvider);
        await ref.read(adminMenteesProvider.future);
      },
      actions: [
        NeoIconButton(icon: Icons.cloud_off_outlined, tooltip: 'Apprenantes hors ligne', onTap: () => context.push(RoutePaths.offlineLearners)),
      ],
      children: [
        if (async.isLoading && all.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && all.isEmpty)
          NeoErrorState(message: '${async.error}', onRetry: () => ref.invalidate(adminMenteesProvider))
        else ...[
          NeoStatGrid(
            columns: 3,
            tiles: [
              NeoStatTile(value: '${all.where((m) => m.isAtRisk).length}', label: 'À risque', color: NeoColors.accent, icon: Icons.warning_amber_rounded),
              NeoStatTile(value: '${all.where((m) => m.isOverdue).length}', label: 'Sans séance récente', color: NeoColors.amber, icon: Icons.event_busy),
              NeoStatTile(value: '${all.where((m) => m.isDuplicate).length}', label: 'Suivies 2 fois', icon: Icons.content_copy),
            ],
          ),
          NeoSearchField(hint: 'Nom, mentore ou téléphone…', onChanged: (v) => setState(() => _query = v.trim())),
          NeoFilterChips<_MenteeFilter>(
            value: _filter,
            options: const {
              _MenteeFilter.all: 'Toutes',
              _MenteeFilter.atRisk: 'À risque',
              _MenteeFilter.overdue: 'Sans séance',
              _MenteeFilter.duplicate: 'Doublons',
            },
            onChanged: (v) => setState(() => _filter = v),
          ),
          if (shown.isEmpty)
            const NeoEmptyState(icon: Icons.groups_2_outlined, title: 'Aucune bénéficiaire', message: 'Rien pour ce filtre.')
          else
            for (final m in shown)
              NeoCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        NeoInitials(m.name, color: m.isAtRisk ? NeoColors.accent : NeoColors.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text([m.name, if (m.age != null) '${m.age} ans'].join(' · '), style: NeoText.strong),
                              Text(
                                ['Mentore : ${m.primaryMentor.isEmpty ? '—' : m.primaryMentor}', if (m.otherMentors.isNotEmpty) 'aussi ${m.otherMentors.join(', ')}'].join(' · '),
                                style: NeoText.muted,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        NeoStatusPill(label: m.schoolStatus, tone: NeoTone.neutral),
                        if (m.isAtRisk) const NeoStatusPill(label: 'À risque', tone: NeoTone.danger),
                        if (m.isDuplicate) const NeoStatusPill(label: 'Doublon', tone: NeoTone.warning),
                        NeoStatusPill(label: '${m.sessionsInPastMonth} séance${m.sessionsInPastMonth > 1 ? 's' : ''} en 30 j', tone: NeoTone.info),
                        NeoStatusPill(
                          label: m.lastAttendanceDate == null ? 'Jamais vue en séance' : 'Vue le ${DateFormat('d MMM', 'fr').format(m.lastAttendanceDate!.toLocal())}',
                          tone: m.isOverdue ? NeoTone.warning : NeoTone.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        NeoChip(label: 'Fiche', icon: Icons.person_outline, compact: true, onTap: () => context.push(RoutePaths.menteeDetailPath(m.menteeId))),
                        NeoChip(
                          label: 'Signaler',
                          icon: Icons.warning_amber_rounded,
                          compact: true,
                          signal: true,
                          onTap: () => showMaquetteRiskDrawer(context, ref, menteeId: m.menteeId, menteeName: m.name, onSubmitted: () => ref.invalidate(adminMenteesProvider)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
        ],
      ],
    );
  }
}

enum _MentorFilter { all, missing, inactive, risks, uncertified }

/// Toutes les mentores du réseau ; un appui ouvre leur fiche.
class HqMentorsView extends ConsumerStatefulWidget {
  const HqMentorsView({super.key});

  @override
  ConsumerState<HqMentorsView> createState() => _HqMentorsViewState();
}

class _HqMentorsViewState extends ConsumerState<HqMentorsView> {
  var _filter = _MentorFilter.all;
  var _query = '';

  bool _keep(MentorStatsModel m) {
    final ok = switch (_filter) {
      _MentorFilter.all => true,
      _MentorFilter.missing => m.isMissingReports,
      _MentorFilter.inactive => m.isInactive,
      _MentorFilter.risks => m.hasRisks,
      _MentorFilter.uncertified => !m.isCertified,
    };
    if (!ok) return false;
    return _query.isEmpty || '${m.name} ${m.placeLabel} ${m.phone ?? ''}'.toLowerCase().contains(_query.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminMentorsProvider);
    final all = async.valueOrNull ?? const <MentorStatsModel>[];
    final shown = all.where(_keep).toList();
    return NeoPageScaffold(
      eyebrow: 'Réseau',
      title: 'Mentores',
      subtitle: async.hasValue ? '${all.length} mentores · ${all.where((m) => m.isCertified).length} certifiées' : null,
      navIndex: 2,
      onRefresh: () async {
        ref.invalidate(adminMentorsProvider);
        await ref.read(adminMentorsProvider.future);
      },
      actions: [NeoIconButton(icon: Icons.file_download_outlined, tooltip: 'Exporter', onTap: () => hqExportCsv(context, ref, 'mentors'))],
      children: [
        if (async.isLoading && all.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && all.isEmpty)
          NeoErrorState(message: '${async.error}', onRetry: () => ref.invalidate(adminMentorsProvider))
        else ...[
          NeoSearchField(hint: 'Nom, ville ou téléphone…', onChanged: (v) => setState(() => _query = v.trim())),
          NeoFilterChips<_MentorFilter>(
            value: _filter,
            options: const {
              _MentorFilter.all: 'Toutes',
              _MentorFilter.missing: 'Rapport manquant',
              _MentorFilter.inactive: 'Inactives',
              _MentorFilter.risks: 'Avec alertes',
              _MentorFilter.uncertified: 'En formation',
            },
            onChanged: (v) => setState(() => _filter = v),
          ),
          if (shown.isEmpty)
            const NeoEmptyState(icon: Icons.groups, title: 'Aucune mentore', message: 'Rien pour ce filtre.')
          else
            NeoCard(
              child: Column(
                children: [
                  for (var i = 0; i < shown.length; i++)
                    NeoListRow(
                      leading: NeoInitials(shown[i].name, color: shown[i].isCertified ? NeoColors.primary : NeoColors.amber),
                      title: shown[i].name,
                      subtitle: [
                        if (shown[i].placeLabel.isNotEmpty) shown[i].placeLabel,
                        '${shown[i].totalReports} rapports',
                        '${shown[i].activeMentees}/${shown[i].totalMentees} bénéficiaires',
                        '${shown[i].totalHours.round()} h',
                        '${shown[i].xpBalance} Germs',
                      ].join(' · '),
                      trailing: shown[i].hasRisks
                          ? NeoStatusPill(label: '${shown[i].riskFlags.length} alerte${shown[i].riskFlags.length > 1 ? 's' : ''}', tone: NeoTone.danger)
                          : (shown[i].isMissingReports ? const NeoStatusPill(label: 'Rapport dû', tone: NeoTone.warning) : null),
                      showDivider: i < shown.length - 1,
                      onTap: () => context.push(RoutePaths.teamMentorPath(shown[i].mentorId)),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
