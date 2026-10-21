import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/neo/neo_page.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import 'maquette_layout.dart';
import 'maquette_role_drawers.dart';
import 'risk_board.dart';

final chiefSectorRisksProvider =
    FutureProvider.autoDispose<List<RiskFlagModel>>((ref) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getRiskFlags(statusFilter: 'all');
    });

/// Chef de secteur — onglet Risques (maquette page 9) avec suivi complet.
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

  @override
  Widget build(BuildContext context) {
    final risksAsync = ref.watch(chiefSectorRisksProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(chiefSectorRisksProvider);
        await ref.read(chiefSectorRisksProvider.future);
      },
      child: ListView(
        padding: MaquetteLayout.scrollPaddingFor(context),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          risksAsync.when(
            loading: () => const NeoLoadingState(),
            error: (e, _) => NeoErrorState(
              message: 'Impossible de charger les signalements.',
              onRetry: () => ref.invalidate(chiefSectorRisksProvider),
            ),
            data: (risks) => RiskBoard(
              risks: risks,
              onChanged: () => ref.invalidate(chiefSectorRisksProvider),
              onNew: () => showMaquetteRiskDrawer(
                context,
                ref,
                onSubmitted: () => ref.invalidate(chiefSectorRisksProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
