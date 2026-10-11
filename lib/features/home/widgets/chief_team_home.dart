import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/network/api_endpoints.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';

/// Chef de secteur — onglet Équipe (maquette page 8, strict).
class ChiefTeamHome extends ConsumerStatefulWidget {
  const ChiefTeamHome({super.key, this.refreshToken = 0});

  final int refreshToken;

  @override
  ConsumerState<ChiefTeamHome> createState() => _ChiefTeamHomeState();
}

class _ChiefTeamHomeState extends ConsumerState<ChiefTeamHome> {
  int? _activeWeek;

  @override
  void initState() {
    super.initState();
    _loadScorecard();
  }

  @override
  void didUpdateWidget(covariant ChiefTeamHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      ref.invalidate(adminMentorsProvider);
      _loadScorecard();
    }
  }

  Future<void> _loadScorecard() async {
    try {
      final response = await ref.read(apiClientProvider).get(ApiEndpoints.v2Home);
      final score = Map<String, dynamic>.from(response.data['scorecard'] as Map? ?? {});
      if (!mounted) return;
      setState(() => _activeWeek = (score['active_7d'] ?? score['active7d'] as num?)?.toInt());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final mentorsAsync = ref.watch(adminMentorsProvider);
    final city = ref.watch(currentUserProvider).valueOrNull?.city.trim() ?? '';

    return mentorsAsync.when(
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
      error: (_, __) => const Padding(
        padding: EdgeInsets.all(14),
        child: Text('Impossible de charger l’équipe.', style: TextStyle(fontFamily: 'Inter', color: Color(0xFF5B6A70))),
      ),
      data: (mentors) {
        final active = _activeWeek ?? mentors.where((m) => m.reportsThisWeek > 0 || _daysSinceActive(m) < 14).length;
        final showAll = mentors.length <= 4;
        final shown = showAll ? mentors : mentors.take(4).toList();
        final remaining = mentors.length - shown.length;

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(adminMentorsProvider);
            await _loadScorecard();
          },
          child: ListView(
            padding: MaquetteLayout.scrollPaddingFor(context),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              NeoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Mentores du Secteur (${mentors.length})',
                            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, height: 1.15, color: Color(0xFF0A2540)),
                          ),
                        ),
                        if (city.isNotEmpty)
                          NeoChip(label: city, compact: true),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (shown.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Aucune mentore dans ce secteur.', style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70))),
                      )
                    else
                      for (var i = 0; i < shown.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        _TeamMentorRow(mentor: shown[i]),
                      ],
                    if (remaining > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '+ $remaining autres mentores du secteur · $active actives cette semaine',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: 'Inter', fontSize: 10, color: Color(0xFF5B6A70)),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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

    return Container(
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
                  style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF0A2540)),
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
              onPressed: () => launchUrl(
                Uri.parse('https://wa.me/$phone'),
                mode: LaunchMode.externalApplication,
              ),
            ),
        ],
      ),
    );
  }
}

_TeamRowStyle _rowStyle(MentorStatsModel mentor) {
  if (mentor.isCertified && mentor.reportsThisWeek <= 0) return _TeamRowStyle.late;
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
  final mentees = mentor.activeMentees > 0 ? mentor.activeMentees : mentor.totalMentees;
  return switch (style) {
    _TeamRowStyle.late => const _SubtitleLine('Rapport en retard · 0j de série', Color(0xFFEC5B27), FontWeight.w600),
    _TeamRowStyle.inactive => _SubtitleLine(
        'Inactive depuis ${_daysSinceActive(mentor)} jours · Coupure signalée',
        const Color(0xFF64748B),
        FontWeight.w500,
      ),
    _TeamRowStyle.ok => _SubtitleLine(
        'Série ${_streakDays(mentor)}j · $mentees bénéficiaires · ${mentor.reportsThisWeek > 0 ? 'Rapport prêt' : 'En règle'}',
        const Color(0xFF259F4A),
        FontWeight.w500,
      ),
  };
}

int _streakDays(MentorStatsModel mentor) {
  if (mentor.xpBalance <= 0) return mentor.reportsThisWeek > 0 ? 1 : 0;
  return (mentor.xpBalance / 25).round().clamp(1, 30);
}

int _daysSinceActive(MentorStatsModel mentor) {
  final last = mentor.lastActive;
  if (last == null) return 14;
  return DateTime.now().difference(last).inDays;
}

String _phoneDigits(String? phone) {
  if (phone == null) return '';
  return phone.replaceAll(RegExp(r'[^0-9]'), '');
}
