import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

import '../../../core/neo/neo_page.dart';
import '../../admin/provider/admin_provider.dart';
import 'home_neo_styles.dart';

/// Meilleures mentores sur un mois, un trimestre ou une année (score sur 100).
class MentorRankingCard extends ConsumerStatefulWidget {
  const MentorRankingCard({
    super.key,
    this.title,
    this.showPeriods = true,
    this.maxRows,
  });

  final String? title;
  final bool showPeriods;
  final int? maxRows;

  @override
  ConsumerState<MentorRankingCard> createState() => _MentorRankingCardState();
}

class _MentorRankingCardState extends ConsumerState<MentorRankingCard> {
  var _period = 'month';
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final rankingAsync = ref.watch(mentorRankingProvider(_period));
    final periods = {
      'month': context.tr('home.ranking_month'),
      'quarter': context.tr('home.ranking_quarter'),
      'year': context.tr('home.ranking_year'),
    };
    return NeoCard(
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
                      widget.title ?? context.tr('home.ranking_title'),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rankingAsync.valueOrNull?['label']?.toString() ?? '',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        color: Color(0xFF5B6A70),
                      ),
                    ),
                  ],
                ),
              ),
              const NeoMaterialIconBadge(
                icon: Symbols.emoji_events,
                color: Color(0xFFFFB804),
              ),
            ],
          ),
          if (widget.showPeriods) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                for (final entry in periods.entries) ...[
                  NeoChip(
                    label: entry.value,
                    compact: true,
                    primary: entry.key == _period,
                    onTap: () => setState(() {
                      _period = entry.key;
                      _expanded = false;
                    }),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ],
          const SizedBox(height: 12),
          rankingAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Text(
              context.tr('home.ranking_unavailable'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                color: Color(0xFF5B6A70),
              ),
            ),
            data: (data) => _buildRows(_rows(data)),
          ),
        ],
      ),
    );
  }

  Widget _buildRows(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) {
      return Text(
        context.tr('home.ranking_empty'),
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          height: 1.35,
          color: Color(0xFF5B6A70),
        ),
      );
    }
    final limit = widget.maxRows;
    final visible = limit != null
        ? rows.take(limit).toList()
        : (_expanded ? rows : rows.take(3).toList());
    return Column(
      children: [
        for (var i = 0; i < visible.length; i++)
          _RankEntrance(
            key: ValueKey('$_period-${visible[i]['mentor_id']}'),
            delay: i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _RankRow(row: visible[i]),
            ),
          ),
        if (limit == null && rows.length > 3)
          Align(
            alignment: Alignment.centerRight,
            child: NeoChip(
              label: _expanded
                  ? context.tr('home.ranking_top_three')
                  : context.tr(
                      'home.ranking_view_all',
                      namedArgs: {'count': '${rows.length}'},
                    ),
              compact: true,
              onTap: () => setState(() => _expanded = !_expanded),
            ),
          ),
      ],
    );
  }
}

/// Chip « Ton rang ce mois » pour la mentore connectée.
class MentorOwnRankChip extends ConsumerWidget {
  const MentorOwnRankChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(mentorRankingProvider('month')).valueOrNull;
    if (data == null) return const SizedBox.shrink();
    final rows = _rows(data);
    if (rows.isEmpty) {
      return NeoChip(
        wide: true,
        icon: Symbols.emoji_events,
        iconColor: const Color(0xFFFFB804),
        label: context.tr('home.ranking_not_ranked'),
      );
    }
    final row = rows.first;
    final rank = _int(row['rank']);
    return NeoChip(
      wide: true,
      done: rank <= 3,
      icon: Symbols.emoji_events,
      iconColor: const Color(0xFFFFB804),
      label: context.tr(
        'home.ranking_own_rank',
        namedArgs: {
          'rank': '$rank',
          'total': '${_int(data['total'])}',
          'score': _score(row['score']),
        },
      ),
    );
  }
}

