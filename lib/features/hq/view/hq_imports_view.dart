import 'dart:async';

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo.dart';
import '../../../core/services/public_downloads.dart';
import '../../admin/provider/admin_provider.dart';
import '../../admin/utils/export_saver.dart';
import '../hq_common.dart';

class HqImportsView extends ConsumerStatefulWidget {
  const HqImportsView({super.key});

  @override
  ConsumerState<HqImportsView> createState() => _HqImportsViewState();
}

class _HqImportsViewState extends ConsumerState<HqImportsView> {
  final _jobs = <Map<String, dynamic>>[];
  Map<String, dynamic>? _selected;
  String? _courseId;
  String? _error;
  bool _busy = false;
  bool _refreshing = false;
  Timer? _timer;
  double? _uploadProgress;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_refreshing || _busy) return;
    _refreshing = true;
    final client = ref.read(apiClientProvider);
    try {
      final response = await client.get<List<dynamic>>('/admin/imports/');
      final id = _selected?['id'];
      final detail = id == null
          ? null
          : await client.get<Map<String, dynamic>>('/admin/imports/$id/');
      if (!mounted) return;
      setState(() {
        _jobs
          ..clear()
          ..addAll(
            response.data!.map((v) => Map<String, dynamic>.from(v as Map)),
          );
        if (detail != null && _selected?['id'] == id) _selected = detail.data;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.tr('field_import.load_failed'));
      }
    } finally {
      _refreshing = false;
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

  Future<void> _upload() async {
    final client = ref.read(apiClientProvider);
    final courseId = _courseId;
    await _perform(() async {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx'],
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
      final response = await client.dio.post<Map<String, dynamic>>(
        '/admin/imports/',
        data: FormData.fromMap({
          'course_id': courseId,
          'file': MultipartFile.fromStream(
            () => stream,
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
      if (mounted) setState(() => _selected = response.data);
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
        '/admin/imports/$id/$action/',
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
    return NeoPageScaffold(
      title: context.tr('field_import.title'),
      navIndex: 2,
      onRefresh: _refresh,
      children: [
        Text(context.tr('field_import.instructions')),
        const SizedBox(height: 16),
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
                  child: Text(course.title, overflow: TextOverflow.ellipsis),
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
                        await saveOmunduImportTemplateXlsx(client);
                      });
                    },
              icon: const Icon(Icons.download),
              label: Text(context.tr('field_import.template')),
            ),
            FilledButton.icon(
              onPressed: _busy || _courseId == null ? null : _upload,
              icon: const Icon(Icons.upload_file),
              label: Text(context.tr('field_import.upload')),
            ),
          ],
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
        if (selected != null) ...[
          const Divider(height: 32),
          Text(
            '${selected['filename']}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(context.tr('field_import.status_$status')),
          Text(
            context.tr(
              'field_import.counts',
              namedArgs: {
                'total': '${selected['total']}',
                'invalid': '${selected['invalid']}',
                'processed': '${selected['processed']}',
                'failed': '${selected['failed']}',
              },
            ),
          ),
          if ('${selected['error'] ?? ''}'.isNotEmpty)
            SelectableText('${selected['error']}'),
          const SizedBox(height: 12),
          Text(context.tr('field_import.delivery_hint')),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (status == 'READY' &&
                  selected['invalid'] == 0 &&
                  selected['total'] != 0)
                FilledButton(
                  onPressed: _busy ? null : () => _action('confirm'),
                  child: Text(context.tr('field_import.confirm')),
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
                            '/admin/imports/${selected['id']}/errors/',
                            options: Options(responseType: ResponseType.bytes),
                          );
                          await saveBytesToDownloads(
                            bytes: response.data!,
                            filename: 'import-${selected['id']}-errors.csv',
                            mimeType: DownloadMime.csv,
                          );
                        });
                      },
                child: Text(context.tr('field_import.errors')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(context.tr('field_import.preview')),
          for (final row in (selected['preview'] as List? ?? [])) ...[
            const Divider(),
            Text(
              '#${row['number']} · ${(row['data'] as Map?)?['prenom'] ?? ''} ${(row['data'] as Map?)?['nom'] ?? ''}',
            ),
            Text(
              '${context.tr('field_import.row_${row['status']}')} · ${row['error'] ?? ''}',
              softWrap: true,
            ),
            if (row['delivery_status'] != null)
              Text(context.tr('field_import.mail_${row['delivery_status']}')),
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
                    setState(() => _selected = job);
                    await _refresh();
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
