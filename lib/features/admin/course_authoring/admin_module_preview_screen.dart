import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../trainning/ui/progress_pill.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';
import 'admin_course_actions.dart';
import 'admin_course_mapper.dart';
import 'admin_edit_state.dart';
import 'admin_entity_edit_controls.dart';
import 'admin_finish_helper.dart';
import 'admin_module_upload_utils.dart';
import 'editors/module_content_editor.dart';
import 'models/admin_form_results.dart';
import 'models/admin_module_save_progress.dart';
import 'widgets/admin_module_draft_preview.dart';
import 'widgets/admin_module_live_preview.dart';

class AdminModulePreviewScreen extends ConsumerStatefulWidget {
  const AdminModulePreviewScreen({
    super.key,
    required this.courseId,
    required this.moduleId,
    required this.sectionId,
  });

  final String courseId;
  final String moduleId;
  final String sectionId;

  bool get isNew => moduleId == 'new';

  @override
  ConsumerState<AdminModulePreviewScreen> createState() =>
      _AdminModulePreviewScreenState();
}

class _AdminModulePreviewScreenState
    extends ConsumerState<AdminModulePreviewScreen> {
  bool _isSaving = false;
  AdminModuleSaveProgress? _saveProgress;
  PendingModuleAsset? _pendingAsset;
  String? _persistedModuleId;
  final _editorKey = GlobalKey<ModuleContentEditorState>();

  String get _entityKey => widget.isNew
      ? 'module:new:${widget.sectionId}'
      : adminModuleEntityKey(widget.moduleId);

  @override
  void initState() {
    super.initState();
    if (widget.isNew) {
      Future.microtask(() {
        ref
            .read(adminCourseEditProvider(widget.courseId).notifier)
            .startEditing(_entityKey);
      });
    }
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Future<void> _pickPendingAsset(AdminCourseActions actions) async {
    final type =
        _editorKey.currentState?.currentType ??
        (ref.read(adminCourseEditProvider(widget.courseId)).draftFor(_entityKey)
                as ModuleFormResult?)
            ?.type ??
        'VIDEO_MP4';
    final picked = await actions.pickModuleAsset(
      moduleType: type,
      showSnack: _showSnack,
    );
    if (picked == null || !mounted) return;
    setState(() => _pendingAsset = picked);
  }

  AdminModuleModel _previewModule(
    AdminModuleModel adminModule,
    ModuleFormResult? draft,
    AdminCourseEditState editState,
  ) {
    if (draft == null || !editState.isDirty(_entityKey)) {
      return adminModule;
    }
    return AdminModuleModel(
      id: adminModule.id,
      title: draft.title,
      type: draft.type,
      assetProvider: adminModule.assetProvider,
      assetStatus: adminModule.assetStatus,
      originalFilename: adminModule.originalFilename,
      mimeType: adminModule.mimeType,
      textContent: draft.textContent,
      fileSize: adminModule.fileSize,
      externalAssetId: adminModule.externalAssetId,
      orderIndex: adminModule.orderIndex,
      durationMinutes: draft.durationMinutes ?? 0,
      accessUrl: adminModule.accessUrl,
      accessType: adminModule.accessType,
      streamVideoId: adminModule.streamVideoId,
      streamLibraryId: adminModule.streamLibraryId,
      expiresAt: adminModule.expiresAt,
    );
  }

  @override
  Widget build(BuildContext context) {
    final courseAsync = ref.watch(adminCourseDetailProvider(widget.courseId));
    final editState = ref.watch(adminCourseEditProvider(widget.courseId));
    final editNotifier = ref.read(
      adminCourseEditProvider(widget.courseId).notifier,
    );
    final actions = ref.read(adminCourseActionsProvider);
    final isEditing = editState.isEditing(_entityKey);
    final draft = editState.draftFor(_entityKey) as ModuleFormResult?;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: courseAsync.maybeWhen(
          data: (course) {
            if (widget.isNew) return Text(tr('admin.courses_add_module'));
            final section = course.sections
                .where((s) => s.id == widget.sectionId)
                .firstOrNull;
            final module = section?.modules
                .where((m) => m.id == widget.moduleId)
                .firstOrNull;
            return Text(module?.title ?? tr('training.module_fallback'));
          },
          orElse: () => Text(tr('training.module_fallback')),
        ),
        backgroundColor: AppColors.background,
        leading: AdminBackButton(
          fallbackRoute: RoutePaths.adminCourseDetailPath(widget.courseId),
        ),
      ),
      body: Stack(
        children: [
          courseAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) =>
                Center(child: Text(tr('admin.courses_detail_failed'))),
            data: (adminCourse) {
              final adminSection = adminCourse.sections
                  .where((s) => s.id == widget.sectionId)
                  .firstOrNull;
              if (adminSection == null) {
                return Center(
                  child: Text(tr('admin.courses_section_not_found')),
                );
              }

              final adminModule = widget.isNew
                  ? adminSection.modules
                        .where(
                          (m) =>
                              _persistedModuleId != null &&
                              m.id == _persistedModuleId,
                        )
                        .firstOrNull
                  : adminSection.modules
                        .where((m) => m.id == widget.moduleId)
                        .firstOrNull;
              if (!widget.isNew && adminModule == null) {
                return Center(
                  child: Text(tr('admin.courses_module_not_found')),
                );
              }

              final showPreview =
                  !isEditing &&
                  (adminModule != null || editState.isDirty(_entityKey));

              final previewModule = adminModule == null
                  ? null
                  : _previewModule(adminModule, draft, editState);

              final controls = AdminEntityEditControls(
                entityKey: _entityKey,
                editState: editState,
                isSaving: _isSaving,
                onEdit: () => editNotifier.startEditing(_entityKey),
                onFinish: () {
                  finishEditor<ModuleFormResult>(
                    buildResult: () => _editorKey.currentState?.buildResult(),
                    onSuccess: (result) {
                      editNotifier.finishEditing(_entityKey, result);
                      setState(() {});
                    },
                    showError: (message) =>
                        _showSnack(message, AppColors.error),
                  );
                },
                onSave: () async {
                  final pending =
                      editState.draftFor(_entityKey) as ModuleFormResult?;
                  if (pending == null) {
                    _showSnack(
                      tr('admin.courses_form_invalid'),
                      AppColors.error,
                    );
                    return;
                  }
                  final saved = await actions.saveModule(
                    course: adminCourse,
                    section: adminSection,
                    module: adminModule,
                    result: pending,
                    orderIndex:
                        adminModule?.orderIndex ??
                        adminSection.modules.length + 1,
                    pendingAsset: _pendingAsset,
                    onSavingChanged: (v) => setState(() => _isSaving = v),
                    onSaveProgress: (progress) =>
                        setState(() => _saveProgress = progress),
                    onModuleCreated: (id) =>
                        setState(() => _persistedModuleId = id),
                    showSnack: _showSnack,
                  );
                  if (!saved) return;
                  if (!context.mounted) return;
                  editNotifier.clearEntity(_entityKey);
                  setState(() {
                    _pendingAsset = null;
                    _saveProgress = null;
                  });
                  if (widget.isNew) {
                    context.go(
                      RoutePaths.adminCourseDetailPath(widget.courseId),
                    );
                  }
                },
                onCancel: () {
                  editNotifier.clearEntity(_entityKey);
                  setState(() => _pendingAsset = null);
                  if (widget.isNew) {
                    editNotifier.startEditing(_entityKey);
                  }
                },
              );

              Future<void> confirmDeleteModule() async {
                if (adminModule == null) return;
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(tr('admin.courses_delete_module_title')),
                    content: Text(
                      tr(
                        'admin.courses_delete_module_message',
                        namedArgs: {'title': adminModule.title},
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: Text(tr('admin.cancel')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.error,
                        ),
                        child: Text(tr('common.delete')),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;

                editNotifier.clearEntity(_entityKey);
                final deleted = await actions.deleteModule(
                  course: adminCourse,
                  section: adminSection,
                  module: adminModule,
                  onSavingChanged: (v) => setState(() => _isSaving = v),
                  showSnack: _showSnack,
                );
                if (!deleted || !context.mounted) return;
                context.go(RoutePaths.adminCourseDetailPath(widget.courseId));
              }

              Future<void> confirmDeleteAsset() async {
                if (adminModule == null) return;
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(tr('admin.courses_delete_asset_title')),
                    content: Text(tr('admin.courses_delete_asset_message')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: Text(tr('admin.cancel')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: Text(tr('admin.courses_delete_asset_confirm')),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !mounted) return;
                await actions.deleteModuleAsset(
                  course: adminCourse,
                  section: adminSection,
                  module: adminModule,
                  onSavingChanged: (v) => setState(() => _isSaving = v),
                  showSnack: _showSnack,
                );
              }

              return DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.background,
                      AppColors.surfaceTint,
                      AppColors.backgroundWarm,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          context.pageHorizontalPadding,
                          8,
                          context.pageHorizontalPadding,
                          0,
                        ),
                        child: Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              if (adminModule != null && !isEditing)
                                TextButton.icon(
                                  onPressed: _isSaving
                                      ? null
                                      : confirmDeleteModule,
                                  icon: Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: _isSaving
                                        ? AppColors.textSecondary
                                        : AppColors.error,
                                  ),
                                  label: Text(tr('common.delete')),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              controls,
                            ],
                          ),
                        ),
                      ),
                      if (showPreview) ...[
                        if (previewModule != null && _pendingAsset == null) ...[
                          _ModuleHeader(
                            module: previewModule,
                            sectionTitle: adminSection.title,
                          ),
                          AdminModuleLivePreview(
                            courseId: widget.courseId,
                            module: AdminCourseMapper.toModule(previewModule),
                          ),
                        ] else if (draft != null)
                          AdminModuleDraftPreview(
                            draft: draft,
                            sectionTitle: adminSection.title,
                            pendingAssetFilename: _pendingAsset?.filename,
                            existingModule: previewModule,
                          ),
                        const SizedBox(height: 16),
                      ] else if (isEditing) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: ModuleContentEditor(
                            key: _editorKey,
                            module: adminModule,
                            initialDraft: draft,
                            pendingAssetFilename: _pendingAsset?.filename,
                            isUploading: _saveProgress != null,
                            uploadProgress: _saveProgress?.value,
                            onTypeChanged: (_) =>
                                setState(() => _pendingAsset = null),
                            onUpload: () => _pickPendingAsset(actions),
                            onClearPendingAsset: _pendingAsset == null
                                ? null
                                : () => setState(() => _pendingAsset = null),
                            onDeleteAsset: adminModule == null
                                ? null
                                : confirmDeleteAsset,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
          if (_saveProgress != null)
            AdminModuleSaveProgressOverlay(progress: _saveProgress!),
        ],
      ),
    );
  }
}

class _ModuleHeader extends StatelessWidget {
  const _ModuleHeader({required this.module, required this.sectionTitle});

  final AdminModuleModel module;
  final String sectionTitle;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 380;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
        vertical: compact ? 16 : 22,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryDeep, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ProgressPill(label: module.type, icon: Icons.layers_rounded),
              ProgressPill(
                label: sectionTitle,
                icon: Icons.auto_stories_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            module.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
