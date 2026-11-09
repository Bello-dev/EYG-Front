import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/neo/neo_page.dart';
import '../../../core/router/app_router.dart';
import '../../admin/provider/admin_provider.dart';
import '../../hq/hq_common.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';
import 'mentor_ranking_card.dart';
import 'neo_material_symbols.dart';

class AdminHqAnalyticsHome extends ConsumerStatefulWidget {
  const AdminHqAnalyticsHome({super.key, this.refreshToken = 0});

  final int refreshToken;

  @override
  ConsumerState<AdminHqAnalyticsHome> createState() =>
      _AdminHqAnalyticsHomeState();
}

class _AdminHqAnalyticsHomeState extends ConsumerState<AdminHqAnalyticsHome> {
  @override
  void didUpdateWidget(covariant AdminHqAnalyticsHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      ref
        ..invalidate(hqV2AnalyticsProvider)
        ..invalidate(mentorRankingProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final analyticsAsync = ref.watch(hqV2AnalyticsProvider);
    return analyticsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (_, _) => Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          context.tr('home.analytics_load_failed'),
          style: const TextStyle(fontFamily: 'Inter', color: Color(0xFF5B6A70)),
        ),
      ),
      data: (data) => RefreshIndicator(
        onRefresh: () async => ref
          ..invalidate(hqV2AnalyticsProvider)
          ..invalidate(mentorRankingProvider),
        child: _AnalyticsBody(data: data),
      ),
    );
  }
}

