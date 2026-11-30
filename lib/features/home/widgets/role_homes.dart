import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo_page.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/public_downloads_result.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../../admin/utils/export_saver.dart';
import '../../hq/hq_common.dart';
import '../../supervision/supervision_cache.dart';
import '../../supervision/supervision_providers.dart';
import '../providers/home_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_role_drawers.dart';
import 'mentor_ranking_card.dart';

class MentorCertifiedHome extends ConsumerStatefulWidget {
  const MentorCertifiedHome({
    super.key,
    this.quote,
    this.quoteAuthor,
    this.refreshToken = 0,
  });

  final String? quote;
  final String? quoteAuthor;
  final int refreshToken;

  @override
  ConsumerState<MentorCertifiedHome> createState() =>
      _MentorCertifiedHomeState();
}

class _MentorCertifiedHomeState extends ConsumerState<MentorCertifiedHome> {
  Map<String, dynamic>? _home;
  Future<void>? _pendingLoad;
  List<String> _names = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant MentorCertifiedHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      ref.invalidate(mentorRankingProvider);
      _load();
    }
  }

  Future<void> _load() =>
      _pendingLoad ??= _fetch().whenComplete(() => _pendingLoad = null);

  Future<void> _fetch() async {
    try {
      final response = await loadSupervisionSnapshot(ref, ApiEndpoints.v2Home);
      if (!mounted) return;
      setState(
        () => _home = Map<String, dynamic>.from(response['payload'] as Map),
      );
    } catch (_) {}
    try {
      final mentees = await ref
          .read(mentorRepositoryProvider)
          .getMentees(pageSize: 50);
      if (!mounted) return;
      setState(() {
        _names = mentees.items
            .map((mentee) => mentee.fullName.trim())
            .where((name) => name.isNotEmpty)
            .toList();
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeDashboardProvider, (previous, next) {
      if (previous?.isLoading == true && !next.isLoading) {
        Future.microtask(_load);
      }
    });
    final today = Map<String, dynamic>.from(_home?['today'] as Map? ?? {});
    final score = Map<String, dynamic>.from(_home?['scorecard'] as Map? ?? {});
    final reportDue =
        '${today['actionCode'] ?? today['action_code'] ?? ''}' == 'report';
    final mentees = (score['mentees'] as num?)?.toInt() ?? _names.length;
    final panel = Map<String, dynamic>.from(
      _home?['mentor_home'] as Map? ?? _home?['mentorHome'] as Map? ?? {},
    );
    final rawAssiduity =
        panel['assiduity_percent'] ?? panel['assiduityPercent'];
    final assiduity = rawAssiduity is num ? rawAssiduity.toInt() : null;
    final nextSession =
        (panel['next_session_hint'] ?? panel['nextSessionHint'])?.toString() ??
        '';
    final names = _names.isEmpty ? '' : _names.join(', ');
    final reward =
        (today['reportRewardGerms'] as num?)?.toInt() ??
        (today['report_reward_germs'] as num?)?.toInt() ??
        0;
    final deadline = _sundayLabel(today['date']?.toString());
    return HomeSectionLayout(
      children: [
        if (reportDue)
          NeoCard(
            borderColor: const Color(0xFFEC5B27).withValues(alpha: 0.4),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF6F1), Colors.white],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    NeoChip(
                      label: context.tr('home.priority_report_due'),
                      alert: true,
                      compact: true,
                    ),
                    const Spacer(),
                    if (deadline != null)
                      Text(
                        deadline,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFEC5B27),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('home.submit_weekly_report'),
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    height: 1.15,
                    color: Color(0xFF0A2540),
                  ),
                ),
                const SizedBox(height: 8),
                LedgeButton(
                  expand: true,
                  icon: Icons.assignment_turned_in,
                  label: reward > 0
                      ? context.tr(
                          'home.fill_report_reward',
                          namedArgs: {'reward': '$reward'},
                        )
                      : context.tr('home.fill_report'),
                  onPressed: () => showMaquetteReportDrawer(
                    context,
                    ref,
                    rewardGerms: reward,
                    onSubmitted: _load,
                  ),
                ),
              ],
            ),
          ),
        if (reportDue) const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      mentees == 0
                          ? context.tr('home.no_active_mentee')
                          : mentees == 1
                          ? context.tr('home.my_active_mentee')
                          : context.tr(
                              'home.my_active_mentees',
                              namedArgs: {'count': '$mentees'},
                            ),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                  ),
                  if (mentees > 0 && assiduity != null)
                    NeoChip(
                      label: context.tr(
                        'home.attendance_percent',
                        namedArgs: {'percent': '$assiduity'},
                      ),
                      done: assiduity >= 80,
                      compact: true,
                    ),
                ],
              ),
              if (nextSession.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  nextSession,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: Color(0xFF5B6A70),
                  ),
                ),
              ] else if (mentees > 0 && names.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'home.followed_mentees_names',
                    namedArgs: {'names': names},
                  ),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: Color(0xFF5B6A70),
                  ),
                ),
              ],
              if (mentees == 0) ...[
                const SizedBox(height: 10),
                LedgeButton(
                  compact: true,
                  label: context.tr('home.add_mentee').toUpperCase(),
                  icon: Icons.person_add,
                  color: const Color(0xFF1758A6),
                  ledge: const Color(0xFF0A3A6E),
                  expand: true,
                  onPressed: () =>
                      showMaquetteAddMenteeDrawer(context, ref, onAdded: _load),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        const MentorOwnRankChip(),
        const SizedBox(height: 10),
        NeoChip(
          wide: true,
          signal: true,
          icon: Icons.warning_amber_rounded,
          label: context.tr('home.report_youth_risk'),
          onTap: () => showMaquetteRiskDrawer(context, ref),
        ),
      ],
    );
  }
}

