import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/neo/neo.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../../home/widgets/maquette_role_drawers.dart';
import '../../home/widgets/risk_board.dart';
import '../hq_common.dart';

final hqRisksProvider = FutureProvider.autoDispose<List<RiskFlagModel>>(
  (ref) => ref.watch(adminRepositoryProvider).getRiskFlags(statusFilter: 'all'),
);

/// Tableau national des signalements (admin HQ).
class HqRisksView extends ConsumerWidget {
  const HqRisksView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hqRisksProvider);
    return NeoPageScaffold(
      eyebrow: context.tr('admin.risks_eyebrow'),
      title: context.tr('admin.risks_network_title'),
      navIndex: 0,
      onRefresh: () async {
        ref.invalidate(hqRisksProvider);
        await ref.read(hqRisksProvider.future);
      },
      actions: [
        NeoIconButton(
          icon: Icons.file_download_outlined,
          tooltip: context.tr('admin.export_risks'),
          onTap: () => hqExportCsv(context, ref, 'risks'),
        ),
      ],
      children: [
        async.when(
          loading: () => const NeoLoadingState(),
          error: (e, _) => NeoErrorState(
            message: '$e',
            onRetry: () => ref.invalidate(hqRisksProvider),
          ),
          data: (risks) => RiskBoard(
            title: context.tr('admin.risks_board_title'),
            risks: risks,
            showCity: true,
            onChanged: () => ref.invalidate(hqRisksProvider),
            onNew: () => showMaquetteRiskDrawer(
              context,
              ref,
              onSubmitted: () => ref.invalidate(hqRisksProvider),
            ),
          ),
        ),
      ],
    );
  }
}
