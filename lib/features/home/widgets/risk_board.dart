import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/access_control.dart';
import '../../../core/di/current_user_provider.dart';
import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';

enum _RiskFilter { open, resolved, all }

String riskProgressLabel(String progress) => switch (progress) {
  'FOLLOW_UP' => tr('admin.risk_follow_up'),
  'INTERVENTION' => tr('admin.risk_intervention'),
  'RESOLVED' => tr('admin.action_resolved'),
  _ => tr('admin.risk_intervention_requested'),
};

String _typeLabel(String type) => switch (type) {
  'ABSENTEEISM' => tr('admin.risk_absenteeism'),
  'DROPOUT' => tr('admin.risk_dropout'),
  'GPS_MISMATCH' => tr('admin.risk_gps_mismatch'),
  _ => type,
};

String _severityLabel(String severity) => switch (severity) {
  'LOW' => tr('admin.severity_low'),
  'HIGH' => tr('admin.severity_high'),
  'CRITICAL' => tr('admin.severity_critical'),
  _ => tr('admin.severity_medium'),
};

/// Tableau 3D des signalements : filtres, état de suivi, historique et actions.
class RiskBoard extends ConsumerStatefulWidget {
  const RiskBoard({
    super.key,
    required this.risks,
    required this.onChanged,
    this.title,
    this.onNew,
    this.showCity = false,
  });

  final List<RiskFlagModel> risks;
  final VoidCallback onChanged;
  final String? title;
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
      eyebrow: risk.menteeName ?? context.tr('admin.risk_report'),
      title: switch (progress) {
        'FOLLOW_UP' => context.tr('admin.risk_start_follow_up'),
        'INTERVENTION' => context.tr('admin.risk_start_intervention'),
        _ => context.tr('admin.risk_close'),
      },
      message: switch (progress) {
        'FOLLOW_UP' => context.tr('admin.risk_follow_up_hint'),
        'INTERVENTION' => context.tr('admin.risk_intervention_hint'),
        _ => context.tr('admin.risk_resolution_hint'),
      },
      hint: context.tr('admin.risk_note_hint'),
      minLength: progress == 'RESOLVED' ? 5 : 0,
      confirmLabel: progress == 'RESOLVED'
          ? context.tr('admin.risk_mark_resolved')
          : context.tr('common.save'),
      color: progress == 'RESOLVED' ? NeoColors.green : NeoColors.primary,
      ledge: progress == 'RESOLVED'
          ? NeoColors.ledgeGreen
          : NeoColors.ledgeBlue,
    );
    if (note == null || !mounted) return;
    setState(() => _busyId = risk.id);
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateRiskProgress(risk.id, progress: progress, notes: note);
      widget.onChanged();
      if (mounted) {
        showMaquetteToast(
          context,
          progress == 'RESOLVED'
              ? context.tr('admin.risk_resolved_success')
              : context.tr(
                  'admin.risk_progress_saved',
                  namedArgs: {'status': riskProgressLabel(progress)},
                ),
          icon: Icons.task_alt,
        );
      }
    } catch (e) {
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr('admin.risk_failed', namedArgs: {'error': '$e'}),
          icon: Icons.error_outline,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final canOpenMentee =
        user != null && AccessControl.hasMentorWorkspace(user);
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
    }.where((r) => _type == null || r.type == _type).toList();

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
                  widget.title ?? context.tr('admin.risk_board_default_title'),
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    height: 1.15,
                    color: NeoColors.accent,
                  ),
                ),
              ),
              if (widget.onNew != null)
                LedgeButton(
                  compact: true,
                  label: context.tr('admin.risk_new'),
                  onPressed: widget.onNew!,
                ),
            ],
          ),
          if (widget.risks.isNotEmpty) ...[
            const SizedBox(height: 10),
            NeoFilterChips<_RiskFilter>(
              value: _filter,
              options: {
                _RiskFilter.open: context.tr(
                  'admin.risk_open_count',
                  namedArgs: {'count': '${open.length}'},
                ),
                _RiskFilter.resolved: context.tr(
                  'admin.risk_resolved_count',
                  namedArgs: {'count': '${resolved.length}'},
                ),
                _RiskFilter.all: context.tr('admin.users_filter_all_statuses'),
              },
              onChanged: (v) => setState(() => _filter = v),
            ),
            if (types.length > 1) ...[
              const SizedBox(height: 6),
              NeoFilterChips<String?>(
                value: _type,
                options: {
                  null: context.tr('admin.risk_all_types'),
                  for (final t in types) t: _typeLabel(t),
                },
                onChanged: (v) => setState(() => _type = v),
              ),
            ],
          ],
          const SizedBox(height: 8),
          if (widget.risks.isEmpty)
            Text(
              context.tr('admin.risk_none_sector'),
              style: NeoText.muted.copyWith(fontSize: 12),
            )
          else if (shown.isEmpty)
            Text(
              context.tr(
                _filter == _RiskFilter.open
                    ? 'admin.risk_none_open'
                    : 'admin.risk_none_filter',
              ),
              style: NeoText.muted.copyWith(fontSize: 12),
            )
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
              context.tr(
                'admin.risk_summary',
                namedArgs: {
                  'open': '${open.length}',
                  'resolved': '$resolvedThisMonth',
                },
              ),
              textAlign: TextAlign.center,
              style: NeoText.muted.copyWith(fontSize: 10),
            ),
        ],
      ),
    );
  }
}

