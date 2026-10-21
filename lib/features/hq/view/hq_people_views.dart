import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
    return '${m.name} ${m.primaryMentor} ${m.phone ?? ''}'
        .toLowerCase()
        .contains(_query.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminMenteesProvider);
    final all = async.valueOrNull ?? const <MenteeStatsModel>[];
    final shown = all.where(_keep).toList();
    return NeoPageScaffold(
      eyebrow: context.tr('admin.users_network'),
      title: context.tr('admin.mentees_title'),
      subtitle: async.hasValue
          ? context.tr(
              'admin.mentees_network_count',
              namedArgs: {'count': '${all.length}'},
            )
          : null,
      navIndex: 2,
      onRefresh: () async {
        ref.invalidate(adminMenteesProvider);
        await ref.read(adminMenteesProvider.future);
      },
      actions: [
        NeoIconButton(
          icon: Icons.cloud_off_outlined,
          tooltip: context.tr('admin.mentees_offline_title'),
          onTap: () => context.push(RoutePaths.offlineLearners),
        ),
      ],
      children: [
        if (async.isLoading && all.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && all.isEmpty)
          NeoErrorState(
            message: '${async.error}',
            onRetry: () => ref.invalidate(adminMenteesProvider),
          )
        else ...[
          NeoStatGrid(
            columns: 3,
            tiles: [
              NeoStatTile(
                value: '${all.where((m) => m.isAtRisk).length}',
                label: context.tr('admin.at_risk'),
                color: NeoColors.accent,
                icon: Icons.warning_amber_rounded,
              ),
              NeoStatTile(
                value: '${all.where((m) => m.isOverdue).length}',
                label: context.tr('admin.mentees_overdue'),
                color: NeoColors.amber,
                icon: Icons.event_busy,
              ),
              NeoStatTile(
                value: '${all.where((m) => m.isDuplicate).length}',
                label: context.tr('admin.mentees_duplicates'),
                icon: Icons.content_copy,
              ),
            ],
          ),
          NeoSearchField(
            hint: context.tr('admin.mentees_search'),
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
          NeoFilterChips<_MenteeFilter>(
            value: _filter,
            options: {
              _MenteeFilter.all: context.tr('admin.mentees_filter_all'),
              _MenteeFilter.atRisk: context.tr('admin.at_risk'),
              _MenteeFilter.overdue: context.tr('admin.mentees_filter_overdue'),
              _MenteeFilter.duplicate: context.tr(
                'admin.mentees_filter_duplicates',
              ),
            },
            onChanged: (v) => setState(() => _filter = v),
          ),
          if (shown.isEmpty)
            NeoEmptyState(
              icon: Icons.groups_2_outlined,
              title: context.tr('admin.mentees_empty'),
              message: context.tr('admin.people_empty_filter'),
            )
          else
            for (final m in shown)
              NeoCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        NeoInitials(
                          m.name,
                          photoUrl: m.photoUrl,
                          color: m.isAtRisk
                              ? NeoColors.accent
                              : NeoColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                [
                                  m.name,
                                  if (m.age != null)
                                    context.tr(
                                      'mentee_detail.age_years',
                                      namedArgs: {'age': '${m.age}'},
                                    ),
                                ].join(' · '),
                                style: NeoText.strong,
                              ),
                              Text(
                                [
                                  context.tr(
                                    'reporting.mentor_named',
                                    namedArgs: {
                                      'name': m.primaryMentor.isEmpty
                                          ? '—'
                                          : m.primaryMentor,
                                    },
                                  ),
                                  if (m.otherMentors.isNotEmpty)
                                    context.tr(
                                      'admin.also_mentored_by',
                                      namedArgs: {
                                        'names': m.otherMentors.join(', '),
                                      },
                                    ),
                                ].join(' · '),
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
                        NeoStatusPill(label: m.schoolStatus),
                        if (m.isAtRisk)
                          NeoStatusPill(
                            label: context.tr('admin.at_risk'),
                            tone: NeoTone.danger,
                          ),
                        if (m.isDuplicate)
                          NeoStatusPill(
                            label: context.tr('admin.mentees_duplicate'),
                            tone: NeoTone.warning,
                          ),
                        NeoStatusPill(
                          label: context.tr(
                            'admin.mentees_sessions_30d',
                            namedArgs: {'count': '${m.sessionsInPastMonth}'},
                          ),
                          tone: NeoTone.info,
                        ),
                        NeoStatusPill(
                          label: m.lastAttendanceDate == null
                              ? context.tr('admin.mentees_never_seen')
                              : context.tr(
                                  'admin.mentees_seen_on',
                                  namedArgs: {
                                    'date': DateFormat(
                                      'd MMM',
                                      context.locale.toString(),
                                    ).format(m.lastAttendanceDate!.toLocal()),
                                  },
                                ),
                          tone: m.isOverdue ? NeoTone.warning : NeoTone.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        NeoChip(
                          label: context.tr('admin.mentees_profile'),
                          icon: Icons.person_outline,
                          compact: true,
                          onTap: () => context.push(
                            RoutePaths.menteeDetailPath(m.menteeId),
                          ),
                        ),
                        NeoChip(
                          label: context.tr('mentee_detail.report_risk'),
                          icon: Icons.warning_amber_rounded,
                          compact: true,
                          signal: true,
                          onTap: () => showMaquetteRiskDrawer(
                            context,
                            ref,
                            menteeId: m.menteeId,
                            menteeName: m.name,
                            onSubmitted: () =>
                                ref.invalidate(adminMenteesProvider),
                          ),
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
    return _query.isEmpty ||
        '${m.name} ${m.placeLabel} ${m.phone ?? ''}'.toLowerCase().contains(
          _query.toLowerCase(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminMentorsProvider);
    final all = async.valueOrNull ?? const <MentorStatsModel>[];
    final shown = all.where(_keep).toList();
    return NeoPageScaffold(
      eyebrow: context.tr('admin.users_network'),
      title: context.tr('admin.mentors_title'),
      subtitle: async.hasValue
          ? context.tr(
              'admin.mentors_summary',
              namedArgs: {
                'count': '${all.length}',
                'certified': '${all.where((m) => m.isCertified).length}',
              },
            )
          : null,
      navIndex: 2,
      onRefresh: () async {
        ref.invalidate(adminMentorsProvider);
        await ref.read(adminMentorsProvider.future);
      },
      actions: [
        NeoIconButton(
          icon: Icons.file_download_outlined,
          tooltip: context.tr('admin.export_mentors'),
          onTap: () => hqExportCsv(context, ref, 'mentors'),
        ),
      ],
      children: [
        if (async.isLoading && all.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && all.isEmpty)
          NeoErrorState(
            message: '${async.error}',
            onRetry: () => ref.invalidate(adminMentorsProvider),
          )
        else ...[
          NeoSearchField(
            hint: context.tr('admin.mentors_search'),
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
          NeoFilterChips<_MentorFilter>(
            value: _filter,
            options: {
              _MentorFilter.all: context.tr('admin.mentees_filter_all'),
              _MentorFilter.missing: context.tr('admin.mentors_missing_report'),
              _MentorFilter.inactive: context.tr('admin.mentors_inactive'),
              _MentorFilter.risks: context.tr('admin.mentors_with_alerts'),
              _MentorFilter.uncertified: context.tr('admin.mentor_in_training'),
            },
            onChanged: (v) => setState(() => _filter = v),
          ),
          if (shown.isEmpty)
            NeoEmptyState(
              icon: Icons.groups,
              title: context.tr('admin.mentors_empty'),
              message: context.tr('admin.people_empty_filter'),
            )
          else
            NeoCard(
              child: Column(
                children: [
                  for (var i = 0; i < shown.length; i++)
                    NeoListRow(
                      leading: NeoInitials(
                        shown[i].name,
                        photoUrl: shown[i].photoUrl,
                        color: shown[i].isCertified
                            ? NeoColors.primary
                            : NeoColors.amber,
                      ),
                      title: shown[i].name,
                      subtitle: [
                        if (shown[i].placeLabel.isNotEmpty) shown[i].placeLabel,
                        context.tr(
                          'admin.mentors_report_count',
                          namedArgs: {'count': '${shown[i].totalReports}'},
                        ),
                        context.tr(
                          'admin.mentors_mentee_count',
                          namedArgs: {
                            'active': '${shown[i].activeMentees}',
                            'total': '${shown[i].totalMentees}',
                          },
                        ),
                        '${shown[i].totalHours.round()} h',
                        '${shown[i].xpBalance} Germs',
                      ].join(' · '),
                      trailing: shown[i].hasRisks
                          ? NeoStatusPill(
                              label: context.tr(
                                'admin.mentors_alert_count',
                                namedArgs: {
                                  'count': '${shown[i].riskFlags.length}',
                                },
                              ),
                              tone: NeoTone.danger,
                            )
                          : (shown[i].isMissingReports
                                ? NeoStatusPill(
                                    label: context.tr(
                                      'admin.mentors_report_due',
                                    ),
                                    tone: NeoTone.warning,
                                  )
                                : null),
                      showDivider: i < shown.length - 1,
                      onTap: () => context.push(
                        RoutePaths.teamMentorPath(shown[i].mentorId),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
