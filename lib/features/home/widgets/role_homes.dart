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
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../../admin/utils/export_saver.dart';
import '../../hq/hq_common.dart';
import 'home_neo_styles.dart';
import 'maquette_role_drawers.dart';
import 'mentor_ranking_card.dart';

class MentorCertifiedHome extends ConsumerStatefulWidget {
  const MentorCertifiedHome({super.key, this.quote, this.quoteAuthor, this.refreshToken = 0});

  final String? quote;
  final String? quoteAuthor;
  final int refreshToken;

  @override
  ConsumerState<MentorCertifiedHome> createState() => _MentorCertifiedHomeState();
}

class _MentorCertifiedHomeState extends ConsumerState<MentorCertifiedHome> {
  Map<String, dynamic>? _home;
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

  Future<void> _load() async {
    try {
      final response = await ref.read(apiClientProvider).get(ApiEndpoints.v2Home);
      if (!mounted) return;
      setState(() => _home = Map<String, dynamic>.from(response.data as Map));
    } catch (_) {}
    try {
      final mentees = await ref.read(mentorRepositoryProvider).getMentees(pageSize: 50);
      if (!mounted) return;
      setState(() {
        _names = mentees.items.map((mentee) => mentee.fullName.trim()).where((name) => name.isNotEmpty).toList();
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final today = Map<String, dynamic>.from(_home?['today'] as Map? ?? {});
    final score = Map<String, dynamic>.from(_home?['scorecard'] as Map? ?? {});
    final reportDue = '${today['actionCode'] ?? today['action_code'] ?? ''}' == 'report';
    final mentees = (score['mentees'] as num?)?.toInt() ?? _names.length;
    final panel = Map<String, dynamic>.from(_home?['mentor_home'] as Map? ?? _home?['mentorHome'] as Map? ?? {});
    final rawAssiduity = panel['assiduity_percent'] ?? panel['assiduityPercent'];
    final assiduity = rawAssiduity is num ? rawAssiduity.toInt() : null;
    final presencesReady = panel['presences_ready'] == true || panel['presencesReady'] == true;
    final nextSession = (panel['next_session_hint'] ?? panel['nextSessionHint'])?.toString() ?? '';
    final names = _names.isEmpty ? '' : _names.join(', ');
    final prompt = today['prompt']?.toString() ?? '';
    final reward = (today['reportRewardGerms'] as num?)?.toInt() ?? (today['report_reward_germs'] as num?)?.toInt() ?? 0;
    final deadline = _sundayLabel(today['date']?.toString());
    return Column(
      children: [
        if (reportDue)
          NeoCard(
            borderColor: const Color(0xFFEC5B27).withValues(alpha: 0.4),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF6F1), Colors.white]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const NeoChip(label: 'Priorité 1 · Rapport dû', alert: true, compact: true),
                    const Spacer(),
                    if (deadline != null)
                      Text(deadline, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFEC5B27))),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Soumettre le rapport de semaine', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, height: 1.15, color: Color(0xFF0A2540))),
                if (prompt.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(prompt, style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70))),
                ],
                if (names.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5EAF2)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.groups, color: Color(0xFF1758A6), size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(names, style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF0A2540)))),
                        if (presencesReady) const NeoChip(label: 'Présences prêtes', done: true, compact: true),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                LedgeButton(
                  expand: true,
                  icon: Icons.assignment_turned_in,
                  label: reward > 0 ? 'REMPLIR LE RAPPORT (+$reward GERMS)' : 'REMPLIR LE RAPPORT',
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
                          ? 'Aucune bénéficiaire active pour l’instant.'
                          : mentees == 1
                          ? 'Ma bénéficiaire active'
                          : 'Mes $mentees Bénéficiaires actifs',
                      style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF0A2540)),
                    ),
                  ),
                  if (mentees > 0 && assiduity != null)
                    NeoChip(label: '$assiduity% Assiduité', done: assiduity >= 80, compact: true),
                ],
              ),
              if (nextSession.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(nextSession, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: Color(0xFF5B6A70))),
              ] else if (mentees > 0 && names.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Bénéficiaires suivies : $names',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: Color(0xFF5B6A70)),
                ),
              ],
              if (mentees == 0) ...[
                const SizedBox(height: 10),
                LedgeButton(
                  compact: true,
                  label: 'AJOUTER UNE BÉNÉFICIAIRE',
                  icon: Icons.person_add,
                  color: const Color(0xFF1758A6),
                  ledge: const Color(0xFF0A3A6E),
                  expand: true,
                  onPressed: () => showMaquetteAddMenteeDrawer(context, ref, onAdded: _load),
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
          iconSize: 16,
          label: 'Signaler une situation à risque pour un jeune',
          onTap: () => showMaquetteRiskDrawer(context, ref),
        ),
        HomeQuoteFooter(quote: widget.quote, author: widget.quoteAuthor),
      ],
    );
  }
}