class ChiefHome extends ConsumerStatefulWidget {
  const ChiefHome({
    super.key,
    this.refreshToken = 0,
    this.quote,
    this.quoteAuthor,
  });

  final int refreshToken;
  final String? quote;
  final String? quoteAuthor;

  @override
  ConsumerState<ChiefHome> createState() => _ChiefHomeState();
}

class _ChiefHomeState extends ConsumerState<ChiefHome> {
  Map<String, dynamic>? _home;
  Future<void>? _pendingLoad;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ChiefHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      ref.invalidate(mentorRankingProvider);
      _load();
    }
  }

  Future<void> _load() =>
      _pendingLoad ??= _fetch().whenComplete(() => _pendingLoad = null);

  Future<void> _fetch() async {
    try {
      final response = await loadSupervisionSnapshot(ref, ApiEndpoints.v2Home);
      if (!mounted) return;
      setState(
        () => _home = Map<String, dynamic>.from(response['payload'] as Map),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeDashboardProvider, (previous, next) {
      if (previous?.isLoading == true && !next.isLoading) {
        Future.microtask(_load);
      }
    });
    final score = Map<String, dynamic>.from(_home?['scorecard'] as Map? ?? {});
    final calls =
        (_home?['toCall'] as List?) ?? (_home?['to_call'] as List?) ?? const [];
    final city = ref.watch(currentUserProvider).valueOrNull?.city.trim() ?? '';
    final active = score['active7d'] ?? score['active_7d'] ?? 0;
    final mentors = score['mentors'] ?? 0;
    final weekPercents = _weekPercents(
      score['reportsByWeek'] ?? score['reports_by_week'],
    );
    final weekLabels = _weekLabels(
      score['reportsByWeek'] ?? score['reports_by_week'],
    );
    final missingReports =
        (_home?['missingReportsCount'] as num?)?.toInt() ??
        (_home?['missing_reports_count'] as num?)?.toInt() ??
        0;
    return HomeSectionLayout(
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('home.team_scorecard'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: Color(0xFF1758A6),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _chiefSectorTitle(city, score),
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            height: 1.15,
                            color: Color(0xFF0A2540),
                          ),
                        ),
                      ],
                    ),
                  ),
                  NeoChip(
                    label: context.tr(
                      'home.active_percent',
                      namedArgs: {
                        'percent':
                            '${score['activePercent'] ?? score['active_percent'] ?? 0}',
                      },
                    ),
                    done: true,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _stat(
                    '$active/$mentors',
                    context.tr('home.active_mentors'),
                    const Color(0xFF1758A6),
                  ),
                  const SizedBox(width: 8),
                  _stat(
                    '${score['reportsPercent'] ?? score['reports_percent'] ?? 0}%',
                    context.tr('home.on_time_reports'),
                    const Color(0xFF259F4A),
                  ),
                  const SizedBox(width: 8),
                  _stat(
                    '${score['mentees'] ?? 0}',
                    context.tr('nav.beneficiaries'),
                    const Color(0xFF0A2540),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const SizedBox(height: 14),
        _ReportsShortcutCard(
          title: context.tr('home.team_reports'),
          subtitle: context.tr('home.team_reports_hint'),
          missingCount: missingReports,
        ),
        const SizedBox(height: 14),
        const _MentorRequestsShortcut(),
        if (weekPercents.isNotEmpty) ...[
          const SizedBox(height: 14),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('home.on_time_reports_six_weeks'),
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (_weekTrendLabel(weekPercents) != null)
                      NeoChip(
                        label: _weekTrendLabel(weekPercents)!,
                        done: true,
                        compact: true,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                PercentWeekChart(percents: weekPercents, labels: weekLabels),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        MentorRankingCard(
          title: context.tr('home.top_sector_mentors'),
          showPeriods: false,
          maxRows: 3,
        ),
        const SizedBox(height: 14),
        NeoCard(
          borderColor: const Color(0xFFEC5B27).withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.priority_high,
                    size: 16,
                    color: Color(0xFFEC5B27),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      context.tr(
                        'home.mentors_to_remind',
                        namedArgs: {'count': '${calls.length}'},
                      ),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFFEC5B27),
                      ),
                    ),
                  ),
                ],
              ),
              if (calls.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    context.tr('home.no_mentor_to_remind'),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: Color(0xFF5B6A70),
                    ),
                  ),
                ),
              for (final row in calls) ...[
                const SizedBox(height: 8),
                _callRow(Map<String, dynamic>.from(row as Map)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(String value, String label, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EAF2)),
      ),
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF5B6A70),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _callRow(Map<String, dynamic> row) {
    final phone = '${row['phone'] ?? ''}'.trim();
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EAF2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${row['name'] ?? ''}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: Color(0xFF0A2540),
                  ),
                ),
                Text(
                  'Motif : ${row['reason'] ?? ''}',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color:
                        (row['reason'] ?? '').toString().toLowerCase().contains(
                          'inactive',
                        )
                        ? const Color(0xFF64748B)
                        : const Color(0xFFEC5B27),
                  ),
                ),
              ],
            ),
          ),
          if (phone.isNotEmpty)
            WhatsAppButton(
              compact: true,
              onPressed: () {
                final digits = phone.replaceAll(RegExp('[^0-9]'), '');
                launchUrl(
                  Uri.parse('https://wa.me/$digits'),
                  mode: LaunchMode.externalApplication,
                );
              },
            ),
        ],
      ),
    );
  }
}

