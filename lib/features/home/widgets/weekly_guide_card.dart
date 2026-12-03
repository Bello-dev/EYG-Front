import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/services/public_downloads.dart';

final weeklyGuidesProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final userId = ref.watch(
    currentUserProvider.select((value) => value.valueOrNull?.id),
  );
  if (userId == null) return {};
  final response = await ref
      .watch(apiClientProvider)
      .get<Map<String, dynamic>>(ApiEndpoints.weeklyGuides);
  return response.data ?? {};
});

class WeeklyGuideCard extends ConsumerStatefulWidget {
  const WeeklyGuideCard({super.key, required this.isAdmin});

  final bool isAdmin;

  @override
  ConsumerState<WeeklyGuideCard> createState() => _WeeklyGuideCardState();
}

class _WeeklyGuideCardState extends ConsumerState<WeeklyGuideCard> {
  static const _maxBytes = 10 * 1024 * 1024;
  final _title = TextEditingController();
  PlatformFile? _file;
  bool _editing = false;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _message(String key) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.tr(key))));
  }

  Future<void> _pickPdf() async {
    try {
      final selection = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (!mounted || selection == null) return;
      final file = selection.files.single;
      if (file.size > _maxBytes || file.bytes == null || file.size == 0) {
        _message('weekly_guide.pdf_invalid');
        return;
      }
      setState(() => _file = file);
    } on Exception {
      _message('weekly_guide.pdf_invalid');
    }
  }

  Future<void> _publish() async {
    final title = _title.text.trim();
    final bytes = _file?.bytes;
    if (_busy || title.isEmpty || bytes == null) {
      _message('weekly_guide.fields_required');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(apiClientProvider)
          .post<void>(
            ApiEndpoints.weeklyGuides,
            data: FormData.fromMap({
              'title': title,
              'pdf': MultipartFile.fromBytes(bytes, filename: 'guide.pdf'),
            }),
          );
      if (!mounted) return;
      _title.clear();
      setState(() {
        _editing = false;
        _file = null;
      });
      ref.invalidate(weeklyGuidesProvider);
      _message('weekly_guide.published');
    } on DioException catch (error) {
      if (!mounted) return;
      if (error.response?.statusCode == 409) {
        ref.invalidate(weeklyGuidesProvider);
        _message('weekly_guide.duplicate');
      } else {
        _message('weekly_guide.publish_failed');
      }
    } on Exception {
      _message('weekly_guide.publish_failed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(Map guide) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final response = await ref
          .read(apiClientProvider)
          .get<List<int>>(
            ApiEndpoints.weeklyGuidePdf(guide['id'].toString()),
            options: Options(responseType: ResponseType.bytes),
          );
      await saveBytesToDownloads(
        bytes: response.data ?? const [],
        filename: 'omundu-guide-${guide['week_start']}.pdf',
        mimeType: DownloadMime.pdf,
      );
    } on DownloadCancelledException {
      return;
    } on Exception {
      _message('weekly_guide.download_failed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(weeklyGuidesProvider);
    final data = state.valueOrNull;
    final guides = (data?['guides'] as List? ?? const []).whereType<Map>();
    final canPublish = data?['can_publish'] == true;
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.menu_book_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.tr('weekly_guide.title'),
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (state.isLoading && data == null)
              const LinearProgressIndicator()
            else if (state.hasError && data == null)
              TextButton(
                onPressed: () => ref.invalidate(weeklyGuidesProvider),
                child: Text(context.tr('weekly_guide.reload')),
              )
            else if (guides.isEmpty)
              Text(context.tr('weekly_guide.empty')),
            for (final guide in guides)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: Text(guide['title'].toString()),
                subtitle: Text(
                  context.tr(
                    guide['scope'] == 'national'
                        ? 'weekly_guide.national'
                        : 'weekly_guide.sector',
                  ),
                ),
                trailing: IconButton(
                  tooltip: context.tr('weekly_guide.download'),
                  onPressed: _busy ? null : () => _download(guide),
                  icon: const Icon(Icons.download),
                ),
              ),
            if (canPublish && !_editing)
              OutlinedButton.icon(
                onPressed: _busy ? null : () => setState(() => _editing = true),
                icon: const Icon(Icons.upload_file),
                label: Text(context.tr('weekly_guide.add')),
              ),
            if (canPublish && _editing) ...[
              const SizedBox(height: 12),
              Text(
                context.tr(
                  widget.isAdmin
                      ? 'weekly_guide.notify_national'
                      : 'weekly_guide.notify_sector',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _title,
                enabled: !_busy,
                maxLength: 160,
                decoration: InputDecoration(
                  labelText: context.tr('weekly_guide.pdf_title'),
                ),
              ),
              if (_file != null) Text(_file!.name),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _busy ? null : _pickPdf,
                    child: Text(context.tr('weekly_guide.pick_pdf')),
                  ),
                  FilledButton(
                    onPressed: _busy ? null : _publish,
                    child: Text(context.tr('weekly_guide.publish')),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() => _editing = false),
                    child: Text(context.tr('common.cancel')),
                  ),
                ],
              ),
            ],
            if (_busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
