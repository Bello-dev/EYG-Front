import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo_form.dart';
import '../../../core/neo/neo_page.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/whatsapp_contact.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../../supervision/supervision_providers.dart';
import '../../supervision/widgets/proxy_report_drawer.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';

/// Chef de secteur — onglet Équipe (maquette page 8) avec fiches et relecture.
class ChiefTeamHome extends ConsumerStatefulWidget {
  const ChiefTeamHome({super.key, this.refreshToken = 0});

  final int refreshToken;

  @override
  ConsumerState<ChiefTeamHome> createState() => _ChiefTeamHomeState();
}

class _ChiefTeamHomeState extends ConsumerState<ChiefTeamHome> {
  int? _activeWeek;
  var _showAll = false;
  var _query = '';

  @override
  void initState() {
    super.initState();
    _loadScorecard();
  }

  @override
  void didUpdateWidget(covariant ChiefTeamHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      ref
        ..invalidate(adminMentorsProvider)
        ..invalidate(sectorReportsProvider);
      _loadScorecard();
    }
  }

  Future<void> _loadScorecard() async {
    try {
      final response = await ref
          .read(apiClientProvider)
          .get(ApiEndpoints.v2Home);
      final score = Map<String, dynamic>.from(
        response.data['scorecard'] as Map? ?? {},
      );
      if (!mounted) return;
      setState(
        () => _activeWeek = (score['active_7d'] ?? score['active7d'] as num?)
            ?.toInt(),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final mentorsAsync = ref.watch(adminMentorsProvider);
    final reportsAsync = ref.watch(sectorReportsProvider(null));
    final city = ref.watch(currentUserProvider).valueOrNull?.city.trim() ?? '';
    final pendingReviews = (reportsAsync.valueOrNull ?? const [])
        .where(reportNeedsReview)
        .length;

    return RefreshIndicator(
      onRefresh: () async {
        ref
          ..invalidate(adminMentorsProvider)
          ..invalidate(sectorReportsProvider);
        await _loadScorecard();
      },
      child: ListView(
        padding: MaquetteLayout.scrollPaddingFor(context),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          mentorsAsync.when(
            loading: () => const NeoLoadingState(),
            error: (_, _) => NeoErrorState(
              message: context.tr('home.team_load_failed'),
              onRetry: () => ref.invalidate(adminMentorsProvider),
            ),
            data: (mentors) {
              final active =
                  _activeWeek ??
                  mentors
                      .where(
                        (m) =>
                            m.reportsThisWeek > 0 || _daysSinceActive(m) < 14,
                      )
                      .length;
              final filtered = mentors
                  .where(
                    (m) =>
                        _query.isEmpty ||
                        m.name.toLowerCase().contains(_query.toLowerCase()),
                  )
                  .toList();
              final shown =
                  _showAll || _query.isNotEmpty || filtered.length <= 4
                  ? filtered
                  : filtered.take(4).toList();
              final remaining = filtered.length - shown.length;
              return NeoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr(
                              'home.sector_mentors_count',
                              namedArgs: {'count': '${mentors.length}'},
                            ),
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              height: 1.15,
                              color: Color(0xFF0A2540),
                            ),
                          ),
                        ),
                        if (city.isNotEmpty)
                          NeoChip(label: city, compact: true),
                      ],
                    ),
                    if (mentors.length > 6) ...[
                      const SizedBox(height: 8),
                      NeoSearchField(
                        hint: context.tr('admin.users_search_mentor'),
                        onChanged: (v) => setState(() => _query = v.trim()),
                      ),
                    ],
                    const SizedBox(height: 4),
                    if (shown.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          context.tr('home.no_sector_mentor'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: Color(0xFF5B6A70),
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < shown.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        _TeamMentorRow(mentor: shown[i]),
                      ],
                    if (remaining > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          children: [
                            Text(
                              context.tr(
                                'home.sector_mentors_remaining',
                                namedArgs: {
                                  'remaining': '$remaining',
                                  'active': '$active',
                                },
                              ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10,
                                color: Color(0xFF5B6A70),
                              ),
                            ),
                            const SizedBox(height: 6),
                            NeoChip(
                              label: context.tr('home.view_full_team'),
                              compact: true,
                              onTap: () => setState(() => _showAll = true),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: MaquetteLayout.sectionGap),
          NeoCard(
            child: Column(
              children: [
                NeoListRow(
                  leading: const Icon(
                    Icons.fact_check_outlined,
                    size: 22,
                    color: Color(0xFF1758A6),
                  ),
                  title: context.tr('home.reports_to_review'),
                  subtitle: reportsAsync.isLoading
                      ? context.tr('common.loading')
                      : (pendingReviews == 0
                            ? context.tr('home.all_reports_reviewed')
                            : context.tr(
                                'home.reports_waiting_reply',
                                namedArgs: {'count': '$pendingReviews'},
                              )),
                  trailing: pendingReviews > 0
                      ? NeoStatusPill(
                          label: '$pendingReviews',
                          tone: NeoTone.danger,
                        )
                      : null,
                  onTap: () => context.push(
                    RoutePaths.sectorReportsPath(pendingOnly: true),
                  ),
                ),
                NeoListRow(
                  showDivider: false,
                  leading: const Icon(
                    Icons.edit_note,
                    size: 22,
                    color: Color(0xFF1758A6),
                  ),
                  title: context.tr('admin.proxy_report_title'),
                  subtitle: context.tr('home.proxy_report_hint'),
                  onTap: () => showProxyReportDrawer(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _TeamRowStyle { ok, late, inactive }

class _TeamMentorRow extends StatelessWidget {
  const _TeamMentorRow({required this.mentor});

  final MentorStatsModel mentor;

  @override
  Widget build(BuildContext context) {
    final style = _rowStyle(mentor);
    final (bg, border) = switch (style) {
      _TeamRowStyle.late => (const Color(0xFFFFF7ED), const Color(0xFFFFEDD5)),
      _ => (const Color(0xFFF8FAFC), const Color(0xFFE5EAF2)),
    };
    final subtitle = _subtitle(mentor, style);
    final phone = _phoneDigits(mentor.phone);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push(RoutePaths.teamMentorPath(mentor.mentorId)),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mentor.name,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: Color(0xFF0A2540),
                    ),
                  ),
                  Text(
                    subtitle.text,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: subtitle.weight,
                      color: subtitle.color,
                    ),
                  ),
                ],
              ),
            ),
            if (phone.isNotEmpty)
              WhatsAppButton(
                compact: true,
                onPressed: () => openWhatsAppDraft(
                  context,
                  phone: phone,
                  name: mentor.name,
                  topic: style == _TeamRowStyle.late
                      ? 'missing_report'
                      : 'mentor',
                ),
              ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}

_TeamRowStyle _rowStyle(MentorStatsModel mentor) {
  if (mentor.isCertified && mentor.reportsThisWeek <= 0) {
    return _TeamRowStyle.late;
  }
  if (_daysSinceActive(mentor) >= 14) return _TeamRowStyle.inactive;
  return _TeamRowStyle.ok;
}

class _SubtitleLine {
  const _SubtitleLine(this.text, this.color, this.weight);
  final String text;
  final Color color;
  final FontWeight weight;
}

_SubtitleLine _subtitle(MentorStatsModel mentor, _TeamRowStyle style) {
  final mentees = mentor.activeMentees > 0
      ? mentor.activeMentees
      : mentor.totalMentees;
  return switch (style) {
    _TeamRowStyle.late => _SubtitleLine(
      tr('home.mentor_report_late', namedArgs: {'count': '$mentees'}),
      const Color(0xFFEC5B27),
      FontWeight.w600,
    ),
    _TeamRowStyle.inactive => _SubtitleLine(
      tr(
        'home.mentor_inactive_days',
        namedArgs: {'days': '${_daysSinceActive(mentor)}', 'count': '$mentees'},
      ),
      const Color(0xFF64748B),
      FontWeight.w500,
    ),
    _TeamRowStyle.ok => _SubtitleLine(
      tr(
        'home.mentor_status_line',
        namedArgs: {
          'count': '$mentees',
          'status': tr(
            mentor.reportsThisWeek > 0 ? 'home.report_sent' : 'home.up_to_date',
          ),
        },
      ),
      const Color(0xFF259F4A),
      FontWeight.w500,
    ),
  };
}

int _daysSinceActive(MentorStatsModel mentor) {
  final last = mentor.lastActive;
  if (last == null) return 14;
  return DateTime.now().difference(last).inDays;
}

String _phoneDigits(String? phone) {
  if (phone == null) return '';
  return phone.replaceAll(RegExp('[^0-9]'), '');
}