class AdminHome extends ConsumerStatefulWidget {
  const AdminHome({
    super.key,
    this.moduleCount = 0,
    this.refreshToken = 0,
    this.quote,
    this.quoteAuthor,
  });

  final int moduleCount;
  final int refreshToken;
  final String? quote;
  final String? quoteAuthor;

  @override
  ConsumerState<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends ConsumerState<AdminHome> {
  Map<String, dynamic>? _home;
  Future<void>? _pendingLoad;
  List<RiskFlagModel> _risks = const [];
  var _exporting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AdminHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _load();
  }

  Future<void> _load() =>
      _pendingLoad ??= _fetch().whenComplete(() => _pendingLoad = null);

  Future<void> _fetch() async {
    try {
      final response = await loadSupervisionSnapshot(ref, ApiEndpoints.v2Home);
      if (!mounted) return;
      setState(
        () => _home = Map<String, dynamic>.from(response['payload'] as Map),
      );
    } catch (_) {}
    try {
      final risks = await ref
          .read(adminRepositoryProvider)
          .getRiskFlags(statusFilter: 'pending');
      if (!mounted) return;
      setState(() => _risks = risks);
    } catch (_) {}
  }

  Future<void> _exportCsv() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final bytes = await ref
          .read(adminRepositoryProvider)
          .downloadExport(type: 'mentors', format: 'xlsx');
      final saved = await saveXlsxExport(type: 'mentors', bytes: bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('admin.export_saved', namedArgs: {'path': saved.location}),
          ),
        ),
      );
    } on DownloadCancelledException {
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('admin.export_failed'))));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeDashboardProvider, (previous, next) {
      if (previous?.isLoading == true && !next.isLoading) {
        Future.microtask(_load);
      }
    });
    final score = Map<String, dynamic>.from(_home?['scorecard'] as Map? ?? {});
    final openRisks =
        (score['openRisks'] as num?)?.toInt() ??
        (score['open_risks'] as num?)?.toInt() ??
        _risks.length;
    final shown = _risks.take(3).toList();
    final enrolled = score['menteesEnrolled'] ?? score['mentees_enrolled'];
    final graduated =
        score['menteesGraduated'] ??
        score['mentees_graduated'] ??
        score['menteesReintegrated'] ??
        score['mentees_reintegrated'];
    final menteesDetail = enrolled != null && graduated != null
        ? context.tr(
            'home.mentees_school_detail',
            namedArgs: {'enrolled': '$enrolled', 'graduated': '$graduated'},
          )
        : context.tr(
            'home.mentees_reached',
            namedArgs: {
              'count':
                  '${score['menteesTouched'] ?? score['mentees_touched'] ?? 0}',
            },
          );
    final chiefCities =
        (score['sectorChiefCities'] ?? score['sector_chief_cities'] ?? '')
            .toString()
            .trim();
    final chiefDetail = chiefCities.isNotEmpty
        ? chiefCities
        : context.tr('home.active_chiefs');
    final modules =
        (score['level1Modules'] ??
                score['level1_modules'] ??
                widget.moduleCount)
            .toString();
    final missingReports =
        (_home?['missingReportsCount'] as num?)?.toInt() ??
        (_home?['missing_reports_count'] as num?)?.toInt() ??
        0;
    return HomeSectionLayout(
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('home.field_overview'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: Color(0xFF1758A6),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr('home.network_four_pillars'),
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            height: 1.15,
                            color: Color(0xFF0A2540),
                          ),
                        ),
                      ],
                    ),
                  ),
                  NeoPrimaryChip(
                    label: context.tr('home.export_csv'),
                    onTap: _exporting ? () {} : _exportCsv,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  _pillar(
                    Icons.groups,
                    const Color(0xFF1758A6),
                    '${score['mentors'] ?? 0}',
                    context.tr('home.trained_mentors'),
                    context.tr(
                      'home.active_this_week',
                      namedArgs: {
                        'count':
                            '${score['active7d'] ?? score['active_7d'] ?? 0}',
                      },
                    ),
                    const Color(0xFF259F4A),
                  ),
                  const SizedBox(width: 8),
                  _pillar(
                    Icons.school,
                    const Color(0xFF259F4A),
                    '${score['mentees'] ?? 0}',
                    context.tr('home.followed_mentees'),
                    menteesDetail,
                    const Color(0xFF5B6A70),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _pillar(
                    Icons.map,
                    const Color(0xFFEC5B27),
                    '${score['sectorChiefs'] ?? score['sector_chiefs'] ?? 0}',
                    context.tr('home.sector_chiefs'),
                    chiefDetail,
                    const Color(0xFF5B6A70),
                  ),
                  const SizedBox(width: 8),
                  _pillar(
                    Icons.menu_book,
                    const Color(0xFF1758A6),
                    modules,
                    context.tr('home.course_modules'),
                    context.tr('home.certification_path'),
                    const Color(0xFF5B6A70),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const SizedBox(height: 14),
        _ReportsShortcutCard(
          title: context.tr('home.network_reports'),
          subtitle: context.tr('home.network_reports_hint'),
          missingCount: missingReports,
        ),
        const SizedBox(height: 14),
        const _MentorRequestsShortcut(),
        const SizedBox(height: 14),
        NeoCard(
          borderColor: const Color(0xFFEC5B27).withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.crisis_alert,
                    size: 16,
                    color: Color(0xFFEC5B27),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      context.tr(
                        'home.pending_safeguarding_alerts',
                        namedArgs: {'count': '$openRisks'},
                      ),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFFEC5B27),
                      ),
                    ),
                  ),
                  if (openRisks > 0)
                    NeoChip(
                      label: context.tr('home.urgent'),
                      alert: true,
                      compact: true,
                    ),
                ],
              ),
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    context.tr('home.no_open_alert'),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: Color(0xFF5B6A70),
                    ),
                  ),
                ),
              for (final risk in shown) ...[
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _adminRiskHeadline(risk),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: Color(0xFF0A2540),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (risk.notes ?? '').trim().isEmpty
                            ? risk.typeLabel
                            : risk.notes!.trim(),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          height: 1.35,
                          color: Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: LedgeButton(
                          label: _adminRiskActionLabel(risk.type),
                          onPressed: () => context.push(RoutePaths.hqRisks),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              NeoChip(
                label: context.tr('home.open_alert_board'),
                icon: Icons.crisis_alert,
                wide: true,
                onTap: () => context.push(RoutePaths.hqRisks),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('home.hq_management'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 4),
              NeoListRow(
                leading: const Icon(
                  Icons.fact_check_outlined,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: context.tr('home.reports_to_review'),
                subtitle: context.tr('home.reports_to_review_hint'),
                onTap: () => context.push(
                  RoutePaths.sectorReportsPath(pendingOnly: true),
                ),
              ),
              NeoListRow(
                leading: const Icon(
                  Icons.menu_book_outlined,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: context.tr('home.courses_modules'),
                subtitle: context.tr('home.courses_modules_hint'),
                onTap: () => context.push(RoutePaths.adminCourses),
              ),
              NeoListRow(
                leading: const Icon(
                  Icons.format_quote,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: context.tr('admin.quotes_title'),
                subtitle: context.tr('home.quotes_manage_hint'),
                onTap: () => context.push(RoutePaths.hqQuotes),
              ),
              NeoListRow(
                showDivider: false,
                leading: const Icon(
                  Icons.insights,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: context.tr('home.sessions_follow_up'),
                subtitle: context.tr('home.sessions_follow_up_hint'),
                onTap: () => context.push(RoutePaths.hqSessions),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('admin.exports_csv'),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 6),
              const HqExportChips(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pillar(
    IconData icon,
    Color color,
    String value,
    String title,
    String detail,
    Color detailColor,
  ) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EAF2)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF5B6A70),
            ),
          ),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: detailColor,
            ),
          ),
        ],
      ),
    ),
  );
}

