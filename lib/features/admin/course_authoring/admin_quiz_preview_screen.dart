import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../widgets/admin_back_button.dart';
import '../../../core/theme/app_colors.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import 'admin_course_actions.dart';
import 'admin_edit_state.dart';
import 'admin_entity_edit_controls.dart';
import 'admin_finish_helper.dart';
import 'editors/quiz_editor.dart';
import 'models/admin_form_results.dart';
import 'widgets/admin_quiz_preview_body.dart';

class AdminQuizPreviewScreen extends ConsumerStatefulWidget {
  const AdminQuizPreviewScreen({
    super.key,
    required this.courseId,
    this.sectionId,
    this.isFinal = false,
  });

  final String courseId;
  final String? sectionId;
  final bool isFinal;

  @override
  ConsumerState<AdminQuizPreviewScreen> createState() =>
      _AdminQuizPreviewScreenState();
}

class _AdminQuizPreviewScreenState
    extends ConsumerState<AdminQuizPreviewScreen> {
  bool _isSaving = false;
  final _editorKey = GlobalKey<QuizEditorState>();

  String get _entityKey => widget.isFinal
      ? adminFinalQuizEntityKey
      : adminSectionQuizEntityKey(widget.sectionId!);

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  AdminQuizModel _quizFor(AdminCourseModel course) {
    if (widget.isFinal) return course.finalQuiz;
    final section = course.sections
        .where((s) => s.id == widget.sectionId)
        .firstOrNull;
    return section?.quiz ?? AdminQuizModel.fromJson(null);
  }

  AdminQuizModel _previewQuiz(
    AdminQuizModel base,
    AdminCourseEditState editState,
  ) {
    final draft = editState.draftFor(_entityKey) as QuizFormResult?;
    if (!editState.isDirty(_entityKey) || draft == null) return base;
    final questions = draft.questions
        .map(AdminQuizQuestionModel.fromJson)
        .toList();
    return AdminQuizModel(
      id: base.id,
      quizType: base.quizType,
      minPassScore: draft.minPassScore,
      questionCount: questions.length,
      questions: questions,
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
    final draft = editState.draftFor(_entityKey) as QuizFormResult?;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: courseAsync.maybeWhen(
          data: (course) {
            if (widget.isFinal) {
              return Text(tr('training.final_exam.title'));
            }
            final section = course.sections
                .where((s) => s.id == widget.sectionId)
                .firstOrNull;
            return Text(section?.title ?? tr('training.section_quiz_label'));
          },
          orElse: () => Text(tr('training.section_quiz_label')),
        ),
        backgroundColor: AppColors.background,
        leading: AdminBackButton(
          fallbackRoute: RoutePaths.adminCourseDetailPath(widget.courseId),
        ),
      ),
      body: courseAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(tr('admin.courses_detail_failed'))),
        data: (adminCourse) {
          final quiz = _previewQuiz(_quizFor(adminCourse), editState);
          final section = widget.isFinal
              ? null
              : adminCourse.sections
                    .where((s) => s.id == widget.sectionId)
                    .firstOrNull;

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
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.pageHorizontalPadding,
                    8,
                    context.pageHorizontalPadding,
                    0,
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: AdminEntityEditControls(
                      entityKey: _entityKey,
                      editState: editState,
                      isSaving: _isSaving,
                      onEdit: () => editNotifier.startEditing(_entityKey),
                      onFinish: () {
                        finishEditor<QuizFormResult>(
                          buildResult: () =>
                              _editorKey.currentState?.buildResult(),
                          onSuccess: (result) =>
                              editNotifier.finishEditing(_entityKey, result),
                          showError: (message) =>
                              _showSnack(message, AppColors.error),
                          emptyMessageKey: 'admin.courses_quiz_no_questions',
                        );
                      },
                      onSave: () async {
                        final pending =
                            editState.draftFor(_entityKey) as QuizFormResult?;
                        if (pending == null) return;
                        if (widget.isFinal) {
                          await actions.saveFinalQuiz(
                            course: adminCourse,
                            result: pending,
                            onSavingChanged: (v) =>
                                setState(() => _isSaving = v),
                            showSnack: _showSnack,
                          );
                        } else if (section != null) {
                          await actions.saveSectionQuiz(
                            course: adminCourse,
                            section: section,
                            result: pending,
                            onSavingChanged: (v) =>
                                setState(() => _isSaving = v),
                            showSnack: _showSnack,
                          );
                        }
                        editNotifier.clearEntity(_entityKey);
                      },
                      onCancel: () => editNotifier.clearEntity(_entityKey),
                    ),
                  ),
                ),
                Expanded(
                  child: isEditing
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: QuizEditor(
                            key: _editorKey,
                            quiz: _quizFor(adminCourse),
                            initialDraft: draft,
                            isFinalQuiz: widget.isFinal,
                          ),
                        )
                      : AdminQuizPreviewBody(
                          quiz: quiz,
                          title: widget.isFinal
                              ? tr('training.final_exam.title')
                              : section?.title,
                          showQuestionDuration: widget.isFinal,
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
