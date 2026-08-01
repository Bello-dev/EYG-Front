import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../widgets/admin_back_button.dart';
import '../../../core/theme/app_colors.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import '../../trainning/model/training_models.dart';
import '../../trainning/ui/course_structure_body.dart';
import '../../trainning/ui/training_hero.dart';
import 'admin_course_actions.dart';
import 'admin_course_mapper.dart';
import 'admin_edit_state.dart';
import 'admin_entity_edit_controls.dart';
import 'admin_finish_helper.dart';
import 'editors/course_metadata_editor.dart';
import 'editors/section_metadata_editor.dart';
import 'models/admin_form_results.dart';
import 'widgets/admin_publish_bar.dart';

class AdminCoursePreviewScreen extends ConsumerStatefulWidget {
  const AdminCoursePreviewScreen({
    super.key,
    required this.courseId,
    this.startInEditMode = false,
  });

  final String courseId;
  final bool startInEditMode;

  @override
  ConsumerState<AdminCoursePreviewScreen> createState() =>
      _AdminCoursePreviewScreenState();
}

class _AdminCoursePreviewScreenState
    extends ConsumerState<AdminCoursePreviewScreen> {
  bool _isSaving = false;
  final _courseEditorKey = GlobalKey<CourseMetadataEditorState>();
  final _sectionEditorKeys = <String, GlobalKey<SectionMetadataEditorState>>{};

  GlobalKey<SectionMetadataEditorState> _sectionEditorKey(String sectionId) =>
      _sectionEditorKeys.putIfAbsent(
        sectionId,
        GlobalKey<SectionMetadataEditorState>.new,
      );

  @override
  void initState() {
    super.initState();
    if (widget.startInEditMode) {
      Future.microtask(() {
        ref
            .read(adminCourseEditProvider(widget.courseId).notifier)
            .startEditing(adminCourseEntityKey);
      });
    }
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  CourseModel _previewCourse(
    CourseModel base,
    CourseFormResult? courseDraft,
    bool courseDirty,
    AdminCourseModel adminCourse,
    AdminCourseEditState editState,
  ) {
    var course = base;
    if (courseDirty && courseDraft != null) {
      course = CourseModel(
        id: base.id,
        title: courseDraft.title,
        description: courseDraft.description.isEmpty
            ? null
            : courseDraft.description,
        minGlobalProgress: courseDraft.minGlobalProgress,
        minPassScore: courseDraft.minPassScore,
        rewardGerms: courseDraft.rewardGerms,
        isCertificationCourse: courseDraft.isCertificationCourse,
        isPublished: base.isPublished,
        sectionCount: base.sectionCount,
        moduleCount: base.moduleCount,
        sections: base.sections,
        createdAt: base.createdAt,
      );
    }

    final sections = course.sections.map((section) {
      final key = adminSectionEntityKey(section.id);
      final draft = editState.draftFor(key) as SectionFormResult?;
      if (!editState.isDirty(key) || draft == null) return section;
      return SectionModel(
        id: section.id,
        title: draft.title,
        description: draft.description.isEmpty ? null : draft.description,
        orderIndex: section.orderIndex,
        modules: section.modules,
        quiz: section.quiz,
      );
    }).toList();

    return CourseModel(
      id: course.id,
      title: course.title,
      description: course.description,
      minGlobalProgress: course.minGlobalProgress,
      minPassScore: course.minPassScore,
      rewardGerms: course.rewardGerms,
      isCertificationCourse: course.isCertificationCourse,
      isPublished: course.isPublished,
      sectionCount: course.sectionCount,
      moduleCount: course.moduleCount,
      sections: sections,
      createdAt: course.createdAt,
    );
  }

  AdminSectionModel? _adminSection(AdminCourseModel course, String sectionId) =>
      course.sections.where((s) => s.id == sectionId).firstOrNull;

  Widget _courseHeroSlot({
    required AdminCourseModel adminCourse,
    required CourseModel previewCourse,
    required AdminCourseEditState editState,
    required AdminCourseEditNotifier editNotifier,
    required AdminCourseActions actions,
  }) {
    const entityKey = adminCourseEntityKey;
    final isEditing = editState.isEditing(entityKey);
    final draft = editState.draftFor(entityKey) as CourseFormResult?;

    final controls = AdminEntityEditControls(
      entityKey: entityKey,
      editState: editState,
      isSaving: _isSaving,
      compact: true,
      onEdit: () => editNotifier.startEditing(entityKey),
      onFinish: () {
        finishEditor<CourseFormResult>(
          buildResult: () => _courseEditorKey.currentState?.buildResult(),
          onSuccess: (result) => editNotifier.finishEditing(entityKey, result),
          showError: (message) => _showSnack(message, AppColors.error),
        );
      },
      onSave: () async {
        final pending = editState.draftFor(entityKey) as CourseFormResult?;
        if (pending == null) return;
        await actions.saveCourse(
          existing: adminCourse,
          result: pending,
          onSavingChanged: (v) => setState(() => _isSaving = v),
          showSnack: _showSnack,
        );
        editNotifier.clearEntity(entityKey);
      },
      onCancel: () => editNotifier.clearEntity(entityKey),
    );

    if (isEditing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(alignment: Alignment.centerRight, child: controls),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: CourseMetadataEditor(
              key: _courseEditorKey,
              course: adminCourse,
              initialDraft: draft,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Align(alignment: Alignment.centerRight, child: controls),
        ),
        TrainingHero(
          course: previewCourse,
          adminMode: true,
          globalProgressPercent: 0,
          sectionQuizzesPassedCount: 0,
          sectionQuizzesTotal: previewCourse.sections
              .where((s) => s.quiz != null)
              .length,
          finalUnlocked: true,
        ),
      ],
    );
  }

  Widget? _sectionBodyEditor({
    required AdminCourseModel adminCourse,
    required SectionModel section,
    required AdminCourseEditState editState,
  }) {
    final entityKey = adminSectionEntityKey(section.id);
    if (!editState.isEditing(entityKey)) return null;

    final adminSection = _adminSection(adminCourse, section.id);
    final draft = editState.draftFor(entityKey) as SectionFormResult?;

    return SectionMetadataEditor(
      key: _sectionEditorKey(section.id),
      section: adminSection,
      initialDraft: draft,
    );
  }

  Widget? _sectionHeader({
    required AdminCourseModel adminCourse,
    required SectionModel section,
    required AdminCourseEditState editState,
    required AdminCourseEditNotifier editNotifier,
    required AdminCourseActions actions,
  }) {
    final entityKey = adminSectionEntityKey(section.id);
    final isEditing = editState.isEditing(entityKey);

    final controls = AdminEntityEditControls(
      entityKey: entityKey,
      editState: editState,
      isSaving: _isSaving,
      compact: true,
      onEdit: () => editNotifier.startEditing(entityKey),
      onFinish: () {
        finishEditor<SectionFormResult>(
          buildResult: () =>
              _sectionEditorKey(section.id).currentState?.buildResult(),
          onSuccess: (result) => editNotifier.finishEditing(entityKey, result),
          showError: (message) => _showSnack(message, AppColors.error),
        );
      },
      onSave: () async {
        final pending = editState.draftFor(entityKey) as SectionFormResult?;
        final adminSection = _adminSection(adminCourse, section.id);
        if (pending == null || adminSection == null) return;
        await actions.saveSection(
          course: adminCourse,
          section: adminSection,
          result: pending,
          orderIndex: adminSection.orderIndex,
          onSavingChanged: (v) => setState(() => _isSaving = v),
          showSnack: _showSnack,
        );
        editNotifier.clearEntity(entityKey);
      },
      onCancel: () => editNotifier.clearEntity(entityKey),
    );

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 4,
      children: [
        if (!isEditing)
          TextButton.icon(
            onPressed: _isSaving
                ? null
                : () => _confirmDeleteSection(
                    adminCourse: adminCourse,
                    section: section,
                    editNotifier: editNotifier,
                    actions: actions,
                  ),
            icon: Icon(
              Icons.delete_outline,
              size: 18,
              color: _isSaving ? AppColors.textSecondary : AppColors.error,
            ),
            label: Text(tr('common.delete')),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              visualDensity: VisualDensity.compact,
            ),
          ),
        controls,
      ],
    );
  }

  Future<void> _confirmDeleteSection({
    required AdminCourseModel adminCourse,
    required SectionModel section,
    required AdminCourseEditNotifier editNotifier,
    required AdminCourseActions actions,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('admin.courses_delete_section_title')),
        content: Text(
          tr(
            'admin.courses_delete_section_message',
            namedArgs: {'title': section.title},
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr('admin.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(tr('common.delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final adminSection = _adminSection(adminCourse, section.id);
    if (adminSection == null) return;

    editNotifier.clearEntity(adminSectionEntityKey(section.id));
    await actions.deleteSection(
      course: adminCourse,
      section: adminSection,
      onSavingChanged: (v) => setState(() => _isSaving = v),
      showSnack: _showSnack,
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: courseAsync.maybeWhen(
          data: (c) => Text(c.title),
          orElse: () => Text(tr('training.course_fallback')),
        ),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(fallbackRoute: RoutePaths.adminCourses),
      ),
      body: courseAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(tr('admin.courses_detail_failed'))),
        data: (adminCourse) {
          final baseCourse = AdminCourseMapper.toCourse(adminCourse);
          const courseKey = adminCourseEntityKey;
          final courseDraft =
              editState.draftFor(courseKey) as CourseFormResult?;
          final previewCourse = _previewCourse(
            baseCourse,
            courseDraft,
            editState.isDirty(courseKey),
            adminCourse,
            editState,
          );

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
            child: RefreshIndicator(
              onRefresh: () => actions.refreshCourse(widget.courseId),
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  CourseStructureBody(
                    course: previewCourse,
                    adminMode: true,
                    courseHeroSlot: _courseHeroSlot(
                      adminCourse: adminCourse,
                      previewCourse: previewCourse,
                      editState: editState,
                      editNotifier: editNotifier,
                      actions: actions,
                    ),
                    sectionHeaderBuilder: (section) => _sectionHeader(
                      adminCourse: adminCourse,
                      section: section,
                      editState: editState,
                      editNotifier: editNotifier,
                      actions: actions,
                    ),
                    sectionBodyEditorBuilder: (section) => _sectionBodyEditor(
                      adminCourse: adminCourse,
                      section: section,
                      editState: editState,
                    ),
                    onModuleTap: (_, section, module) {
                      context.push(
                        RoutePaths.adminCourseModulePath(
                          widget.courseId,
                          module.id,
                          sectionId: section.id,
                        ),
                      );
                    },
                    onQuizTap: (_, section) {
                      context.push(
                        RoutePaths.adminCourseQuizPath(
                          widget.courseId,
                          sectionId: section.id,
                        ),
                      );
                    },
                    onAddModuleTap: (_, section) {
                      context.push(
                        RoutePaths.adminCourseModulePath(
                          widget.courseId,
                          'new',
                          sectionId: section.id,
                        ),
                      );
                    },
                    onAddSectionTap: () {
                      context.push(
                        RoutePaths.adminCourseSectionPath(
                          widget.courseId,
                          'new',
                        ),
                      );
                    },
                    onFinalQuizTap: () {
                      context.push(
                        RoutePaths.adminCourseFinalQuizPath(widget.courseId),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: courseAsync.maybeWhen(
        data: (adminCourse) => AdminPublishBar(
          course: adminCourse,
          isSaving: _isSaving,
          onValidate: () => actions.validateCourse(
            course: adminCourse,
            onSavingChanged: (v) => setState(() => _isSaving = v),
            showSnack: _showSnack,
          ),
          onPublish: () => actions.publishCourse(
            context: context,
            course: adminCourse,
            onSavingChanged: (v) => setState(() => _isSaving = v),
            showSnack: _showSnack,
          ),
          onUnpublish: () => actions.unpublishCourse(
            context: context,
            course: adminCourse,
            onSavingChanged: (v) => setState(() => _isSaving = v),
            showSnack: _showSnack,
          ),
        ),
        orElse: () => null,
      ),
    );
  }
}
