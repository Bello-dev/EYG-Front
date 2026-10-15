import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/access_control.dart';
import '../../../core/di/current_user_provider.dart';
import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';

enum _RiskFilter { open, resolved, all }

String riskProgressLabel(String progress) => switch (progress) {
      'FOLLOW_UP' => 'Suivi en cours',
      'INTERVENTION' => 'Intervention en cours',
      'RESOLVED' => 'Résolu',
      _ => 'Intervention demandée',
    };

String _typeLabel(String type) => switch (type) {
      'ABSENTEEISM' => 'Absentéisme',
      'DROPOUT' => 'Décrochage',
      'GPS_MISMATCH' => 'Écart GPS',
      _ => type,
    };

String _severityLabel(String severity) => switch (severity) {
      'LOW' => 'Faible',
      'HIGH' => 'Élevée',
      'CRITICAL' => 'Immédiate',
      _ => 'Normale',
    };

/// Tableau 3D des signalements : filtres, état de suivi, historique et actions.
class RiskBoard extends ConsumerStatefulWidget {
  const RiskBoard({
    super.key,
    required this.risks,
    required this.onChanged,
    this.title = 'Signalements du Terrain',
    this.onNew,
    this.showCity = false,
  });

  final List<RiskFlagModel> risks;
  final VoidCallback onChanged;
  final String title;
  final VoidCallback? onNew;
  final bool showCity;

  @override
  ConsumerState<RiskBoard> createState() => _RiskBoardState();
}

class _RiskBoardState extends ConsumerState<RiskBoard> {
  var _filter = _RiskFilter.open;
  String? _type;
  String? _busyId;

  Future<void> _act(RiskFlagModel risk, String progress) async {
    final note = await showNeoTextPrompt(
      context,
      eyebrow: risk.menteeName ?? 'Signalement',
      title: switch (progress) {
        'FOLLOW_UP' => 'Mettre en suivi',
        'INTERVENTION' => 'Démarrer l’intervention',
        _ => 'Clôturer le signalement',
      },
      message: switch (progress) {
        'FOLLOW_UP' => 'Ce qui est prévu : appel, rencontre, échéance…',
        'INTERVENTION' => 'Qui intervient, où et quand ?',
        _ => 'Comment la situation a été réglée. Visible par la mentore et le HQ.',
      },
      hint: 'Votre note…',
      minLength: progress == 'RESOLVED' ? 5 : 0,
      confirmLabel: progress == 'RESOLVED' ? 'Marquer comme résolu' : 'Enregistrer',
      color: progress == 'RESOLVED' ? NeoColors.green : NeoColors.primary,
      ledge: progress == 'RESOLVED' ? NeoColors.ledgeGreen : NeoColors.ledgeBlue,
    );
    if (note == null || !mounted) return;
    setState(() => _busyId = risk.id);
    try {
      await ref.read(adminRepositoryProvider).updateRiskProgress(risk.id, progress: progress, notes: note);
      widget.onChanged();
      if (mounted) showMaquetteToast(context, progress == 'RESOLVED' ? 'Signalement résolu.' : '${riskProgressLabel(progress)} enregistré.', icon: Icons.task_alt);
    } catch (e) {
      if (mounted) showMaquetteToast(context, 'Action impossible : $e', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final canOpenMentee = user != null && AccessControl.hasMentorWorkspace(user);
    final open = widget.risks.where((r) => r.status != 'RESOLVED').toList();
    final resolved = widget.risks.where((r) => r.status == 'RESOLVED').toList();
    final now = DateTime.now();
    final resolvedThisMonth = resolved.where((r) {
      final t = r.resolvedAt ?? r.createdAt;
      return t.year == now.year && t.month == now.month;
    }).length;
    final types = {for (final r in widget.risks) r.type};
    final shown = switch (_filter) {
      _RiskFilter.open => open,
      _RiskFilter.resolved => resolved,
      _RiskFilter.all => widget.risks,
    }
        .where((r) => _type == null || r.type == _type)
        .toList();

    return NeoCard(
      borderColor: NeoColors.accent.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, height: 1.15, color: NeoColors.accent),
                ),
              ),
              if (widget.onNew != null)
                LedgeButton(
                  compact: true,
                  color: NeoColors.accent,
                  ledge: NeoColors.ledgeOrange,
                  label: '+ Nouveau signalement',
                  onPressed: widget.onNew!,
                ),
            ],
          ),
          if (widget.risks.isNotEmpty) ...[
            const SizedBox(height: 10),
            NeoFilterChips<_RiskFilter>(
              value: _filter,
              options: {
                _RiskFilter.open: 'Ouverts (${open.length})',
                _RiskFilter.resolved: 'Résolus (${resolved.length})',
                _RiskFilter.all: 'Tous',
              },
              onChanged: (v) => setState(() => _filter = v),
            ),
            if (types.length > 1) ...[
              const SizedBox(height: 6),
              NeoFilterChips<String?>(
                value: _type,
                options: {null: 'Tous types', for (final t in types) t: _typeLabel(t)},
                onChanged: (v) => setState(() => _type = v),
              ),
            ],
          ],
          const SizedBox(height: 8),
          if (widget.risks.isEmpty)
            Text('Aucun signalement dans le secteur.', style: NeoText.muted.copyWith(fontSize: 12))
          else if (shown.isEmpty)
            Text(_filter == _RiskFilter.open ? 'Aucune alerte ouverte. Bravo à l’équipe !' : 'Aucun signalement pour ce filtre.', style: NeoText.muted.copyWith(fontSize: 12))
          else
            for (final risk in shown) ...[
              _RiskTile(
                risk: risk,
                busy: _busyId == risk.id,
                showCity: widget.showCity,
                canOpenMentee: canOpenMentee,
                onAction: (progress) => _act(risk, progress),
              ),
              const SizedBox(height: 8),
            ],
          if (widget.risks.isNotEmpty)
            Text(
              '${open.length} alerte${open.length > 1 ? 's' : ''} ouverte${open.length > 1 ? 's' : ''} · $resolvedThisMonth résolue${resolvedThisMonth > 1 ? 's' : ''} ce mois',
              textAlign: TextAlign.center,
              style: NeoText.muted.copyWith(fontSize: 10),
            ),
        ],
      ),
    );
  }
}

