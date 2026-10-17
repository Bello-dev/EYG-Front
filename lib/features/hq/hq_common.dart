import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/admin_pin_pad.dart';
import '../../core/auth/admin_pin_service.dart';
import '../../core/neo/neo.dart';
import '../admin/provider/admin_provider.dart';
import '../admin/utils/export_saver.dart';

/// Jeton de confirmation PIN pour une action sensible, `null` si annulé.
Future<String?> hqStepUp(BuildContext context, WidgetRef ref, {String? title, String? subtitle}) =>
    ensureAdminStepUp(context, ref.read(adminPinServiceProvider), title: title, subtitle: subtitle);

const hqExportTypes = {
  'mentors': 'Mentores',
  'reports': 'Rapports',
  'risks': 'Signalements',
};

/// Télécharge un export CSV du serveur et l’enregistre sur l’appareil.
Future<void> hqExportCsv(BuildContext context, WidgetRef ref, String type) async {
  showMaquetteToast(context, 'Export ${hqExportTypes[type] ?? type} en cours…', icon: Icons.download);
  try {
    final bytes = await ref.read(adminRepositoryProvider).downloadExport(type: type);
    final saved = await saveCsvExport(type: type, bytes: bytes);
    if (context.mounted) showMaquetteToast(context, 'Enregistré dans ${saved.location}', icon: Icons.task_alt);
  } catch (e) {
    if (context.mounted) showMaquetteToast(context, 'Export impossible : $e', icon: Icons.error_outline);
  }
}

/// Rangée de chips d’export CSV (mentores, rapports, signalements).
class HqExportChips extends ConsumerWidget {
  const HqExportChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final entry in hqExportTypes.entries)
          NeoChip(
            label: entry.value,
            icon: Icons.file_download_outlined,
            compact: true,
            onTap: () => hqExportCsv(context, ref, entry.key),
          ),
      ],
    );
  }
}
