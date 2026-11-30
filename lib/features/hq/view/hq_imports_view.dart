import 'dart:async';

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo.dart';
import '../../../core/services/application_realtime.dart';
import '../../../core/services/public_downloads.dart';
import '../../admin/provider/admin_provider.dart';
import '../../admin/utils/export_saver.dart';
import '../hq_common.dart';
import 'import_live_panel.dart';

// HTTP uses camelCase, while the realtime snapshots use database field names.
dynamic _importData(dynamic value) {
  if (value is List) return value.map(_importData).toList();
  if (value is Map) {
    return value.map(
      (key, item) => MapEntry(
        key.toString().replaceAllMapped(
          RegExp('[A-Z]'),
          (match) => '_${match[0]!.toLowerCase()}',
        ),
        _importData(item),
      ),
    );
  }
  return value;
}

class HqImportsView extends ConsumerStatefulWidget {
  const HqImportsView({super.key, this.menteeMode = false});

  final bool menteeMode;

  @override
  ConsumerState<HqImportsView> createState() => _HqImportsViewState();
}

class _HqImportsViewState extends ConsumerState<HqImportsView> {
  final _jobs = <Map<String, dynamic>>[];
  Map<String, dynamic>? _selected;
  String? _courseId;
  PlatformFile? _file;
  String? _error;
  bool _busy = false;
  bool _refreshing = false;
  bool _loadingPage = false;
  int _requestVersion = 0;
  Timer? _timer;
  double? _uploadProgress;
  StreamSubscription<Map<String, dynamic>>? _subscription;
  int _page = 0;
  String _filter = '';
  bool _live = false;
  bool _showHistory = false;
  bool _newImport = false;
  int? _editingRow;
  final _fields = <String, TextEditingController>{};

  String get _basePath =>
      widget.menteeMode ? '/admin/imports/mentees' : '/admin/imports';

  List<String> get _fieldNames => widget.menteeMode
      ? const [
          'mentor_tel',
          'mentor_email',
          'mentee_prenom',
          'mentee_nom',
          'mentee_tel',
          'mentee_email',
          'age',
          'ecole',
          'classe',
          'ville',
        ]
      : const [
          'prenom',
          'nom',
          'tel',
          'email',
          'role',
          'pays',
          'ville',
          'cert',
          'score',
          'date_exam',
          'cs_tel',
          'cs_email',
        ];