class _AnalyticsBody extends StatelessWidget {
  const _AnalyticsBody({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final kpis = (data['kpis'] as List?)?.cast<Map>() ?? const [];
    final pipeline = (data['pipeline'] as List?)?.cast<Map>() ?? const [];
    final modules =
        (data['modules'] as List?)
            ?.map((row) => Map<String, dynamic>.from(row as Map))
            .toList() ??
        const [];
    final weeks =
        (data['weeks'] as List?)
            ?.map((row) => Map<String, dynamic>.from(row as Map))
            .toList() ??
        const [];
    final school = Map<String, dynamic>.from(
      data['mentee_school'] as Map? ?? {},
    );
    final modes = Map<String, dynamic>.from(
      data['session_modes'] as Map? ?? {},
    );
    final protection = Map<String, dynamic>.from(
      data['protection'] as Map? ?? {},
    );
    final sectors = (data['sectors'] as List?)?.cast<Map>() ?? const [];
    final streaks =
        (data['streak_buckets'] as List?)
            ?.map((row) => Map<String, dynamic>.from(row as Map))
            .toList() ??
        const [];
    final sessionsSummary = Map<String, dynamic>.from(
      data['sessions_summary'] as Map? ?? {},
    );
    final avgMentees = Map<String, dynamic>.from(
      data['avg_mentees_per_mentor'] as Map? ?? {},
    );
    final engagement = Map<String, dynamic>.from(
      data['mentor_engagement'] as Map? ?? {},
    );
    final regionsAtRisk = Map<String, dynamic>.from(
      data['regions_at_risk'] as Map? ?? {},
    );
    final temporal = Map<String, dynamic>.from(data['temporal'] as Map? ?? {});
    final protectionTypes = _effectiveProtectionTypes(protection);
    final weekNumber = data['week_number'] ?? data['weekNumber'] ?? '';
    final updated = _updatedLabel(context, data['generated_at']?.toString());
    final menteeTotal = _int(school['total']);
    final moduleInsight = _moduleInsight(context, modules);
    final schoolBreakdown = Map<String, dynamic>.from(
      data['mentee_school_breakdown'] as Map? ?? {},
    );
    var breakdownMenteeTotal = _int(schoolBreakdown['total'] ?? menteeTotal);
    var schooledCount = _int(schoolBreakdown['schooled_count']);
    var nonSchooledCount = _int(schoolBreakdown['non_schooled_count']);
    var schooledPct = _int(schoolBreakdown['schooled_percent']);
    var nonSchooledPct = _int(schoolBreakdown['non_schooled_percent']);
    final distinctSchools = _int(schoolBreakdown['distinct_schools']);
    if (schoolBreakdown.isEmpty) {
      schooledCount =
          _int(school['enrolled']) +
          _int(school['graduated']) +
          _int(school['dropout_risk']);
      nonSchooledCount = _int(school['dropped_out']) + _int(school['other']);
      breakdownMenteeTotal = schooledCount + nonSchooledCount;
      if (breakdownMenteeTotal > 0) {
        schooledPct = ((schooledCount / breakdownMenteeTotal) * 100).round();
        nonSchooledPct = 100 - schooledPct;
      }
    }
    final solidarityShop = _int(data['solidarity_shop_redemptions_month']);
    final dropoutAvoided = _int(
      data['dropout_avoided_month'] ??
          _kpiValue(kpis, context.tr('home.analytics_dropout_kpi_alias')),
    );
    final resolutionHours = protection['avg_resolution_hours'];
    final moduleWeakIndex = _weakestModuleIndex(modules);
    final protectionMax = _protectionBarMaxFromRows(protectionTypes);

    return ListView(
      padding: MaquetteLayout.scrollPaddingFor(context),
      physics: const AlwaysScrollableScrollPhysics(),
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
                          context.tr('home.analytics_national_dashboard'),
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
                          context.tr(
                            'home.analytics_key_metrics_week',
                            namedArgs: {'week': '$weekNumber'},
                          ),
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
                  if (updated != null)
                    NeoChip(label: updated, done: true, compact: true),
                ],
              ),
              const SizedBox(height: 10),
              ResponsiveWrapGrid(
                minItemWidth: 210,
                maxColumns: 4,
                children: [
                  for (final kpi in kpis)
                    _KpiTile(map: Map<String, dynamic>.from(kpi)),
                ],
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
                context.tr('home_updates.assignments_capacity'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              ResponsiveWrapGrid(
                minItemWidth: 180,
                children: [
                  for (final entry in {
                    'available': 'home_updates.available_mentors',
                    'full': 'home_updates.full_mentors',
                    'historical_overflow': 'home_updates.overflow_mentors',
                    'pending_requests': 'home_updates.pending_requests',
                  }.entries)
                    _KpiTile(
                      map: {
                        'value':
                            (data['mentoring_capacity'] as Map?)?[entry.key] ??
                            0,
                        'label': context.tr(entry.value),
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                context.tr('home_updates.course_progress'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              for (final course
                  in (data['learning_progress'] as List? ?? const [])) ...[
                const SizedBox(height: 12),
                Text(
                  '${course['title']}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  context.tr(
                    'home_updates.course_numbers',
                    namedArgs: {
                      'active': '${course['in_progress']}',
                      'done': '${course['completed']}',
                    },
                  ),
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value:
                      (_int(course['completed']) /
                              math.max(
                                1,
                                _int(course['completed']) +
                                    _int(course['in_progress']),
                              ))
                          .clamp(0, 1),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoListRow(
                showDivider: false,
                leading: const Icon(
                  Icons.insights,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: context.tr('home.analytics_sessions_detail'),
                subtitle: context.tr('home.analytics_sessions_detail_hint'),
                onTap: () => context.push(RoutePaths.hqSessions),
              ),
              const SizedBox(height: 6),
              const HqExportChips(),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const MentorRankingCard(),
        const SizedBox(height: 14),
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
                          context.tr('home.analytics_mentor_pipeline'),
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: Color(0xFF0A2540),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr('home.analytics_mentor_pipeline_hint'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            color: Color(0xFF5B6A70),
                          ),
                        ),
                      ],
                    ),
                  ),
                  NeoChip(
                    label: context.tr(
                      'home.analytics_starting_mentors',
                      namedArgs: {'count': '${data['mentors'] ?? 0}'},
                    ),
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final step in pipeline)
                _PipelineStep(
                  map: Map<String, dynamic>.from(step),
                  onMatch: () => context.push(RoutePaths.hqUsers),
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
                context.tr('home.analytics_module_success'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 10),
              if (modules.isEmpty)
                Text(
                  context.tr('home.analytics_no_module_progress'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    height: 1.35,
                    color: Color(0xFF5B6A70),
                  ),
                )
              else ...[
                _NeoColumnChart(
                  values: [for (final row in modules) _int(row['percent'])],
                  labels: [for (final row in modules) '${row['label'] ?? ''}'],
                  displayValues: [
                    for (final row in modules) '${row['percent']}%',
                  ],
                  highlightIndex: moduleWeakIndex >= 0 ? moduleWeakIndex : null,
                ),
                if (moduleInsight != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFFFEDD5),
                        width: 2,
                      ),
                    ),
                    child: Row(
                      children: [
                        const NeoMaterialSymbol(
                          'insights',
                          size: 16,
                          color: Color(0xFFEC5B27),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            moduleInsight,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('home.analytics_network_growth'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 8),
              if (weeks.isEmpty)
                Text(
                  context.tr('home.analytics_no_weekly_history'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: Color(0xFF5B6A70),
                  ),
                )
              else ...[
                Text(
                  context.tr('home.analytics_certified_mentors_total'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF5B6A70),
                  ),
                ),
                _NeoLineChart(
                  values: [
                    for (final row in weeks) _int(row['certified_total']),
                  ],
                  labels: [for (final row in weeks) _weekLabel(row)],
                  color: const Color(0xFF1758A6),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('home.analytics_weekly_reports_received'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (weeks.isEmpty)
                Text(context.tr('home.analytics_no_weekly_history')),
              if (weeks.isNotEmpty) ...[
                _NeoColumnChart(
                  values: [for (final row in weeks) _int(row['reports'])],
                  labels: [for (final row in weeks) _weekLabel(row)],
                  displayValues: [for (final row in weeks) '${row['reports']}'],
                  lastBarGreen: true,
                  barHeight: 64,
                ),
                const SizedBox(height: 16),
                Text(
                  context.tr('home_updates.reporting_compliance'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(context.tr('home_updates.reporting_basis')),
                for (final row in weeks) ...[
                  const SizedBox(height: 14),
                  Text(
                    '${_weekLabel(row).replaceAll('\n', ' ')}${row['is_current'] == true ? ' · ${context.tr('home_updates.current_period')}' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    context.tr(
                      'home_updates.reporting_numbers',
                      namedArgs: {
                        'submitted': '${row['submitted_mentors'] ?? 0}',
                        'expected': '${row['expected_mentors'] ?? 0}',
                        'missing': '${row['missing_mentors'] ?? 0}',
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: (_int(row['compliance_percent']) / 100).clamp(0, 1),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(
                        'home.analytics_mentee_situation',
                        namedArgs: {'count': '$breakdownMenteeTotal'},
                      ),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                  ),
                  NeoChip(
                    label: context.tr('home.analytics_educational_impact'),
                    done: true,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _LegendDonut(
                center: '$breakdownMenteeTotal',
                caption: context.tr('home.analytics_followed'),
                items: [
                  _LegendItem(
                    context.tr('home.analytics_in_school'),
                    schooledCount,
                    const Color(0xFF1758A6),
                  ),
                  _LegendItem(
                    context.tr('home.analytics_out_of_school'),
                    nonSchooledCount,
                    const Color(0xFFF97316),
                  ),
                ],
                legendDetail: [
                  '$schooledCount · $schooledPct%',
                  '$nonSchooledCount · $nonSchooledPct%',
                ],
                footnote: distinctSchools > 0
                    ? context.tr(
                        'home.analytics_school_breakdown_with_count',
                        namedArgs: {'count': '$distinctSchools'},
                      )
                    : context.tr('home.analytics_school_breakdown'),
              ),
              if (dropoutAvoided > 0) ...[
                const SizedBox(height: 10),
                _NeoHighlightBanner(
                  icon: Icons.verified,
                  iconColor: const Color(0xFF259F4A),
                  title: context.tr(
                    'home.analytics_dropouts_avoided',
                    namedArgs: {'count': '$dropoutAvoided'},
                  ),
                  subtitle: context.tr(
                    'home.analytics_successful_interventions',
                  ),
                  background: const Color(0xFFECFDF5),
                  border: const Color(0xFFBBF7D0),
                  trailingSubtitle: true,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('home.analytics_session_modes'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 10),
              _LegendDonut(
                center: '${modes['in_person_percent'] ?? 0}%',
                caption: context.tr('admin.in_person'),
                items: [
                  _LegendItem(
                    context.tr('admin.in_person'),
                    _int(modes['in_person']),
                    const Color(0xFF1758A6),
                  ),
                  _LegendItem(
                    context.tr('home.analytics_online_whatsapp'),
                    _int(modes['remote']),
                    const Color(0xFFFFB804),
                  ),
                ],
                legendDetail: [
                  '${modes['in_person_percent'] ?? 0}%',
                  '${modes['remote_percent'] ?? 0}%',
                ],
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('home.analytics_session_modes_hint'),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9.5,
                  color: Color(0xFF5B6A70),
                ),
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
                context.tr('home.analytics_weekly_attendance'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _ProtectionStat(
                    value:
                        '${sessionsSummary['attendance_rate_percent'] ?? 0}%',
                    label: context.tr('admin.attendance_rate'),
                  ),
                  const SizedBox(width: 8),
                  _ProtectionStat(
                    value: '${sessionsSummary['total_sessions'] ?? 0}',
                    label: context.tr('home.analytics_sessions_held'),
                  ),
                  const SizedBox(width: 8),
                  _ProtectionStat(
                    value:
                        '${sessionsSummary['mentees_present_distinct'] ?? 0}',
                    label: context.tr('home.analytics_youth_seen'),
                    color: const Color(0xFF1758A6),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(
                  'home.analytics_session_summary',
                  namedArgs: {
                    'sessions':
                        '${sessionsSummary['sessions_last_6_weeks'] ?? 0}',
                    'followed': '${avgMentees['followed_month'] ?? 0}',
                    'assigned': '${avgMentees['assigned_per_mentor'] ?? 0}',
                  },
                ),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9.5,
                  height: 1.35,
                  color: Color(0xFF5B6A70),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          borderColor: const Color(0xFFEC5B27).withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('home.analytics_monthly_safeguarding'),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                  ),
                  if (_int(protection['pending']) > 0)
                    NeoChip(
                      label: context.tr(
                        'home.analytics_pending_count',
                        namedArgs: {'count': '${_int(protection['pending'])}'},
                      ),
                      alert: true,
                      compact: true,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (_int(protection['total']) == 0)
                Text(
                  context.tr('home.analytics_no_monthly_reports'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: Color(0xFF5B6A70),
                  ),
                )
              else ...[
                Row(
                  children: [
                    _ProtectionStat(
                      value:
                          '${protection['total'] ?? _int(protection['pending']) + _int(protection['resolved'])}',
                      label: context.tr('home.analytics_safeguarding_reports'),
                    ),
                    const SizedBox(width: 8),
                    _ProtectionStat(
                      value: '${protection['resolved'] ?? 0}',
                      label: context.tr('home.analytics_resolved'),
                      color: const Color(0xFF259F4A),
                    ),
                    const SizedBox(width: 8),
                    _ProtectionStat(
                      value: resolutionHours != null
                          ? '$resolutionHours h'
                          : '${_int(protection['pending'])}',
                      label: resolutionHours != null
                          ? context.tr('home.analytics_response_time')
                          : context.tr('home.analytics_pending'),
                      color: const Color(0xFFF97316),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr('home.analytics_reason_breakdown'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF5B6A70),
                  ),
                ),
                const SizedBox(height: 6),
                for (var i = 0; i < protectionTypes.length; i++)
                  _RiskBar(
                    label: _riskLabel(context, '${protectionTypes[i]['type']}'),
                    value: _int(protectionTypes[i]['total']),
                    max: protectionMax,
                    color: _riskBarColor(i),
                  ),
              ],
            ],
          ),
        ),
        if (_int(regionsAtRisk['count']) > 0) ...[
          const SizedBox(height: 14),
          NeoCard(
            borderColor: const Color(0xFFEC5B27).withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('home.analytics_sectors_to_watch'),
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: Color(0xFF0A2540),
                        ),
                      ),
                    ),
                    NeoChip(
                      label: context.tr(
                        'home.analytics_alert_count',
                        namedArgs: {'count': '${regionsAtRisk['count']}'},
                      ),
                      alert: true,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(
                    'home.analytics_watch_thresholds',
                    namedArgs: {
                      'reports':
                          '${regionsAtRisk['report_percent_threshold'] ?? 80}',
                      'risks':
                          '${regionsAtRisk['risk_percent_threshold'] ?? 5}',
                    },
                  ),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: Color(0xFF5B6A70),
                  ),
                ),
                const SizedBox(height: 8),
                for (final region
                    in (regionsAtRisk['regions'] as List?)?.cast<Map>() ??
                        const [])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      context.tr(
                        'home.analytics_region_line',
                        namedArgs: {
                          'name': '${region['name']}',
                          'reports': '${region['report_rate']}',
                          'risks': '${region['risk_percent']}',
                        },
                      ),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('home.analytics_sector_performance'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 10),
              if (sectors.isEmpty)
                Text(
                  context.tr('home.analytics_no_sector_chief'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    height: 1.35,
                    color: Color(0xFF5B6A70),
                  ),
                )
              else
                for (final sector in sectors)
                  _SectorRow(
                    map: Map<String, dynamic>.from(sector),
                    compactMetrics: true,
                  ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('home.analytics_mentor_engagement'),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                  ),
                  if (_int(engagement['below_threshold_count']) > 0)
                    NeoChip(
                      label: context.tr(
                        'home.analytics_below_threshold',
                        namedArgs: {
                          'count': '${engagement['below_threshold_count']}',
                          'threshold':
                              '${engagement['threshold_percent'] ?? 60}',
                        },
                      ),
                      alert: true,
                      compact: true,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              for (final row in _lowEngagementMentors(engagement))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      NeoInitials(
                        '${row['name'] ?? ''}',
                        photoUrl: '${row['photo_url'] ?? ''}',
                        size: 26,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${row['name']}',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A2540),
                          ),
                        ),
                      ),
                      Text(
                        '${row['engagement_percent']}%',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color:
                              _int(row['engagement_percent']) <
                                  _int(engagement['threshold_percent'])
                              ? const Color(0xFFEC5B27)
                              : const Color(0xFF259F4A),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_lowEngagementMentors(engagement).isEmpty)
                Text(
                  context.tr('home.analytics_all_engaged'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: Color(0xFF5B6A70),
                  ),
                ),
            ],
          ),
        ),
        if (temporal['best_month'] != null ||
            temporal['worst_month'] != null) ...[
          const SizedBox(height: 14),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('home.analytics_activity_trends'),
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF0A2540),
                  ),
                ),
                const SizedBox(height: 8),
                if (temporal['best_month'] != null)
                  Text(
                    context.tr(
                      'home.analytics_best_month',
                      namedArgs: {
                        'month': '${(temporal['best_month'] as Map)['label']}',
                        'sessions':
                            '${(temporal['best_month'] as Map)['sessions']}',
                      },
                    ),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: Color(0xFF259F4A),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (temporal['worst_month'] != null)
                  Text(
                    context.tr(
                      'home.analytics_weakest_month',
                      namedArgs: {
                        'month': '${(temporal['worst_month'] as Map)['label']}',
                        'sessions':
                            '${(temporal['worst_month'] as Map)['sessions']}',
                      },
                    ),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: Color(0xFFEC5B27),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('home.analytics_consistency'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0A2540),
                ),
              ),
              if (streaks.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  data['streak_basis'] == 'streak'
                      ? context.tr('home.analytics_daily_streak_basis')
                      : context.tr('home.analytics_report_days_basis'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: Color(0xFF5B6A70),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              if (streaks.isEmpty)
                Text(
                  context.tr('home.analytics_no_certified_mentor'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: Color(0xFF5B6A70),
                  ),
                )
              else
                _NeoColumnChart(
                  values: [for (final row in streaks) _int(row['percent'])],
                  labels: [for (final row in streaks) '${row['label']}'],
                  displayValues: [
                    for (final row in streaks) '${row['percent']}%',
                  ],
                  barColors: const [
                    Color(0xFFCBD5E1),
                    Color(0xFF7FA8D6),
                    Color(0xFF1758A6),
                    Color(0xFF6FCF97),
                    Color(0xFF259F4A),
                  ],
                  barHeight: 70,
                ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
                ),
                child: Text.rich(
                  TextSpan(
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: Color(0xFF5B6A70),
                    ),
                    children: [
                      TextSpan(
                        text: context.tr('home.analytics_solidarity_impact'),
                      ),
                      TextSpan(
                        text: solidarityShop > 0
                            ? context.tr(
                                'home.analytics_kits_unlocked',
                                namedArgs: {'count': '$solidarityShop'},
                              )
                            : context.tr('home.analytics_no_kits_unlocked'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0A2540),
                        ),
                      ),
                      TextSpan(
                        text: context.tr('home.analytics_solidarity_suffix'),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _weekLabel(Map row) {
  final start = DateTime.tryParse('${row['week'] ?? ''}');
  final end = DateTime.tryParse('${row['week_end'] ?? ''}');
  if (start == null) return '${row['week_label'] ?? ''}';
  return '${DateFormat('dd/MM').format(start)}\n– ${DateFormat('dd/MM').format(end ?? start.add(const Duration(days: 6)))}';
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.map});

  final Map<String, dynamic> map;

  @override
  Widget build(BuildContext context) {
    final color = _color(map['color']?.toString());
    final trend = map['trend_key'] == null
        ? map['trend']?.toString() ?? map['hint']?.toString() ?? ''
        : context.tr(
            '${map['trend_key']}',
            namedArgs: {
              for (final entry in (map['trend_args'] as Map? ?? {}).entries)
                '${entry.key}': '${entry.value}',
            },
          );
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NeoMaterialSymbol(
                map['icon']?.toString() ?? 'verified',
                color: color,
              ),
              const Spacer(),
              if (trend.isNotEmpty)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      trend,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${map['value'] ?? ''}',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w900,
              fontSize: 22,
              height: 1.1,
              color: color,
            ),
          ),
          Text(
            map['label_key'] == null
                ? '${map['label'] ?? ''}'
                : context.tr('${map['label_key']}'),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF5B6A70),
            ),
          ),
        ],
      ),
    );
  }
}

class _PipelineStep extends StatelessWidget {
  const _PipelineStep({required this.map, required this.onMatch});

  final Map<String, dynamic> map;
  final VoidCallback onMatch;

  @override
  Widget build(BuildContext context) {
    final percent = _int(map['percent']);
    final color = percent >= 60
        ? const Color(0xFF259F4A)
        : const Color(0xFF1758A6);
    final stepColor = map['action'] == true && percent < 60
        ? const Color(0xFFEC5B27)
        : color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: stepColor,
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(color: Color(0x66000000), offset: Offset(0, 2)),
                    ],
                  ),
                  child: Text(
                    '${map['step']}',
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w900,
                      fontSize: 10,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${map['title']}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: Color(0xFF0A2540),
                        ),
                      ),
                      Text(
                        '${map['detail']}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          color: Color(0xFF5B6A70),
                        ),
                      ),
                    ],
                  ),
                ),
                if (map['action'] == true)
                  NeoChip(
                    label: 'Jumeler',
                    primary: true,
                    compact: true,
                    onTap: onMatch,
                  )
                else
                  Text(
                    '$percent%',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      color: stepColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            NeoBar3DTrack(progress: percent / 100, color: stepColor),
          ],
        ),
      ),
    );
  }
}