String _adminRiskHeadline(RiskFlagModel risk) {
  final name = (risk.menteeName ?? '').trim();
  final city = (risk.menteeCity ?? '').trim();
  final beneficiary = name.isEmpty ? '' : _adminBeneficiaryLabel(name);
  if (city.isNotEmpty && beneficiary.isNotEmpty) {
    return tr(
      'home.risk_headline_city',
      namedArgs: {'city': city, 'beneficiary': beneficiary},
    );
  }
  if (beneficiary.isNotEmpty) {
    return tr(
      'home.risk_headline_mentee',
      namedArgs: {'beneficiary': beneficiary},
    );
  }
  return risk.typeLabel;
}

String _adminBeneficiaryLabel(String fullName) {
  final parts = fullName
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return fullName;
  if (parts.length == 1) return parts.first;
  final last = parts.last;
  final initial = last.isNotEmpty ? '${last[0].toUpperCase()}.' : '';
  return '${parts.first} $initial'.trim();
}

String _adminRiskActionLabel(String type) {
  switch (type) {
    case 'DROPOUT':
      return tr('home.risk_action_home_visit').toUpperCase();
    case 'ABSENTEEISM':
    case 'MENTEE_ABSENT':
      return tr('home.risk_action_call').toUpperCase();
    default:
      return tr('home.risk_action_alert_team').toUpperCase();
  }
}

