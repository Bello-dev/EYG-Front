import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_drawer.dart';
import 'maquette_layout.dart';
import 'maquette_role_drawers.dart';

final chiefSectorRisksProvider = FutureProvider.autoDispose<List<RiskFlagModel>>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getRiskFlags(statusFilter: 'all');
});

/// Chef de secteur — onglet Risques (maquette page 9, strict).
class ChiefRisksHome extends ConsumerStatefulWidget {
  const ChiefRisksHome({super.key, this.refreshToken = 0});

  final int refreshToken;

  @override
  ConsumerState<ChiefRisksHome> createState() => _ChiefRisksHomeState();
}

class _ChiefRisksHomeState extends ConsumerState<ChiefRisksHome> {
  @override
  void didUpdateWidget(covariant ChiefRisksHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      ref.invalidate(chiefSectorRisksProvider);
    }
  }

  Future<void> _startIntervention(String riskId) async {
    try {
      await ref.read(adminRepositoryProvider).markRiskResolved(riskId, notes: 'Traité par le chef de secteur');
      ref.invalidate(chiefSectorRisksProvider);
      if (mounted) {
        showMaquetteToast(context, 'Signalement marqué comme traité');
      }
    } catch (_) {
      if (mounted) {
        showMaquetteToast(context, 'Action impossible pour le moment.', icon: Icons.error_outline);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final risksAsync = ref.watch(chiefSectorRisksProvider);
    return risksAsync.when(
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
      error: (_, __) => const Padding(
        padding: EdgeInsets.all(14),
        child: Text('Impossible de charger les signalements.', style: TextStyle(fontFamily: 'Inter', color: Color(0xFF5B6A70))),
      ),
      data: (risks) {
        final open = risks.where((r) => r.status != 'RESOLVED').toList();
        final resolved = risks.where((r) => r.status == 'RESOLVED').toList();
        final resolvedThisMonth = resolved.where((r) {
          final t = r.resolvedAt ?? r.createdAt;
          final now = DateTime.now();
          return t.year == now.year && t.month == now.month;
        }).length;

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(chiefSectorRisksProvider),
          child: ListView(
            padding: MaquetteLayout.scrollPaddingFor(context),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              NeoCard(
                borderColor: const Color(0xFFEC5B27).withValues(alpha: 0.4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(
                          child: Text(
                            'Signalements du Terrain',
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, height: 1.15, color: Color(0xFFEC5B27)),
                          ),
                        ),
                        LedgeButton(
                          compact: true,
                          color: const Color(0xFFEC5B27),
                          ledge: const Color(0xFFB23B10),
                          label: '+ Nouveau signalement',
                          onPressed: () => showMaquetteRiskDrawer(
                            context,
                            ref,
                            onSubmitted: () => ref.invalidate(chiefSectorRisksProvider),
                          ),
                        ),
                      ],
                    ),
                    if (open.isEmpty && resolved.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Aucun signalement dans le secteur.', style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70))),
                      ),
                    if (open.isNotEmpty || resolved.isNotEmpty) const SizedBox(height: 8),
                    for (final risk in open) ...[
                      _OpenRiskTile(risk: risk, onIntervention: () => _startIntervention(risk.id)),
                      const SizedBox(height: 8),
                    ],
                    for (final risk in resolved.take(3)) ...[
                      _ResolvedRiskTile(risk: risk),
                      const SizedBox(height: 8),
                    ],
                    if (risks.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${open.length} alerte${open.length > 1 ? 's' : ''} ouverte${open.length > 1 ? 's' : ''} · $resolvedThisMonth résolue${resolvedThisMonth > 1 ? 's' : ''} ce mois dans le secteur',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 10, color: Color(0xFF5B6A70)),
                      ),
                    ],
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

String _riskTitle(RiskFlagModel risk) {
  final mentee = (risk.menteeName ?? 'Bénéficiaire').trim();
  final reporter = (risk.reporterName ?? '').trim();
  if (reporter.isEmpty) return mentee;
  return '$mentee (Signalé par Mentore $reporter)';
}

class _OpenRiskTile extends StatelessWidget {
  const _OpenRiskTile({required this.risk, required this.onIntervention});

  final RiskFlagModel risk;
  final VoidCallback onIntervention;

  @override
  Widget build(BuildContext context) {
    final body = (risk.notes ?? risk.type).trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFEDD5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _riskTitle(risk),
                  style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF0A2540)),
                ),
              ),
              const SizedBox(width: 6),
              const NeoChip(label: 'Intervention demandée', alert: true, compact: true),
            ],
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(body, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, height: 1.35, color: Color(0xFF475569))),
          ],
          const SizedBox(height: 4),
          _MaquetteFlatActionChip(label: 'Marquer comme traité', onTap: onIntervention),
        ],
      ),
    );
  }
}

class _MaquetteFlatActionChip extends StatelessWidget {
  const _MaquetteFlatActionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
          boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 2.5))],
        ),
        child: Text(
          label,
          style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 10, color: Color(0xFFEC5B27)),
        ),
      ),
    );
  }
}

class _ResolvedRiskTile extends StatelessWidget {
  const _ResolvedRiskTile({required this.risk});

  final RiskFlagModel risk;

  @override
  Widget build(BuildContext context) {
    final body = (risk.resolution ?? risk.notes ?? '').trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _riskTitle(risk),
                  style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF0A2540)),
                ),
              ),
              const SizedBox(width: 6),
              const NeoChip(label: 'Résolu', done: true, compact: true),
            ],
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(body, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, height: 1.35, color: Color(0xFF475569))),
          ],
        ],
      ),
    );
  }
}