class _LegendItem {
  const _LegendItem(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;
}

class _LegendDonut extends StatelessWidget {
  const _LegendDonut({
    required this.center,
    required this.caption,
    required this.items,
    this.legendDetail,
    this.footnote,
  });

  final String center;
  final String caption;
  final List<_LegendItem> items;
  final List<String>? legendDetail;
  final String? footnote;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 104,
        height: 104,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(104, 104),
              painter: _MultiSegmentDonutPainter(items: items),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  center,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: Color(0xFF0A2540),
                  ),
                ),
                Text(
                  caption,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 7,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF5B6A70),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: items[i].color,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        items[i].label,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0A2540),
                        ),
                      ),
                    ),
                    Text(
                      legendDetail != null && i < legendDetail!.length
                          ? legendDetail![i]
                          : '${items[i].value}',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: items[i].color,
                      ),
                    ),
                  ],
                ),
              ),
            if (footnote != null) ...[
              const SizedBox(height: 2),
              Text(
                footnote!,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9.5,
                  color: Color(0xFF5B6A70),
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _MultiSegmentDonutPainter extends CustomPainter {
  _MultiSegmentDonutPainter({required this.items});

  final List<_LegendItem> items;

  @override
  void paint(Canvas canvas, Size size) {
    final total = items.fold<int>(0, (sum, item) => sum + item.value);
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = 13.0;
    final radius = (size.shortestSide - stroke) / 2 - 2;
    final track = Paint()
      ..color = const Color(0xFFC5D0E0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    canvas.drawCircle(center, radius, track);
    if (total <= 0) return;

    var start = -math.pi / 2;
    for (final item in items) {
      if (item.value <= 0) continue;
      final sweep = (item.value / total) * 2 * math.pi;
      final arc = Paint()
        ..color = item.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        arc,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _MultiSegmentDonutPainter oldDelegate) =>
      oldDelegate.items != items;
}

class _ProtectionStat extends StatelessWidget {
  const _ProtectionStat({
    required this.value,
    required this.label,
    this.color = const Color(0xFF0A2540),
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w900,
              fontSize: 22,
              height: 1.1,
              color: color,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF5B6A70),
            ),
          ),
        ],
      ),
    ),
  );
}