class ChiefHome extends ConsumerStatefulWidget {
  const ChiefHome({super.key, this.refreshToken = 0, this.quote, this.quoteAuthor});

  final int refreshToken;
  final String? quote;
  final String? quoteAuthor;

  @override
  ConsumerState<ChiefHome> createState() => _ChiefHomeState();
}

class _ChiefHomeState extends ConsumerState<ChiefHome> {
  Map<String, dynamic>? _home;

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

  Future<void> _load() async {
    try {
      final response = await ref.read(apiClientProvider).get(ApiEndpoints.v2Home);
      if (!mounted) return;
      setState(() => _home = Map<String, dynamic>.from(response.data as Map));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final score = Map<String, dynamic>.from(_home?['scorecard'] as Map? ?? {});
    final calls = (_home?['toCall'] as List?) ?? (_home?['to_call'] as List?) ?? const [];
    final city = ref.watch(currentUserProvider).valueOrNull?.city.trim() ?? '';
    final active = score['active7d'] ?? score['active_7d'] ?? 0;
    final mentors = score['mentors'] ?? 0;
    final weekPercents = _weekPercents(score['reportsByWeek'] ?? score['reports_by_week']);
    final weekLabels = _weekLabels(score['reportsByWeek'] ?? score['reports_by_week']);
    return Column(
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
                        const Text('Scorecard Équipe', style: TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: Color(0xFF1758A6))),
                        const SizedBox(height: 2),
                        Text(
                          _chiefSectorTitle(city, score),
                          style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, height: 1.15, color: Color(0xFF0A2540)),
                        ),
                      ],
                    ),
                  ),
                  NeoChip(label: '${score['activePercent'] ?? score['active_percent'] ?? 0}% Actives', done: true, compact: true),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _stat('$active/$mentors', 'Mentores actives', const Color(0xFF1758A6)),
                  const SizedBox(width: 8),
                  _stat('${score['reportsPercent'] ?? score['reports_percent'] ?? 0}%', "Rapports à l'heure", const Color(0xFF259F4A)),
                  const SizedBox(width: 8),
                  _stat('${score['mentees'] ?? 0}', 'Bénéficiaires', const Color(0xFF0A2540)),
                ],
              ),
            ],
          ),
        ),
        if (weekPercents.isNotEmpty) ...[
          const SizedBox(height: 14),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Rapports remis à l’heure (6 semaines)',
                        style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ),
                    if (_weekTrendLabel(weekPercents) != null) NeoChip(label: _weekTrendLabel(weekPercents)!, done: true, compact: true),
                  ],
                ),
                const SizedBox(height: 12),
                PercentWeekChart(percents: weekPercents, labels: weekLabels),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        const MentorRankingCard(title: 'Meilleures mentores du secteur', showPeriods: false, maxRows: 3),
        const SizedBox(height: 14),
        NeoCard(
          borderColor: const Color(0xFFEC5B27).withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.priority_high, size: 16, color: Color(0xFFEC5B27)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${calls.length} Mentores à relancer (Critères du Dashboard)',
                      style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFFEC5B27)),
                    ),
                  ),
                ],
              ),
              if (calls.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Aucune mentore à relancer.', style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70))),
                ),
              for (final row in calls) ...[
                const SizedBox(height: 8),
                _callRow(Map<String, dynamic>.from(row as Map)),
              ],
            ],
          ),
        ),
        HomeQuoteFooter(quote: widget.quote, author: widget.quoteAuthor),
      ],
    );
  }

  Widget _stat(String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5EAF2)),
        ),
        child: Column(
          children: [
            Text(value, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w900, fontSize: 16, color: color)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Inter', fontSize: 9.5, fontWeight: FontWeight.w700, color: Color(0xFF5B6A70))),
          ],
        ),
      ),
    );
  }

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
                Text('${row['name'] ?? ''}', style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF0A2540))),
                Text(
                  'Motif : ${row['reason'] ?? ''}',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: (row['reason'] ?? '').toString().toLowerCase().contains('inactive')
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
                final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
                launchUrl(Uri.parse('https://wa.me/$digits'), mode: LaunchMode.externalApplication);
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

  Future<void> _load() async {
    try {
      final response = await ref.read(apiClientProvider).get(ApiEndpoints.v2Home);
      if (!mounted) return;
      setState(() => _home = Map<String, dynamic>.from(response.data as Map));
    } catch (_) {}
    try {
      final risks = await ref.read(adminRepositoryProvider).getRiskFlags(statusFilter: 'pending');
      if (!mounted) return;
      setState(() => _risks = risks);
    } catch (_) {}
  }

  Future<void> _exportCsv() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final bytes = await ref.read(adminRepositoryProvider).downloadExport(type: 'mentors');
      final saved = await saveCsvExport(type: 'mentors', bytes: bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('admin.export_saved', namedArgs: {'path': saved.location}))),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('admin.export_failed'))),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final score = Map<String, dynamic>.from(_home?['scorecard'] as Map? ?? {});
    final openRisks = (score['openRisks'] as num?)?.toInt() ?? (score['open_risks'] as num?)?.toInt() ?? _risks.length;
    final shown = _risks.take(3).toList();
    final enrolled = score['menteesEnrolled'] ?? score['mentees_enrolled'];
    final graduated = score['menteesGraduated'] ?? score['mentees_graduated'] ?? score['menteesReintegrated'] ?? score['mentees_reintegrated'];
    final menteesDetail = enrolled != null && graduated != null
        ? '$enrolled scolarisés · $graduated diplômées'
        : '${score['menteesTouched'] ?? score['mentees_touched'] ?? 0} touchées';
    final chiefCities = (score['sectorChiefCities'] ?? score['sector_chief_cities'] ?? '').toString().trim();
    final chiefDetail = chiefCities.isNotEmpty ? chiefCities : 'Chefs actifs';
    final modules = (score['level1Modules'] ?? score['level1_modules'] ?? widget.moduleCount).toString();
    return Column(
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Vue d'ensemble terrain",
                          style: TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: Color(0xFF1758A6)),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Les 4 Piliers du Réseau',
                          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, height: 1.15, color: Color(0xFF0A2540)),
                        ),
                      ],
                    ),
                  ),
                  NeoPrimaryChip(
                    label: 'Export CSV',
                    onTap: _exporting ? () {} : _exportCsv,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  _pillar(Icons.groups, const Color(0xFF1758A6), '${score['mentors'] ?? 0}', 'Mentores formées', '${score['active7d'] ?? score['active_7d'] ?? 0} actives cette semaine', const Color(0xFF259F4A)),
                  const SizedBox(width: 8),
                  _pillar(Icons.school, const Color(0xFF259F4A), '${score['mentees'] ?? 0}', 'Bénéficiaires suivis', menteesDetail, const Color(0xFF5B6A70)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _pillar(Icons.map, const Color(0xFFEC5B27), '${score['sectorChiefs'] ?? score['sector_chiefs'] ?? 0}', 'Chefs de Secteur', chiefDetail, const Color(0xFF5B6A70)),
                  const SizedBox(width: 8),
                  _pillar(Icons.menu_book, const Color(0xFF1758A6), modules, 'Modules du cursus', 'Parcours de certification', const Color(0xFF5B6A70)),
                ],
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
                  const Icon(Icons.crisis_alert, size: 16, color: Color(0xFFEC5B27)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '$openRisks Alertes protection en attente',
                      style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFFEC5B27)),
                    ),
                  ),
                  if (openRisks > 0) const NeoChip(label: 'Urgent', alert: true, compact: true),
                ],
              ),
              if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Aucune alerte ouverte.', style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70))),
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
                        style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFF0A2540)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (risk.notes ?? '').trim().isEmpty ? risk.typeLabel : risk.notes!.trim(),
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 11, height: 1.35, color: Color(0xFF475569)),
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
              NeoChip(label: 'Ouvrir le tableau des alertes', icon: Icons.crisis_alert, wide: true, onTap: () => context.push(RoutePaths.hqRisks)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilotage HQ',
                style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0A2540)),
              ),
              const SizedBox(height: 4),
              NeoListRow(
                leading: const Icon(Icons.fact_check_outlined, size: 22, color: Color(0xFF1758A6)),
                title: 'Rapports à valider',
                subtitle: 'Approuver, rejeter ou répondre aux mentores',
                onTap: () => context.push(RoutePaths.sectorReports),
              ),
              NeoListRow(
                leading: const Icon(Icons.menu_book_outlined, size: 22, color: Color(0xFF1758A6)),
                title: 'Cours et modules',
                subtitle: 'Créer, modifier et publier les contenus',
                onTap: () => context.push(RoutePaths.adminCourses),
              ),
              NeoListRow(
                leading: const Icon(Icons.format_quote, size: 22, color: Color(0xFF1758A6)),
                title: 'Citations du jour',
                subtitle: 'Ajouter, activer ou retirer une citation',
                onTap: () => context.push(RoutePaths.hqQuotes),
              ),
              NeoListRow(
                showDivider: false,
                leading: const Icon(Icons.insights, size: 22, color: Color(0xFF1758A6)),
                title: 'Séances et suivi',
                subtitle: 'Détail des séances, taux et tendances',
                onTap: () => context.push(RoutePaths.hqSessions),
              ),
              const SizedBox(height: 8),
              const Text('Exports CSV', style: TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF0A2540))),
              const SizedBox(height: 6),
              const HqExportChips(),
            ],
          ),
        ),
        HomeQuoteFooter(quote: widget.quote, author: widget.quoteAuthor),
      ],
    );
  }

  Widget _pillar(IconData icon, Color color, String value, String title, String detail, Color detailColor) {
    return Expanded(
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
                Text(value, style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w900, fontSize: 20, color: color)),
              ],
            ),
            const SizedBox(height: 4),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF5B6A70))),
            Text(detail, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Inter', fontSize: 9, fontWeight: FontWeight.w600, color: detailColor)),
          ],
        ),
      ),
    );
  }
}