  void _clearEditor() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    _fields.clear();
    _editingRow = null;
  }

  Future<void> _saveCorrection() async {
    final id = _selected?['id'];
    final number = _editingRow;
    final token = await hqStepUp(
      context,
      ref,
      title: context.tr('field_import.save_correction'),
    );
    if (!mounted || token == null || number == null) return;
    await _perform(() async {
      await ref
          .read(apiClientProvider)
          .dio
          .patch<dynamic>(
            '$_basePath/$id/rows/$number/',
            data: _fields.map(
              (key, controller) => MapEntry(key, controller.text),
            ),
            options: Options(headers: {'X-Admin-Step-Up': token}),
          );
      if (mounted) setState(_clearEditor);
    });
  }

  void _subscribe() {
    _subscription?.cancel();
    final id = _selected?['id']?.toString();
    if (id == null) return;
    _live = false;
    final page = _page;
    final filter = _filter;
    final version = _requestVersion;
    _subscription = ref
        .read(applicationRealtimeProvider)
        .watchImport(id, page, filter)
        .listen(
          (snapshot) {
            if (!mounted ||
                version != _requestVersion ||
                _selected?['id'] != id ||
                _page != page ||
                _filter != filter) {
              return;
            }
            setState(() {
              _selected = snapshot;
              _live = true;
              final index = _jobs.indexWhere((job) => job['id'] == id);
              if (index >= 0) _jobs[index] = {..._jobs[index], ...snapshot};
            });
          },
          onError: (Object _) {
            if (mounted && version == _requestVersion) {
              setState(() => _live = false);
            }
          },
        );
  }

  void _select(Map<String, dynamic> job) {
    _requestVersion++;
    _clearEditor();
    setState(() {
      _selected = job;
      _page = 0;
      _filter = '';
      _showHistory = false;
      _newImport = false;
      _error = null;
      _loadingPage = false;
    });
    _subscribe();
    _refresh();
  }

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!_live) _refresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
    _clearEditor();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_refreshing || _busy || _loadingPage) return;
    _refreshing = true;
    final version = _requestVersion;
    final page = _page;
    final filter = _filter;
    final id = _selected?['id'];
    final client = ref.read(apiClientProvider);
    try {
      final response = await client.get<List<dynamic>>('$_basePath/');
      final detail = id == null
          ? null
          : await client.get<Map<String, dynamic>>(
              '$_basePath/$id/?page=$page&status=$filter',
            );
      if (!mounted || version != _requestVersion) return;
      setState(() {
        _jobs
          ..clear()
          ..addAll(
            response.data!.map((v) => Map<String, dynamic>.from(v as Map)),
          );
        if (detail != null && _selected?['id'] == id) {
          _selected = Map<String, dynamic>.from(
            _importData(detail.data) as Map,
          );
        }
      });
      if (_selected == null && _jobs.isNotEmpty) _select(_jobs.first);
    } on DioException catch (error) {
      if (mounted && version == _requestVersion) {
        final data = error.response?.data;
        setState(
          () => _error = data is Map && data['detail'] is String
              ? data['detail'] as String
              : context.tr('field_import.action_failed'),
        );
      }
    } catch (_) {
      if (mounted && version == _requestVersion) {
        setState(() => _error = context.tr('field_import.load_failed'));
      }
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _loadPage(int page, {String? filter}) async {
    if (_loadingPage || _busy) return;
    final id = _selected?['id'];
    if (id == null) return;
    final status = filter ?? _filter;
    final version = ++_requestVersion;
    setState(() {
      _loadingPage = true;
      _live = false;
      _error = null;
    });
    try {
      // HTTP pagination must not wait for transport cleanup. Version guards
      // already reject any late frames from the previous subscription.
      unawaited(_subscription?.cancel());
      if (!mounted || version != _requestVersion) return;
      final response = await ref
          .read(apiClientProvider)
          .get<Map<String, dynamic>>(
            '$_basePath/$id/?page=$page&status=$status',
          );
      if (!mounted || version != _requestVersion) return;
      final data = Map<String, dynamic>.from(_importData(response.data) as Map);
      setState(() {
        _clearEditor();
        _selected = data;
        _page = (data['page'] as num?)?.toInt() ?? page;
        _filter = status;
      });
    } catch (_) {
      if (mounted && version == _requestVersion) {
        setState(() => _error = context.tr('field_import.load_failed'));
      }
    } finally {
      if (mounted && version == _requestVersion) {
        setState(() => _loadingPage = false);
        _subscribe();
      }
    }
  }

  Future<void> _perform(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await operation();
    } on DownloadCancelledException {
      return;
    } on DioException catch (error) {
      if (mounted) {
        final data = error.response?.data;
        setState(
          () => _error = data is Map && data['detail'] is String
              ? data['detail'] as String
              : context.tr('field_import.action_failed'),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.tr('field_import.action_failed'));
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _uploadProgress = null;
        });
      }
    }
    if (mounted) await _refresh();
  }

  Future<void> _pickFile() async {
    await _perform(() async {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        withReadStream: true,
      );
      if (result == null || !mounted) return;
      final file = result.files.single;
      if (file.size > 32 * 1024 * 1024 || file.size == 0) {
        setState(() => _error = context.tr('field_import.size_error'));
        return;
      }
      final stream = file.readStream;
      if (stream == null) throw StateError('File stream unavailable');
      setState(() => _file = file);
    });
  }

  Future<void> _upload() async {
    final file = _file;
    final courseId = _courseId;
    if (file == null || (!widget.menteeMode && courseId == null)) return;
    final client = ref.read(apiClientProvider);
    // A picked stream can only be consumed once; a failed upload needs reselection.
    setState(() => _file = null);
    await _perform(() async {
      final response = await client.dio.post<Map<String, dynamic>>(
        '$_basePath/',
        data: FormData.fromMap({
          if (!widget.menteeMode) 'course_id': courseId,
          'file': MultipartFile.fromStream(
            () => file.readStream!,
            file.size,
            filename: file.name,
          ),
        }),
        options: Options(sendTimeout: const Duration(minutes: 10)),
        onSendProgress: (sent, total) {
          if (mounted && total > 0) {
            setState(() => _uploadProgress = sent / total);
          }
        },
      );
      if (mounted && response.data != null) _select(response.data!);
    });
  }

  Future<void> _action(String action) async {
    final id = _selected?['id'];
    final token = await hqStepUp(
      context,
      ref,
      title: context.tr('field_import.$action'),
    );
    if (token == null || !mounted) return;
    final client = ref.read(apiClientProvider);
    await _perform(() async {
      await client.post(
        '$_basePath/$id/$action/',
        options: Options(headers: {'X-Admin-Step-Up': token}),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(
      adminCoursesProvider((search: '', status: 'published')),
    );
    final selected = _selected;
    final status = selected?['status']?.toString() ?? '';
    final verification = ['UPLOADED', 'VALIDATING', 'READY'].contains(status);
    return NeoPageScaffold(
      title: context.tr(
        widget.menteeMode ? 'field_import.mentee_title' : 'field_import.title',
      ),
      sectionGap: 8,
      navIndex: 2,
      onRefresh: _refresh,
      children: [
        if (selected == null || _newImport) ...[
          Text(
            context.tr(
              widget.menteeMode
                  ? 'field_import.mentee_instructions'
                  : 'field_import.instructions',
            ),
          ),
          const SizedBox(height: 16),
          if (!widget.menteeMode)
            courses.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => Text(context.tr('field_import.load_failed')),
              data: (items) => DropdownButtonFormField<String>(
                initialValue: _courseId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr('field_import.course'),
                ),
                items: [
                  for (final course in items)
                    DropdownMenuItem(
                      value: course.id,
                      child: Text(
                        course.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _courseId = value),
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () {
                        final client = ref.read(apiClientProvider);
                        _perform(() async {
                          if (widget.menteeMode) {
                            final response = await client.get<List<int>>(
                              '$_basePath/template/',
                              options: Options(
                                responseType: ResponseType.bytes,
                              ),
                            );
                            await saveBytesToDownloads(
                              bytes: response.data!,
                              filename: 'omundu-mentor-mentees.xlsx',
                              mimeType: DownloadMime.xlsx,
                            );
                          } else {
                            await saveOmunduImportTemplateXlsx(client);
                          }
                        });
                      },
                icon: const Icon(Icons.download),
                label: Text(context.tr('field_import.template')),
              ),
              FilledButton.icon(
                onPressed: _busy ? null : _pickFile,
                icon: const Icon(Icons.upload_file),
                label: Text(context.tr('field_import.choose_file')),
              ),
              FilledButton.icon(
                onPressed:
                    _busy ||
                        (!widget.menteeMode && _courseId == null) ||
                        _file == null
                    ? null
                    : _upload,
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(context.tr('field_import.verify_file')),
              ),
            ],
          ),
          if (_file != null) Text(_file!.name),
        ] else
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _newImport = true),
              icon: const Icon(Icons.add),
              label: Text(context.tr('field_import.new_import')),
            ),
          ),
        if (_busy) ...[
          const SizedBox(height: 12),
          LinearProgressIndicator(value: _uploadProgress),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
        if (selected != null && !_newImport) ...[
          if ('${selected['error'] ?? ''}'.isNotEmpty)
            SelectableText('${selected['error']}'),
          if (!_showHistory && verification)
            ImportLivePanel(
              key: ValueKey(selected['id']),
              job: selected,
              connected: _live,
            ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (status == 'READY' &&
                  selected['total'] != selected['invalid'] &&
                  selected['total'] != 0)
                FilledButton(
                  onPressed: _busy ? null : () => _action('confirm'),
                  child: Text(
                    context.tr(
                      'field_import.confirm_valid',
                      namedArgs: {
                        'count':
                            '${(selected['total'] as num) - (selected['invalid'] as num)}',
                      },
                    ),
                  ),
                ),
              if ((status == 'FINISHED' && selected['failed'] != 0) ||
                  status == 'ERROR')
                OutlinedButton(
                  onPressed: _busy ? null : () => _action('retry'),
                  child: Text(context.tr('field_import.retry')),
                ),
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () {
                        final client = ref.read(apiClientProvider);
                        _perform(() async {
                          final response = await client.get<List<int>>(
                            '$_basePath/${selected['id']}/errors.xlsx',
                            options: Options(responseType: ResponseType.bytes),
                          );
                          await saveBytesToDownloads(
                            bytes: response.data!,
                            filename: 'import-${selected['id']}-errors.xlsx',
                            mimeType: DownloadMime.xlsx,
                          );
                        });
                      },
                child: Text(context.tr('field_import.errors')),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: () => setState(() => _showHistory = !_showHistory),
            icon: Icon(_showHistory ? Icons.sensors : Icons.manage_search),
            label: Text(
              context.tr(
                _showHistory
                    ? 'field_import.show_live'
                    : 'field_import.show_history',
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!_showHistory && !verification)
            ImportLivePanel(
              key: ValueKey(selected['id']),
              job: selected,
              connected: _live,
            ),
          if (_showHistory) ...[
            Text(context.tr('field_import.preview')),
            HorizontalMenuBar(
              children: [
                for (final value in ['', 'VALID', 'INVALID', 'DONE', 'FAILED'])
                  ChoiceChip(
                    label: Text(
                      context.tr(
                        value.isEmpty
                            ? 'field_import.all_rows'
                            : 'field_import.row_$value',
                      ),
                    ),
                    selected: _filter == value,
                    onSelected: _busy || _loadingPage
                        ? null
                        : (_) => _loadPage(0, filter: value),
                  ),
              ],
            ),
            if (_loadingPage) const LinearProgressIndicator(),
            for (final row in (selected['preview'] as List? ?? [])) ...[
              const Divider(),
              Text(
                '#${row['number']} · ${(row['data'] as Map?)?[widget.menteeMode ? 'mentee_prenom' : 'prenom'] ?? ''} ${(row['data'] as Map?)?[widget.menteeMode ? 'mentee_nom' : 'nom'] ?? ''}',
              ),
              Text(
                '${context.tr('field_import.row_${row['status']}')} · ${row['error'] ?? ''}',
                softWrap: true,
              ),
              if (!widget.menteeMode && row['user_id'] != null)
                Text(
                  context.tr(
                    row['created_account'] == true
                        ? 'field_import.account_created'
                        : 'field_import.account_reused',
                  ),
                ),
              if (!widget.menteeMode && row['certificate_id'] != null)
                Text(context.tr('field_import.certificate_registered')),
              if (row['delivery_status'] != null)
                Text(context.tr('field_import.mail_${row['delivery_status']}')),
              if ('${row['delivery_error'] ?? ''}'.isNotEmpty)
                Text('${row['delivery_error']}'),
              if (['READY', 'FINISHED'].contains(status) &&
                  ['INVALID', 'FAILED'].contains(row['status']) &&
                  (widget.menteeMode ||
                      (row['user_id'] == null &&
                          row['certificate_id'] == null)))
                TextButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(context.tr('field_import.correct_row')),
                  onPressed: _busy
                      ? null
                      : () {
                          setState(() {
                            _clearEditor();
                            _editingRow = row['number'] as int;
                            for (final key in _fieldNames) {
                              _fields[key] = TextEditingController(
                                text: '${(row['data'] as Map?)?[key] ?? ''}',
                              );
                            }
                          });
                        },
                ),
              if (_editingRow == row['number']) ...[
                for (final entry in _fields.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: TextField(
                      controller: entry.value,
                      enabled: !_busy,
                      decoration: InputDecoration(
                        labelText: context.tr(
                          'field_import.fields.${entry.key}',
                        ),
                      ),
                    ),
                  ),
                Wrap(
                  spacing: 12,
                  children: [
                    FilledButton(
                      onPressed: _busy ? null : _saveCorrection,
                      child: Text(context.tr('field_import.save_correction')),
                    ),
                    TextButton(
                      onPressed: _busy ? null : () => setState(_clearEditor),
                      child: Text(context.tr('field_import.cancel_correction')),
                    ),
                  ],
                ),
              ],
            ],
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  key: const ValueKey('import-previous-page'),
                  onPressed: _page == 0 || _loadingPage || _busy
                      ? null
                      : () => _loadPage(_page - 1),
                  child: Text(context.tr('field_import.previous_page')),
                ),
                Text(
                  '${_page + 1} / ${((selected['row_count'] as num? ?? 0) / 50).ceil().clamp(1, 100000000)}',
                ),
                TextButton(
                  key: const ValueKey('import-next-page'),
                  onPressed:
                      _loadingPage ||
                          _busy ||
                          (_page + 1) * 50 >=
                              (selected['row_count'] as num? ?? 0)
                      ? null
                      : () => _loadPage(_page + 1),
                  child: Text(context.tr('field_import.next_page')),
                ),
              ],
            ),
          ],
        ],
        const Divider(height: 32),
        Text(
          context.tr('field_import.history'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        for (final job in _jobs)
          TextButton(
            onPressed: _busy
                ? null
                : () async {
                    _select(job);
                  },
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${job['filename']} · ${context.tr('field_import.status_${job['status']}')}',
              ),
            ),
          ),
      ],
    );
  }
}