class _RiskBar extends StatelessWidget {
  const _RiskBar({
    required this.label,
    required this.value,
    required this.max,
    this.color = const Color(0xFFEC5B27),
  });

  final String label;
  final int value;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              height: 1.15,
              color: Color(0xFF0A2540),
            ),
          ),
        ),
        Expanded(
          child: NeoBar3DTrack(progress: value / max, color: color),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 30,
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );
}

class _NeoHighlightBanner extends StatelessWidget {
  const _NeoHighlightBanner({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.background,
    required this.border,
    this.trailingSubtitle = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color background;
  final Color border;
  final bool trailingSubtitle;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: border),
    ),
    child: Row(
      children: [
        NeoMaterialSymbol('verified', color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0A2540),
            ),
          ),
        ),
        if (trailingSubtitle)
          Text(
            subtitle,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              color: Color(0xFF5B6A70),
            ),
          )
        else
          Text(
            subtitle,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              color: Color(0xFF5B6A70),
            ),
          ),
      ],
    ),
  );
}

class _NeoLineChart extends StatelessWidget {
  const _NeoLineChart({
    required this.values,
    required this.labels,
    required this.color,
  });

  final List<int> values;
  final List<String> labels;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 98,
    width: double.infinity,
    child: CustomPaint(
      painter: _NeoLineChartPainter(
        values: values,
        labels: labels,
        color: color,
      ),
    ),
  );
}