class _RiskTile extends StatefulWidget {
  const _RiskTile({
    required this.risk,
    required this.busy,
    required this.showCity,
    required this.canOpenMentee,
    required this.onAction,
  });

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
    final mentee = (risk.menteeName ?? context.tr('reporting.mentee_fallback'))
        .trim();
    final reporter = (risk.reporterName ?? '').trim();
    final details = (risk.notes ?? '').trim();
    final progressNote = resolved
        ? (risk.resolution ?? risk.progressNotes).trim()
        : risk.progressNotes.trim();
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
        border: Border.all(
          color: resolved ? NeoColors.greenEdge : const Color(0xFFFFEDD5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoInitials(
                mentee,
                photoUrl: risk.menteePhotoUrl,
                size: 32,
                color: resolved ? NeoColors.green : NeoColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reporter.isEmpty
                      ? mentee
                      : context.tr(
                          'admin.risk_reported_by',
                          namedArgs: {'mentee': mentee, 'reporter': reporter},
                        ),
                  style: NeoText.strong,
                ),
              ),
              const SizedBox(width: 6),
              NeoStatusPill(
                label: resolved
                    ? context.tr('admin.action_resolved')
                    : riskProgressLabel(risk.progress),
                tone: resolved ? NeoTone.success : progressTone,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              NeoStatusPill(label: _typeLabel(risk.type)),
              NeoStatusPill(
                label: context.tr(
                  'admin.risk_urgency',
                  namedArgs: {
                    'severity': _severityLabel(risk.severity).toLowerCase(),
                  },
                ),
                tone: risk.severity == 'CRITICAL' || risk.severity == 'HIGH'
                    ? NeoTone.danger
                    : NeoTone.neutral,
              ),
              if (widget.showCity && (risk.menteeCity ?? '').isNotEmpty)
                NeoStatusPill(label: risk.menteeCity!, tone: NeoTone.info),
              NeoStatusPill(
                label: DateFormat(
                  'd MMM',
                  context.locale.toString(),
                ).format(risk.createdAt.toLocal()),
              ),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              details,
              style: NeoText.body.copyWith(
                fontSize: 11,
                color: const Color(0xFF475569),
              ),
            ),
          ],
          if (progressNote.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  resolved ? Icons.verified : Icons.subdirectory_arrow_right,
                  size: 15,
                  color: resolved ? NeoColors.green : NeoColors.primary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    progressNote,
                    style: NeoText.body.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (risk.events.length > 1) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Text(
                _expanded
                    ? context.tr('admin.risk_hide_history')
                    : context.tr(
                        'admin.risk_view_history',
                        namedArgs: {'count': '${risk.events.length}'},
                      ),
                style: NeoText.muted.copyWith(
                  color: NeoColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (_expanded)
              for (final event in risk.events)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Text(
                    '${DateFormat('d MMM HH:mm', context.locale.toString()).format(event.createdAt.toLocal())} · ${riskProgressLabel(event.progress)}'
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
                  NeoChip(
                    label: context.tr('admin.action_follow_up'),
                    icon: Icons.phone_in_talk_outlined,
                    compact: true,
                    onTap: () => widget.onAction('FOLLOW_UP'),
                  ),
                if (!resolved && risk.progress != 'INTERVENTION')
                  NeoChip(
                    label: context.tr('admin.action_intervention'),
                    icon: Icons.directions_walk,
                    compact: true,
                    alert: true,
                    onTap: () => widget.onAction('INTERVENTION'),
                  ),
                if (!resolved)
                  NeoChip(
                    label: context.tr('admin.action_resolved'),
                    icon: Icons.check_circle_outline,
                    compact: true,
                    done: true,
                    onTap: () => widget.onAction('RESOLVED'),
                  ),
                if ((risk.menteeId ?? '').isNotEmpty && widget.canOpenMentee)
                  NeoChip(
                    label: context.tr('admin.mentees_profile'),
                    icon: Icons.person_outline,
                    compact: true,
                    onTap: () => context.push(
                      RoutePaths.menteeDetailPath(risk.menteeId!),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