String? _sundayLabel(String? iso) {
  final date = DateTime.tryParse(iso ?? '');
  if (date == null) return null;
  final sunday = date.add(Duration(days: DateTime.sunday - date.weekday));
  return tr(
    'home.before_sunday',
    namedArgs: {
      'date': DateFormat('d MMMM', Intl.getCurrentLocale()).format(sunday),
    },
  );
}

List<String> _weekLabels(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final row in raw)
      if (row is Map) _isoWeekLabel(DateTime.tryParse('${row['week'] ?? ''}')),
  ];
}

String _isoWeekLabel(DateTime? date) {
  if (date == null) return '';
  final thursday = date.add(Duration(days: DateTime.thursday - date.weekday));
  final firstThursday = DateTime(thursday.year, 1, 4);
  final firstMonday = firstThursday.subtract(
    Duration(days: firstThursday.weekday - DateTime.monday),
  );
  return 'S${1 + thursday.difference(firstMonday).inDays ~/ 7}';
}

String _chiefSectorTitle(String city, Map<String, dynamic> score) {
  final region =
      (score['regionLabel'] ?? score['region_label'] ?? score['region'] ?? '')
          .toString()
          .trim();
  final place = _chiefCityLabel(city);
  if (region.isNotEmpty && place.isNotEmpty) return 'Secteur $region ($place)';
  if (place.isNotEmpty) return 'Secteur $place';
  return 'Mon secteur';
}