List<Map<String, dynamic>> _rows(Map<String, dynamic> data) =>
    (data['rows'] as List?)
        ?.map((row) => Map<String, dynamic>.from(row as Map))
        .toList() ??
    const [];

int _int(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

String _score(Object? value) {
  final score = value is num
      ? value.toDouble()
      : double.tryParse('$value') ?? 0;
  return score == score.roundToDouble()
      ? score.toStringAsFixed(0)
      : score.toStringAsFixed(1);
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.row});

  final Map<String, dynamic> row;

  @override
  Widget build(BuildContext context) {
    final rank = _int(row['rank']);
    final score = row['score'] is num ? (row['score'] as num).toDouble() : 0.0;
    final city = '${row['city'] ?? ''}'.trim();
    final podium = rank <= 3;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: podium ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: podium ? const Color(0xFFFDE68A) : const Color(0xFFE5EAF2),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: podium ? const Color(0xFFFCD34D) : const Color(0xFFC5D0E0),
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _MedalBadge(rank: rank),
              const SizedBox(width: 8),
              NeoInitials(
                '${row['name'] ?? ''}',
                photoUrl: '${row['photo_url'] ?? row['photoUrl'] ?? ''}',
                size: 28,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${row['name'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                    Text(
                      [
                        if (city.isNotEmpty) city,
                        '${_int(row['weeks_reported'])}/${_int(row['weeks_expected'])} sem.',
                        context.tr(
                          'home.ranking_attendance',
                          namedArgs: {
                            'percent': '${_int(row['presence_percent'])}',
                          },
                        ),
                        '${_int(row['mentees_present'])} filles',
                        context.tr(
                          'home.ranking_sessions',
                          namedArgs: {'count': '${_int(row['meetings'])}'},
                        ),
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9.5,
                        color: Color(0xFF5B6A70),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${_score(row['score'])} pts',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: podium
                      ? const Color(0xFFB45309)
                      : const Color(0xFF1758A6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          NeoBar3DTrack(
            progress: score / 100,
            color: podium ? const Color(0xFFFFB804) : const Color(0xFF1758A6),
            height: 10,
          ),
        ],
      ),
    );
  }
}

class _MedalBadge extends StatelessWidget {
  const _MedalBadge({required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final (face, ledge) = switch (rank) {
      1 => (const Color(0xFFFFB804), const Color(0xFFB45309)),
      2 => (const Color(0xFFCBD5E1), const Color(0xFF64748B)),
      3 => (const Color(0xFFF59E0B), const Color(0xFF92400E)),
      _ => (const Color(0xFFE5EAF2), const Color(0xFFC5D0E0)),
    };
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: face,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: ledge, offset: const Offset(0, 3))],
      ),
      child: Text(
        '$rank',
        style: TextStyle(
          fontFamily: 'Outfit',
          fontWeight: FontWeight.w900,
          fontSize: 13,
          color: rank <= 3 ? Colors.white : const Color(0xFF5B6A70),
        ),
      ),
    );
  }
}

/// Entrée en cascade : glissement vers le haut avec un léger rebond.
class _RankEntrance extends StatelessWidget {
  const _RankEntrance({super.key, required this.delay, required this.child});

  final int delay;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 380 + delay * 110),
    curve: Curves.easeOutBack,
    builder: (context, value, child) => Opacity(
      opacity: value.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, 18 * (1 - value)),
        child: child,
      ),
    ),
    child: child,
  );
}

/// Pastille d’icône 3D (bordure blanche, ombre portée dure) utilisée en en-tête de carte.
class NeoMaterialIconBadge extends StatelessWidget {
  const NeoMaterialIconBadge({
    super.key,
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: const Color(0xFFFFFBEB),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFFDE68A), width: 2),
      boxShadow: const [
        BoxShadow(color: Color(0xFFFCD34D), offset: Offset(0, 3)),
      ],
    ),
    child: Icon(icon, size: 19, color: color, fill: 1),
  );
}