class _RiskTile extends StatefulWidget {
  const _RiskTile({required this.risk, required this.busy, required this.showCity, required this.canOpenMentee, required this.onAction});

  final RiskFlagModel risk;
  final bool busy;
  final bool showCity;
  final bool canOpenMentee;
  final ValueChanged<String> onAction;

  @override
  State<_RiskTile> createState() => _RiskTileState();
}

class _RiskTileState extends State<_RiskTile> {
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final risk = widget.risk;
    final resolved = risk.status == 'RESOLVED';
    final mentee = (risk.menteeName ?? 'Bénéficiaire').trim();
    final reporter = (risk.reporterName ?? '').trim();
    final details = (risk.notes ?? '').trim();
    final progressNote = resolved ? (risk.resolution ?? risk.progressNotes).trim() : risk.progressNotes.trim();
    final progressTone = switch (risk.progress) {
      'FOLLOW_UP' => NeoTone.info,
      'INTERVENTION' => NeoTone.warning,
      'RESOLVED' => NeoTone.success,
      _ => NeoTone.danger,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: resolved ? const Color(0xFFECFDF5) : NeoColors.orangeSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: resolved ? NeoColors.greenEdge : const Color(0xFFFFEDD5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  reporter.isEmpty ? mentee : '$mentee (Signalé par Mentore $reporter)',
                  style: NeoText.strong,
                ),
              ),
              const SizedBox(width: 6),
              NeoStatusPill(label: resolved ? 'Résolu' : riskProgressLabel(risk.progress), tone: resolved ? NeoTone.success : progressTone),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              NeoStatusPill(label: _typeLabel(risk.type), tone: NeoTone.neutral),
              NeoStatusPill(
                label: 'Urgence ${_severityLabel(risk.severity).toLowerCase()}',
                tone: risk.severity == 'CRITICAL' || risk.severity == 'HIGH' ? NeoTone.danger : NeoTone.neutral,
              ),
              if (widget.showCity && (risk.menteeCity ?? '').isNotEmpty) NeoStatusPill(label: risk.menteeCity!, tone: NeoTone.info),
              NeoStatusPill(label: DateFormat('d MMM', 'fr').format(risk.createdAt.toLocal()), tone: NeoTone.neutral),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(details, style: NeoText.body.copyWith(fontSize: 11, color: const Color(0xFF475569))),
          ],
          if (progressNote.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(resolved ? Icons.verified : Icons.subdirectory_arrow_right, size: 15, color: resolved ? NeoColors.green : NeoColors.primary),
                const SizedBox(width: 4),
                Expanded(child: Text(progressNote, style: NeoText.body.copyWith(fontSize: 11, fontWeight: FontWeight.w600))),
              ],
            ),
          ],
          if (risk.events.length > 1) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Text(
                _expanded ? 'Masquer l’historique' : 'Voir l’historique (${risk.events.length} étapes)',
                style: NeoText.muted.copyWith(color: NeoColors.primary, fontWeight: FontWeight.w700),
              ),
            ),
            if (_expanded)
              for (final event in risk.events)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Text(
                    '${DateFormat('d MMM HH:mm', 'fr').format(event.createdAt.toLocal())} · ${riskProgressLabel(event.progress)}'
                    '${event.authorName.isEmpty ? '' : ' · ${event.authorName}'}'
                    '${event.notes.isEmpty ? '' : ' — ${event.notes}'}',
                    style: NeoText.muted.copyWith(fontSize: 10.5),
                  ),
                ),
          ],
          const SizedBox(height: 8),
          if (widget.busy)
            const LinearProgressIndicator(minHeight: 3)
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (!resolved && risk.progress != 'FOLLOW_UP')
                  NeoChip(label: 'Suivi', icon: Icons.phone_in_talk_outlined, compact: true, onTap: () => widget.onAction('FOLLOW_UP')),
                if (!resolved && risk.progress != 'INTERVENTION')
                  NeoChip(label: 'Intervention', icon: Icons.directions_walk, compact: true, alert: true, onTap: () => widget.onAction('INTERVENTION')),
                if (!resolved) NeoChip(label: 'Résolu', icon: Icons.check_circle_outline, compact: true, done: true, onTap: () => widget.onAction('RESOLVED')),
                if ((risk.menteeId ?? '').isNotEmpty && widget.canOpenMentee)
                  NeoChip(label: 'Fiche', icon: Icons.person_outline, compact: true, onTap: () => context.push(RoutePaths.menteeDetailPath(risk.menteeId!))),
              ],
            ),
        ],
      ),
    );
  }
}