String _adminRiskHeadline(RiskFlagModel risk) {
  final name = (risk.menteeName ?? '').trim();
  final city = (risk.menteeCity ?? '').trim();
  final beneficiary = name.isEmpty ? '' : _adminBeneficiaryLabel(name);
  if (city.isNotEmpty && beneficiary.isNotEmpty) {
    return 'Signalement $city · Bénéficiaire $beneficiary';
  }
  if (beneficiary.isNotEmpty) return 'Bénéficiaire $beneficiary';
  return risk.typeLabel;
}

String _adminBeneficiaryLabel(String fullName) {
  final parts = fullName.split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return fullName;
  if (parts.length == 1) return parts.first;
  final last = parts.last;
  final initial = last.isNotEmpty ? '${last[0].toUpperCase()}.' : '';
  return '${parts.first} $initial'.trim();
}

String _adminRiskActionLabel(String type) {
  switch (type) {
    case 'DROPOUT':
      return 'DÉCLENCHER VISITE À DOMICILE';
    case 'ABSENTEEISM':
    case 'MENTEE_ABSENT':
      return 'PLANIFIER UN APPEL';
    default:
      return 'ALERTER LA CELLULE PROTECTION';
  }
}

String? _sundayLabel(String? iso) {
  final date = DateTime.tryParse(iso ?? '');
  if (date == null) return null;
  final sunday = date.add(Duration(days: DateTime.sunday - date.weekday));
  const months = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
  return 'Avant dimanche ${sunday.day} ${months[sunday.month - 1]}';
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
  final firstMonday = firstThursday.subtract(Duration(days: firstThursday.weekday - DateTime.monday));
  return 'S${1 + thursday.difference(firstMonday).inDays ~/ 7}';
}

String _chiefSectorTitle(String city, Map<String, dynamic> score) {
  final region = (score['regionLabel'] ?? score['region_label'] ?? score['region'] ?? '').toString().trim();
  final place = _chiefCityLabel(city);
  if (region.isNotEmpty && place.isNotEmpty) return 'Secteur $region ($place)';
  if (place.isNotEmpty) return 'Secteur $place';
  return 'Mon secteur';
}

String _chiefCityLabel(String city) {
  final trimmed = city.trim();
  if (trimmed.isEmpty) return '';
  final lower = trimmed.toLowerCase();
  if (lower.contains('yaound')) return 'Ydé';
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