class _NeoLineChartPainter extends CustomPainter {
  _NeoLineChartPainter({
    required this.values,
    required this.labels,
    required this.color,
  });

  static const _w = 300.0;
  static const _h = 84.0;
  static const _viewH = 98.0; // H + 14
  static const _pad = 16.0;

  final List<int> values;
  final List<String> labels;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    canvas
      ..save()
      ..scale(size.width / _w, size.height / _viewH);

    final mn = values.reduce(math.min) - 12;
    final mx = values.reduce(math.max) + 4;
    final span = (mx - mn).toDouble();
    final step = (_w - 2 * _pad) / (values.length - 1);

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = _pad + i * step;
      final y = _h - _pad - (values[i] - mn) / span * (_h - 2 * _pad);
      points.add(Offset(x, y));
    }

    final line = _linePath(points);
    final fill = _linePath(points)
      ..lineTo(points.last.dx, _h)
      ..lineTo(points.first.dx, _h)
      ..close();
    canvas
      ..drawPath(fill, Paint()..color = color.withValues(alpha: 0.12))
      ..drawPath(
        line.shift(const Offset(0, 3)),
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

    for (var i = 0; i < points.length; i++) {
      canvas
        ..drawCircle(points[i], 4, Paint()..color = Colors.white)
        ..drawCircle(
          points[i],
          4,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      _drawCenteredText(
        canvas,
        '${values[i]}',
        points[i].dx,
        points[i].dy - 8,
        8,
        const Color(0xFF0A2540),
        FontWeight.w800,
      );
      if (i < labels.length) {
        _drawCenteredText(
          canvas,
          labels[i],
          points[i].dx,
          _h + 11,
          7.5,
          const Color(0xFF5B6A70),
          FontWeight.w600,
        );
      }
    }
    canvas.restore();
  }

  Path _linePath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    return path;
  }

  void _drawCenteredText(
    Canvas canvas,
    String text,
    double x,
    double y,
    double fontSize,
    Color color,
    FontWeight fontWeight,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: ui.TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(x - painter.width / 2, y - fontSize / 2));
  }

  @override
  bool shouldRepaint(covariant _NeoLineChartPainter oldDelegate) =>
      oldDelegate.values != values;
}

