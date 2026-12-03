import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/neo/neo.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/public_downloads_result.dart';
import '../../../core/services/whatsapp_contact.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../../admin/utils/export_saver.dart';
import '../../auth/model/user_model.dart';
import '../supervision_cache.dart';

class MissingReportsView extends ConsumerStatefulWidget {
  const MissingReportsView({super.key, this.analyticsMode = false});
  final bool analyticsMode;

  @override
  ConsumerState<MissingReportsView> createState() => _MissingReportsViewState();
}

class _MissingReportsViewState extends ConsumerState<MissingReportsView> {
  final _search = TextEditingController();
  final _city = TextEditingController();
  DateTime? _week;
  DateTime? _loadedWeek;
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;
  String? _error;
  bool _offline = false;
  String? _chiefId;
  Future<List<AdminUserModel>>? _chiefs;
  String get _query => Uri(
    queryParameters: {
      'missing': widget.analyticsMode ? 'false' : 'true',
      if (_search.text.trim().isNotEmpty) 'query': _search.text.trim(),
      if (_city.text.trim().isNotEmpty) 'city': _city.text.trim(),
      if (_week != null) 'week': DateFormat('yyyy-MM-dd').format(_week!),
      'chief': ?_chiefId,
    },
  ).query;

  Future<void> _export() async {
    try {
      final response = await ref
          .read(apiClientProvider)
          .get<List<int>>(
            '${ApiEndpoints.reportCompliance}?$_query&file_format=xlsx',
            options: Options(responseType: ResponseType.bytes),
          );
      await saveXlsxExport(type: 'mentoring', bytes: response.data!);
    } on DownloadCancelledException {
      return;
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('admin.export_failed'))),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    if (ref.read(currentUserProvider).valueOrNull?.isAdmin == true) {
      _chiefs = ref
          .read(adminRepositoryProvider)
          .getAdminUsers(role: UserRole.sectorChief);
    }
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _search.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final query = _query;
      final snapshot = await loadSupervisionSnapshot(
        ref,
        '${ApiEndpoints.reportCompliance}?$query',
      );
      final data = snapshot['payload'] as Map;
      if (!mounted) return;
      setState(() {
        _offline = snapshot['offline'] == true;
        _loadedWeek = DateTime.tryParse(
          '${data['weekStart'] ?? data['week_start'] ?? ''}',
        );
        _rows = (data['rows'] as List? ?? const [])
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.tr('reports_missing.load_failed'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _reportWeek(BuildContext context) {
    final start = _loadedWeek;
    if (start == null) return null;
    final format = DateFormat.yMMMd(context.locale.toLanguageTag());
    return '${format.format(start)} - ${format.format(start.add(const Duration(days: 6)))}';
  }

  @override
  Widget build(BuildContext context) => NeoPageScaffold(
    title: context.tr(
      widget.analyticsMode ? 'mentor_activity.title' : 'reports_missing.title',
    ),
    navIndex: 1,
    onRefresh: _load,
    children: [
      if (widget.analyticsMode)
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _offline ? null : _export,
            icon: const Icon(Icons.download),
            label: const Text('Excel'),
          ),
        ),
      if (_offline) Text(context.tr('reports_missing.offline_snapshot')),
      Text(
        context.tr(
          widget.analyticsMode
              ? 'mentor_activity.subtitle'
              : 'reports_missing.subtitle',
        ),
        style: const TextStyle(fontFamily: 'Inter', color: Color(0xFF5B6A70)),
      ),
      const SizedBox(height: 12),
      ResponsiveWrapGrid(
        minItemWidth: 280,
        maxColumns: 4,
        children: [
          Row(
            children: [
              Expanded(
                child: NeoSearchField(
                  initial: _search.text,
                  hint: context.tr('reports_missing.search'),
                  onChanged: (value) => _search.text = value,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: context.tr('common.search'),
                onPressed: _load,
                icon: const Icon(Icons.search),
              ),
            ],
          ),
          TextField(
            controller: _city,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              labelText: context.tr('reports_missing.city'),
              prefixIcon: const Icon(Icons.location_city_outlined),
            ),
          ),
          if (ref.watch(currentUserProvider).valueOrNull?.isAdmin == true)
            FutureBuilder<List<AdminUserModel>>(
              future: _chiefs,
              builder: (context, snapshot) => DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _chiefId,
                decoration: InputDecoration(
                  labelText: context.tr('reports_missing.chief'),
                ),
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(context.tr('reports_missing.all_chiefs')),
                  ),
                  for (final chief in snapshot.data ?? [])
                    DropdownMenuItem(
                      value: chief.id,
                      child: Text(
                        chief.displayName,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _chiefId = value == '' ? null : value);
                  _load();
                },
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () async {
                final selected = await showDatePicker(
                  context: context,
                  initialDate: _week ?? DateTime.now(),
                  firstDate: DateTime.now().subtract(const Duration(days: 730)),
                  lastDate: DateTime.now(),
                );
                if (selected != null && mounted) {
                  setState(() => _week = selected);
                  await _load();
                }
              },
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                _week == null
                    ? context.tr('reports_missing.current_week')
                    : DateFormat.yMMMd(
                        context.locale.languageCode,
                      ).format(_week!),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (_loading) const NeoLoadingState(),
      if (_error != null) NeoErrorState(message: _error!, onRetry: _load),
      if (!_loading && _error == null && _rows.isEmpty)
        NeoEmptyState(
          icon: Icons.task_alt,
          title: context.tr('reports_missing.all_submitted'),
          message: context.tr('reports_missing.all_submitted_hint'),
        ),
      for (final row in _rows) ...[
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${row['name'] ?? ''}',
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  NeoStatusPill(
                    label: context.tr(
                      row['submitted'] == true
                          ? 'mentor_activity.submitted'
                          : 'reports_missing.missing',
                    ),
                    tone: row['submitted'] == true
                        ? NeoTone.success
                        : NeoTone.danger,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(
                  'reports_missing.mentor_summary',
                  namedArgs: {
                    'city': '${row['city'] ?? '-'}',
                    'count':
                        '${row['menteeCount'] ?? row['mentee_count'] ?? 0}',
                  },
                ),
              ),
              const SizedBox(height: 10),
              if (widget.analyticsMode)
                Text(
                  context.tr(
                    'mentor_activity.summary',
                    namedArgs: {
                      'sessions': '${row['sessions'] ?? 0}',
                      'present': '${row['present'] ?? 0}',
                      'absent': '${row['absent'] ?? 0}',
                      'risks': '${row['openRisks'] ?? row['open_risks'] ?? 0}',
                    },
                  ),
                ),
              LedgeButton(
                icon: Icons.person_search,
                label: context.tr('reports_missing.open_mentor'),
                onPressed: () => context.push(
                  RoutePaths.teamMentorPath(
                    '${row['mentorId'] ?? row['mentor_id']}',
                  ),
                ),
              ),
              if (row['submitted'] == false &&
                  whatsappNumber('${row['phone'] ?? ''}') != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: WhatsAppButton(
                    compact: true,
                    onPressed: () {
                      final week = _reportWeek(context);
                      openWhatsAppDraft(
                        context,
                        phone: '${row['phone']}',
                        name: '${row['name'] ?? ''}',
                        topic: week == null
                            ? 'missing_report'
                            : 'missing_report_week',
                        week: week,
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ],
  );
}
