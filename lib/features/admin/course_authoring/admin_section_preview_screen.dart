import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';
import 'admin_course_actions.dart';
import 'admin_edit_state.dart';
import 'admin_entity_edit_controls.dart';
import 'admin_finish_helper.dart';
import 'editors/section_metadata_editor.dart';
import 'models/admin_form_results.dart';

/// Create-section flow only (`sections/new`). Existing sections edit inline on course page.
class AdminSectionPreviewScreen extends ConsumerStatefulWidget {
  const AdminSectionPreviewScreen({
    super.key,
    required this.courseId,
    required this.sectionId,
  });

  final String courseId;
  final String sectionId;

  bool get isNew => sectionId == 'new';

  @override
  ConsumerState<AdminSectionPreviewScreen> createState() =>
      _AdminSectionPreviewScreenState();
}

class _AdminSectionPreviewScreenState
    extends ConsumerState<AdminSectionPreviewScreen> {
  bool _isSaving = false;
  final _editorKey = GlobalKey<SectionMetadataEditorState>();

  String get _entityKey => 'section:new';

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

  @override
  Widget build(BuildContext context) {
    if (!widget.isNew) {
      return const SizedBox.shrink();
    }

    final courseAsync = ref.watch(adminCourseDetailProvider(widget.courseId));
    final editState = ref.watch(adminCourseEditProvider(widget.courseId));
    final editNotifier = ref.read(
      adminCourseEditProvider(widget.courseId).notifier,
    );
    final actions = ref.read(adminCourseActionsProvider);
    final draft = editState.draftFor(_entityKey) as SectionFormResult?;

    final effectiveEditState = AdminCourseEditState(
      entities: {
        _entityKey: AdminEditEntityState(
          phase: editState.isEditing(_entityKey)
              ? AdminEditPhase.editing
              : editState.isDirty(_entityKey)
              ? AdminEditPhase.dirty
              : AdminEditPhase.editing,
          draft: draft,
        ),
      },
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.courses_add_section')),
        backgroundColor: AppColors.background,
        leading: AdminBackButton(
          fallbackRoute: RoutePaths.adminCourseDetailPath(widget.courseId),
        ),
      ),
      body: courseAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(tr('admin.courses_detail_failed'))),
        data: (adminCourse) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: AdminEntityEditControls(
                  entityKey: _entityKey,
                  editState: effectiveEditState,
                  isSaving: _isSaving,
                  onEdit: () => editNotifier.startEditing(_entityKey),
                  onFinish: () {
                    finishEditor<SectionFormResult>(
                      buildResult: () => _editorKey.currentState?.buildResult(),
                      onSuccess: (result) =>
                          editNotifier.finishEditing(_entityKey, result),
                      showError: (message) =>
                          _showSnack(message, AppColors.error),
                    );
                  },
                  onSave: () async {
                    final pending =
                        editState.draftFor(_entityKey) as SectionFormResult?;
                    if (pending == null) return;
                    await actions.saveSection(
                      course: adminCourse,
                      section: null,
                      result: pending,
                      orderIndex: adminCourse.sections.length + 1,
                      onSavingChanged: (v) => setState(() => _isSaving = v),
                      showSnack: _showSnack,
                    );
                    editNotifier.clearEntity(_entityKey);
                    if (!context.mounted) return;
                    context.go(
                      RoutePaths.adminCourseDetailPath(widget.courseId),
                    );
                  },
                  onCancel: () {
                    editNotifier.clearEntity(_entityKey);
                    context.pop();
                  },
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  child: SectionMetadataEditor(
                    key: _editorKey,
                    section: null,
                    initialDraft: draft,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