class _NeoColumnChart extends StatelessWidget {
  const _NeoColumnChart({
    required this.values,
    required this.labels,
    required this.displayValues,
    this.highlightIndex,
    this.lastBarGreen = false,
    this.barColors,
    this.barHeight = 84,
  });

  final List<int> values;
  final List<String> labels;
  final List<String> displayValues;
  final int? highlightIndex;
  final bool lastBarGreen;
  final List<Color>? barColors;
  final double barHeight;

  @override
  Widget build(BuildContext context) {
    final maxValue = values.fold<int>(1, (max, v) => v > max ? v : max);
    return SizedBox(
      height: barHeight + MediaQuery.textScalerOf(context).scale(9) * 5 + 12,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3.5),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      displayValues[i],
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: highlightIndex == i
                            ? const Color(0xFFEC5B27)
                            : const Color(0xFF0A2540),
                      ),
                    ),
                    const SizedBox(height: 4),
                    NeoCol3D(
                      height: math.max(6, values[i] / maxValue * barHeight),
                      color: _barColor(i),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF5B6A70),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _barColor(int index) {
    if (barColors != null && index < barColors!.length) {
      return barColors![index];
    }
    if (highlightIndex == index) return const Color(0xFFEC5B27);
    if (lastBarGreen) {
      if (index == values.length - 1) return const Color(0xFF259F4A);
      return const Color(0xFF7FA8D6);
    }
    return const Color(0xFF1758A6);
  }
}

