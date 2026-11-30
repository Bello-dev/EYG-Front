import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/admin_pin_pad.dart';
import '../../core/auth/admin_pin_service.dart';
import '../../core/neo/neo.dart';
import '../../core/services/public_downloads_result.dart';
import '../admin/provider/admin_provider.dart';
import '../admin/utils/export_saver.dart';

/// Jeton de confirmation PIN pour une action sensible, `null` si annulé.
Future<String?> hqStepUp(
  BuildContext context,
  WidgetRef ref, {
  String? title,
  String? subtitle,
}) => ensureAdminStepUp(
  context,
  ref.read(adminPinServiceProvider),
  title: title,
  subtitle: subtitle,
);

const hqExportTypes = {
  'mentors': 'admin.export_mentors',
  'reports': 'admin.export_reports',
  'risks': 'admin.export_risks',
};

/// Télécharge un export CSV du serveur et l’enregistre sur l’appareil.
Future<void> hqExportCsv(
  BuildContext context,
  WidgetRef ref,
  String type,
) async {
  final label = hqExportTypes[type] == null
      ? type
      : context.tr(hqExportTypes[type]!);
  showMaquetteToast(
    context,
    context.tr('admin.export_in_progress', namedArgs: {'name': label}),
    icon: Icons.download,
  );
  try {
    final bytes = await ref
        .read(adminRepositoryProvider)
        .downloadExport(type: type, format: 'xlsx');
    final saved = await saveXlsxExport(type: type, bytes: bytes);
    if (context.mounted) {
      showMaquetteToast(
        context,
        context.tr('admin.export_saved', namedArgs: {'path': saved.location}),
        icon: Icons.task_alt,
      );
    }
  } on DownloadCancelledException {
    return;
  } catch (e) {
    if (context.mounted) {
      showMaquetteToast(
        context,
        context.tr('admin.export_failed_details', namedArgs: {'error': '$e'}),
        icon: Icons.error_outline,
      );
    }
  }
}

/// Rangée de chips d’export CSV (mentores, rapports, signalements).
class HqExportChips extends ConsumerWidget {
  const HqExportChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => HorizontalMenuBar(
    spacing: 6,
    children: [
      for (final entry in hqExportTypes.entries)
        NeoChip(
          label: context.tr(entry.value),
          icon: Icons.file_download_outlined,
          compact: true,
          onTap: () => hqExportCsv(context, ref, entry.key),
        ),
    ],
  );
}
