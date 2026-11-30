import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo_page.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/public_downloads_result.dart';
import '../../admin/provider/admin_provider.dart';
import '../../admin/utils/export_saver.dart';
import '../../supervision/widgets/proxy_report_drawer.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';

/// Admin HQ — onglet Réseau (imports + secteurs), aligné maquette page 12.
class AdminNetworkHome extends ConsumerStatefulWidget {
  const AdminNetworkHome({super.key, this.refreshToken = 0});

  final int refreshToken;

  @override
  ConsumerState<AdminNetworkHome> createState() => _AdminNetworkHomeState();
}

class _AdminNetworkHomeState extends ConsumerState<AdminNetworkHome> {
  var _downloading = false;

  @override
  void didUpdateWidget(covariant AdminNetworkHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      ref.invalidate(hqV2AnalyticsProvider);
    }
  }

  Future<void> _downloadImportTemplate() async {
    if (_downloading) return;
    setState(() => _downloading = true);
    try {
      final saved = await saveOmunduImportTemplateXlsx(
        ref.read(apiClientProvider),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'home.network_template_saved',
              namedArgs: {'location': saved.location},
            ),
          ),
        ),
      );
    } on DownloadCancelledException {
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('home.network_template_save_failed')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final analyticsAsync = ref.watch(hqV2AnalyticsProvider);
    return analyticsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (_, _) => Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          context.tr('home.network_load_failed'),
          style: const TextStyle(fontFamily: 'Inter', color: Color(0xFF5B6A70)),
        ),
      ),
      data: (data) => RefreshIndicator(
        onRefresh: () async => ref.invalidate(hqV2AnalyticsProvider),
        child: _NetworkBody(
          data: data,
          downloading: _downloading,
          onDownloadTemplate: _downloadImportTemplate,
        ),
      ),
    );
  }
}

class _NetworkBody extends StatelessWidget {
  const _NetworkBody({
    required this.data,
    required this.downloading,
    required this.onDownloadTemplate,
  });

  final Map<String, dynamic> data;
  final bool downloading;
  final VoidCallback onDownloadTemplate;

  @override
  Widget build(BuildContext context) {
    final sectors = (data['sectors'] as List?)?.cast<Map>() ?? const [];
    final mentors = _int(data['mentors']);
    final mentees = _int(data['mentees']);

    return ListView(
      padding: MaquetteLayout.scrollPaddingFor(context),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('home_updates.assignments_capacity'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.push(RoutePaths.mentorAssignmentRequests),
                    icon: const Icon(Icons.person_add_alt),
                    label: Text(context.tr('mentor_requests.title')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.push('/review/mentoring-analytics'),
                    icon: const Icon(Icons.groups_outlined),
                    label: Text(context.tr('mentor_activity.title')),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('home.network_imports_title'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr('home.network_imports_hint'),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  height: 1.35,
                  color: Color(0xFF5B6A70),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => context.push('/hq/imports'),
                icon: const Icon(Icons.upload_file),
                label: Text(context.tr('field_import.title')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => context.push(RoutePaths.hqMenteeImports),
                icon: const Icon(Icons.group_add_outlined),
                label: Text(context.tr('field_import.mentee_title')),
              ),
              const SizedBox(height: 10),
              Opacity(
                opacity: downloading ? 0.72 : 1,
                child: LedgeButton(
                  expand: true,
                  icon: Icons.file_download_outlined,
                  label: downloading
                      ? context.tr('home.network_downloading')
                      : context.tr('home.network_download_template'),
                  onPressed: downloading ? () {} : onDownloadTemplate,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('home.network_management'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 4),
              NeoListRow(
                leading: const Icon(
                  Icons.manage_accounts_outlined,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: context.tr('admin.users_title'),
                subtitle: context.tr('home.network_accounts_hint'),
                onTap: () => context.push(RoutePaths.hqUsers),
              ),
              NeoListRow(
                leading: const Icon(
                  Icons.groups,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: 'Mentores · $mentors',
                subtitle: 'Fiches, rapports manquants, alertes',
                onTap: () => context.push(RoutePaths.hqMentors),
              ),
              NeoListRow(
                leading: const Icon(
                  Icons.school_outlined,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: context.tr(
                  'home.network_mentees_count',
                  namedArgs: {'count': '$mentees'},
                ),
                subtitle: context.tr('home.network_mentees_hint'),
                onTap: () => context.push(RoutePaths.hqMentees),
              ),
              NeoListRow(
                leading: const Icon(
                  Icons.workspace_premium_outlined,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: context.tr('admin.certificates_title'),
                subtitle: context.tr('home.network_certificates_hint'),
                onTap: () => context.push(RoutePaths.hqCertificates),
              ),
              NeoListRow(
                leading: const Icon(
                  Icons.cloud_off_outlined,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: 'Apprenantes hors ligne',
                subtitle: 'Comptes sans smartphone',
                onTap: () => context.push(RoutePaths.offlineLearners),
              ),
              NeoListRow(
                showDivider: false,
                leading: const Icon(
                  Icons.edit_note,
                  size: 22,
                  color: Color(0xFF1758A6),
                ),
                title: context.tr('admin.action_proxy_report'),
                subtitle: context.tr('home.proxy_report_hint'),
                onTap: () => showProxyReportDrawer(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sectors.isEmpty
                    ? 'Gestion des secteurs'
                    : 'Gestion des ${sectors.length} secteurs',
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 10),
              if (sectors.isEmpty)
                Text(
                  context.tr('home.network_no_sector'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Color(0xFF5B6A70),
                  ),
                )
              else
                for (final sector in sectors)
                  _NetworkSectorRow(
                    map: Map<String, dynamic>.from(sector),
                    onOpen: () => _openSectorAccounts(
                      context,
                      Map<String, dynamic>.from(sector),
                    ),
                  ),
              if (sectors.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  context.tr(
                    'home.network_total',
                    namedArgs: {'mentors': '$mentors', 'mentees': '$mentees'},
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: Color(0xFF5B6A70),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _openSectorAccounts(BuildContext context, Map<String, dynamic> sector) {
    final city = (sector['filter_city'] ?? sector['city'] ?? sector['name'])
        ?.toString()
        .trim();
    if (city == null || city.isEmpty) {
      context.push(RoutePaths.hqUsers);
      return;
    }
    context.push('${RoutePaths.hqUsers}?city=${Uri.encodeComponent(city)}');
  }
}

class _NetworkSectorRow extends StatelessWidget {
  const _NetworkSectorRow({required this.map, required this.onOpen});

  final Map<String, dynamic> map;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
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
                    Text(
                      '${map['name'] ?? ''}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: Color(0xFF0A2540),
                      ),
                    ),
                    Text(
                      'CS : ${map['chief']} · ${map['mentors']} mentores · ${map['mentees']} suivis',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        color: Color(0xFF5B6A70),
                      ),
                    ),
                  ],
                ),
              ),
              NeoChip(
                label: map['at_risk'] == true || map['atRisk'] == true
                    ? context.tr('admin.at_risk')
                    : context.tr('admin.users_status_active'),
                done: map['at_risk'] != true && map['atRisk'] != true,
                alert: map['at_risk'] == true || map['atRisk'] == true,
                compact: true,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

int _int(Object? value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value.toString()) ?? 0;
}