class _SectorRow extends StatelessWidget {
  const _SectorRow({required this.map, this.compactMetrics = false});

  final Map<String, dynamic> map;
  final bool compactMetrics;

  @override
  Widget build(BuildContext context) {
    final rate = _int(map['report_rate']);
    final risk = double.tryParse('${map['risk_percent']}') ?? 0;
    final share = double.tryParse('${map['mentee_share_percent']}') ?? 0;
    final color = rate >= 90
        ? const Color(0xFF259F4A)
        : const Color(0xFF1758A6);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${map['name']}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: Color(0xFF0A2540),
                        ),
                      ),
                      Text(
                        compactMetrics
                            ? context.tr(
                                'home.analytics_sector_compact',
                                namedArgs: {
                                  'chief': '${map['chief']}',
                                  'mentors': '${map['mentors']}',
                                  'active': '${map['active_mentors']}',
                                  'mentees': '${map['mentees']}',
                                },
                              )
                            : context.tr(
                                'home.analytics_sector_full',
                                namedArgs: {
                                  'chief': '${map['chief']}',
                                  'mentors': '${map['mentors']}',
                                  'active': '${map['active_mentors']}',
                                  'mentees': '${map['mentees']}',
                                  'risks': '${map['open_risks'] ?? 0}',
                                },
                              ),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          color: Color(0xFF5B6A70),
                        ),
                      ),
                    ],
                  ),
                ),
                if (compactMetrics)
                  Text(
                    '$rate%',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      color: color,
                    ),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        context.tr(
                          'home.analytics_reports_percent',
                          namedArgs: {'percent': '$rate'},
                        ),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                          color: color,
                        ),
                      ),
                      Text(
                        context.tr(
                          'home.analytics_risk_percent',
                          namedArgs: {'percent': risk.toStringAsFixed(1)},
                        ),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                          fontSize: 9,
                          color: Color(0xFFEC5B27),
                        ),
                      ),
                      Text(
                        context.tr(
                          'home.analytics_network_percent',
                          namedArgs: {'percent': share.toStringAsFixed(1)},
                        ),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                          fontSize: 9,
                          color: Color(0xFF5B6A70),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 6),
            NeoBar3DTrack(progress: rate / 100, color: color),
          ],
        ),
      ),
    );
  }
}

