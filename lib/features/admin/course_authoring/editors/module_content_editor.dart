import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../trainning/ui/module_content_preview.dart';
import '../../model/admin_models.dart';
import '../admin_course_mapper.dart';
import '../admin_module_upload_utils.dart';
import '../models/admin_form_results.dart';
import '../../../../core/neo/neo_shapes.dart';

class ModuleContentEditor extends StatefulWidget {
  const ModuleContentEditor({
    super.key,
    required this.module,
    this.initialDraft,
    this.pendingAssetFilename,
    this.isUploading = false,
    this.uploadProgress,
    this.onUpload,
    this.onDeleteAsset,
    this.onClearPendingAsset,
    this.onTypeChanged,
  });

  final AdminModuleModel? module;
  final ModuleFormResult? initialDraft;
  final String? pendingAssetFilename;
  final bool isUploading;
  final double? uploadProgress;
  final VoidCallback? onUpload;
  final VoidCallback? onDeleteAsset;
  final VoidCallback? onClearPendingAsset;
  final ValueChanged<String>? onTypeChanged;

  @override
  ModuleContentEditorState createState() => ModuleContentEditorState();
}

class ModuleContentEditorState extends State<ModuleContentEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _durationController;
  late final TextEditingController _textController;
  late String _type;

  String get currentType => _type;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _durationController = TextEditingController();
    _textController = TextEditingController();
    _load();
  }

  @override
  void didUpdateWidget(covariant ModuleContentEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialDraft != widget.initialDraft ||
        oldWidget.module != widget.module) {
      _load();
    }
  }

  void _load() {
    final draft = widget.initialDraft;
    final module = widget.module;
    _titleController.text = draft?.title ?? module?.title ?? '';
    _durationController.text = draft?.durationMinutes != null
        ? '${draft!.durationMinutes}'
        : module == null || module.durationMinutes == 0
        ? ''
        : '${module.durationMinutes}';
    _textController.text = draft?.textContent ?? module?.textContent ?? '';
    _type = draft?.type ?? module?.type ?? 'TEXT_ARTICLE';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    _textController.dispose();
    super.dispose();
  }

  ModuleFormResult? buildResult() {
    if (_formKey.currentState?.validate() != true) return null;
    final duration = int.tryParse(_durationController.text.trim());
    return ModuleFormResult(
      title: _titleController.text.trim(),
      type: _type,
      textContent: _textController.text,
      durationMinutes: duration,
    );
  }

  bool _hasAsset(AdminModuleModel module) =>
      module.assetStatus == 'READY' ||
      module.originalFilename.isNotEmpty ||
      (module.accessUrl?.isNotEmpty ?? false);

  @override
  Widget build(BuildContext context) {
    final module = widget.module;
    final pendingFilename = widget.pendingAssetFilename?.trim();
    final hasPendingAsset =
        pendingFilename != null && pendingFilename.isNotEmpty;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: tr('admin.courses_module_title'),
            ),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? tr('admin.courses_required') : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: InputDecoration(
              labelText: tr('admin.courses_module_type'),
            ),
            items: [
              for (final type in adminModuleTypes)
                DropdownMenuItem(value: type, child: Text(type)),
            ],
            onChanged: module == null
                ? (value) {
                    if (value == null) return;
                    setState(() => _type = value);
                    widget.onTypeChanged?.call(value);
                  }
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _durationController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: tr('admin.courses_module_duration'),
            ),
          ),
          if (_type == 'TEXT_ARTICLE') ...[
            const SizedBox(height: 16),
            Text(
              tr('admin.courses_markdown_editor'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _textController,
              minLines: 8,
              maxLines: 16,
              decoration: InputDecoration(
                hintText: tr('admin.courses_markdown_hint'),
                border: const NeoInputBorder(),
              ),
            ),
          ] else ...[
            const SizedBox(height: 16),
            if (module != null && _hasAsset(module)) ...[
              Stack(
                clipBehavior: Clip.none,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.12),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 320),
                        child: SingleChildScrollView(
                          child: ModuleContentPreview(
                            module: AdminCourseMapper.toModule(module),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filledTonal(
                      onPressed: widget.isUploading
                          ? null
                          : widget.onDeleteAsset,
                      icon: const Icon(Icons.delete_outline_rounded),
                      tooltip: tr('admin.courses_delete_asset_confirm'),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ] else if (module != null)
              Text(
                tr('admin.courses_asset_missing'),
                style: const TextStyle(color: AppColors.textSecondary),
              )
            else if (hasPendingAsset)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr(
                        'admin.courses_pending_asset',
                        namedArgs: {'filename': pendingFilename},
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (widget.onClearPendingAsset != null)
                    IconButton(
                      onPressed: widget.isUploading
                          ? null
                          : widget.onClearPendingAsset,
                      icon: const Icon(Icons.close_rounded),
                      tooltip: tr('admin.courses_clear_pending_asset'),
                    ),
                ],
              ),
            if (widget.isUploading && widget.uploadProgress != null) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(value: widget.uploadProgress),
            ],
            const SizedBox(height: 8),
            Text(
              tr('admin.courses_asset_upload_on_save'),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: widget.isUploading ? null : widget.onUpload,
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(
                module != null && _hasAsset(module) || hasPendingAsset
                    ? tr('admin.courses_replace_asset')
                    : tr('admin.courses_add_asset'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