String _chiefCityLabel(String city) {
  final trimmed = city.trim();
  if (trimmed.isEmpty) return '';
  final lower = trimmed.toLowerCase();
  if (lower.contains('yaound')) return tr('home.yaounde_short');
  if (lower.contains('douala')) return 'Dla';
  return trimmed;
}

List<int> _weekPercents(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final row in raw)
      if (row is Map)
        ((row['percent'] as num?)?.toInt() ??
            (row['percent_on_time'] as num?)?.toInt() ??
            0),
  ];
}

String? _weekTrendLabel(List<int> weeks) {
  if (weeks.length < 2) return null;
  final delta = weeks.last - weeks[weeks.length - 2];
  if (delta == 0) return null;
  final sign = delta > 0 ? '+' : '';
  return '$sign$delta pts';
}

/// Accès bien visible aux rapports (admin : tout le réseau ; chef : ses mentores).
class _ReportsShortcutCard extends ConsumerWidget {
  const _ReportsShortcutCard({
    required this.title,
    required this.subtitle,
    required this.missingCount,
  });

  final String title;
  final String subtitle;
  final int missingCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(sectorReportsProvider(null)).valueOrNull;
    final pending = rows?.where(reportNeedsReview).length;
    final today = DateTime.now();
    final thisWeek = rows?.where((r) {
      final date = DateTime.tryParse(
        '${r['weekStartDate'] ?? r['week_start_date'] ?? ''}',
      );
      return date != null && today.difference(date).inDays < 7;
    }).length;
    return NeoCard(
      borderColor: const Color(0xFFBFDBFE),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE), width: 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFBFDBFE), offset: Offset(0, 3)),
                  ],
                ),
                child: const Icon(
                  Icons.description_outlined,
                  color: Color(0xFF1758A6),
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        height: 1.35,
                        color: Color(0xFF5B6A70),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (rows != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                NeoChip(
                  label: context.tr(
                    'home.report_count',
                    namedArgs: {'count': '${rows.length}'},
                  ),
                  compact: true,
                ),
                NeoChip(
                  label: context.tr(
                    'home.this_week_count',
                    namedArgs: {'count': '$thisWeek'},
                  ),
                  compact: true,
                  done: true,
                ),
                NeoChip(
                  label: context.tr(
                    'home.pending_review_count',
                    namedArgs: {'count': '$pending'},
                  ),
                  compact: true,
                  alert: (pending ?? 0) > 0,
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          LedgeButton(
            expand: true,
            icon: Icons.manage_search,
            label: context.tr('home.view_reports').toUpperCase(),
            color: const Color(0xFF1758A6),
            ledge: const Color(0xFF0A3A6E),
            onPressed: () => context.push(RoutePaths.sectorReports),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context.push(RoutePaths.missingReports),
            icon: const Icon(Icons.notification_important_outlined),
            label: Text(
              context.tr(
                'reports_missing.shortcut_count',
                namedArgs: {'count': '$missingCount'},
              ),
            ),
          ),
          if ((pending ?? 0) > 0) ...[
            const SizedBox(height: 8),
            NeoChip(
              label: context.tr(
                'home.review_pending_reports',
                namedArgs: {'count': '$pending'},
              ),
              icon: Icons.fact_check_outlined,
              wide: true,
              alert: true,
              onTap: () =>
                  context.push(RoutePaths.sectorReportsPath(pendingOnly: true)),
            ),
          ],
        ],
      ),
    );
  }
}

class _MentorRequestsShortcut extends StatelessWidget {
  const _MentorRequestsShortcut();

  @override
  Widget build(BuildContext context) => NeoCard(
    child: Column(
      children: [
        NeoListRow(
          leading: const Icon(
            Icons.handshake_outlined,
            color: Color(0xFF1758A6),
          ),
          title: context.tr('mentor_requests.shortcut'),
          subtitle: context.tr('mentor_requests.shortcut_hint'),
          onTap: () => context.push(RoutePaths.mentorAssignmentRequests),
        ),
        NeoListRow(
          showDivider: false,
          leading: const Icon(Icons.query_stats, color: Color(0xFF1758A6)),
          title: context.tr('mentor_activity.title'),
          onTap: () => context.push('/review/mentoring-analytics'),
        ),
      ],
    ),
  );
}