int _int(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}

int _weakestModuleIndex(List<Map> modules) {
  if (modules.length < 2) return -1;
  var minIndex = 0;
  var minValue = _int(modules[0]['percent']);
  for (var i = 1; i < modules.length; i++) {
    final value = _int(modules[i]['percent']);
    if (value < minValue) {
      minValue = value;
      minIndex = i;
    }
  }
  return minIndex;
}

int _protectionBarMaxFromRows(List<Map<String, dynamic>> rows) {
  if (rows.isEmpty) return 1;
  return rows
      .map((row) => _int(row['total']))
      .fold<int>(1, (max, v) => v > max ? v : max);
}

List<Map<String, dynamic>> _effectiveProtectionTypes(
  Map<String, dynamic> protection,
) {
  final rows = (protection['by_type'] as List?)?.cast<Map>() ?? const [];
  final totals = {for (final row in rows) '${row['type']}': _int(row['total'])};
  const types = ['DROPOUT', 'ABSENTEEISM', 'FAMILY'];
  final mapped = [
    for (final type in types) {'type': type, 'total': totals[type] ?? 0},
  ];
  final other = rows.fold<int>(0, (sum, row) {
    final type = '${row['type']}';
    return types.contains(type) ? sum : sum + _int(row['total']);
  });
  mapped.add({'type': 'OTHER', 'total': other});
  return mapped;
}

List<Map<String, dynamic>> _lowEngagementMentors(
  Map<String, dynamic> engagement,
) {
  final mentors = (engagement['mentors'] as List?)?.cast<Map>() ?? const [];
  if (mentors.isEmpty) return const [];
  final sorted = mentors.map(Map<String, dynamic>.from).toList()
    ..sort(
      (a, b) => _int(
        a['engagement_percent'],
      ).compareTo(_int(b['engagement_percent'])),
    );
  return sorted.take(5).toList();
}

int _kpiValue(List<Map> kpis, String labelContains) {
  for (final map in kpis) {
    final label = '${map['label'] ?? ''}';
    if (label.contains(labelContains)) {
      return _int(map['value']);
    }
  }
  return 0;
}

Color _color(String? hex) {
  final raw = (hex ?? '#1758A6').replaceAll('#', '');
  if (raw.length != 6) return const Color(0xFF1758A6);
  return Color(int.parse('FF$raw', radix: 16));
}

String? _updatedLabel(BuildContext context, String? iso) {
  final date = DateTime.tryParse(iso ?? '');
  if (date == null) return null;
  return context.tr(
    'home.analytics_updated',
    namedArgs: {
      'date': DateFormat(
        'd MMM',
        context.locale.toLanguageTag(),
      ).format(date.toLocal()),
    },
  );
}

Color _riskBarColor(int index) {
  const palette = [
    Color(0xFFEC5B27),
    Color(0xFFFB923C),
    Color(0xFFFDBA74),
    Color(0xFFCBD5E1),
  ];
  return palette[index.clamp(0, palette.length - 1)];
}

String? _moduleInsight(BuildContext context, List<Map> modules) {
  if (modules.length < 2) return null;
  var worstIndex = 0;
  var worstDrop = 0;
  for (var i = 1; i < modules.length; i++) {
    final prev = _int(modules[i - 1]['percent']);
    final cur = _int(modules[i]['percent']);
    final drop = prev - cur;
    if (drop > worstDrop) {
      worstDrop = drop;
      worstIndex = i;
    }
  }
  if (worstDrop <= 0) return null;
  return context.tr(
    'home.analytics_module_insight',
    namedArgs: {
      'module': '${modules[worstIndex]['label']}',
      'points': '$worstDrop',
    },
  );
}

String _riskLabel(BuildContext context, String type) => switch (type) {
  'DROPOUT' => context.tr('home.risk_dropout_fees'),
  'ABSENTEEISM' => context.tr('home.risk_prolonged_absence'),
  'FAMILY' => context.tr('home.risk_family_emergency'),
  'GPS_MISMATCH' => context.tr('home.risk_gps_anomaly'),
  'OTHER' => context.tr('home.risk_other_difficulty'),
  _ => type.replaceAll('_', ' '),
};
