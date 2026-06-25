library;

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';

const _moduleTypes = ['TEXT_ARTICLE', 'VIDEO_MP4', 'PDF_DOC', 'AUDIO_MP3'];

class AdminCoursesView extends ConsumerStatefulWidget {
  const AdminCoursesView({
    super.key,
    this.initialCourseId,
    this.startCreate = false,
  });

  final String? initialCourseId;
  final bool startCreate;

  @override
  ConsumerState<AdminCoursesView> createState() => _AdminCoursesViewState();
}

class _AdminCoursesViewState extends ConsumerState<AdminCoursesView> {
  final _searchController = TextEditingController();
  String? _statusFilter;
  String? _selectedCourseId;
  bool _isSaving = false;
  String? _uploadingModuleId;
  double? _uploadProgress;

  AdminCoursesQuery get _query =>
      (search: _searchController.text.trim(), status: _statusFilter);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _selectedCourseId = widget.initialCourseId;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.startCreate || widget.initialCourseId != null) {
      return _AdminCourseEditorScreen(
        initialCourseId: widget.initialCourseId,
        startCreate: widget.startCreate,
        onOpenCourseDialog: _showCourseDialog,
        onDeleteCourse: _deleteCourse,
        onEditSection: _showSectionDialog,
        onDeleteSection: _deleteSection,
        onEditModule: _showModuleDialog,
        onUploadModule: _uploadModuleAsset,
        onDeleteModule: _deleteModule,
        onEditSectionQuiz: _showSectionQuizDialog,
        onDeleteSectionQuiz: _deleteSectionQuiz,
        onEditFinalQuiz: _showFinalQuizDialog,
        onDeleteFinalQuiz: _deleteFinalQuiz,
        onValidate: _validateCourse,
        onPublish: _publishCourse,
        onUnpublish: _unpublishCourse,
      );
    }

    final coursesAsync = ref.watch(adminCoursesProvider(_query));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.courses_title')),
        backgroundColor: AppColors.background,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSaving
            ? null
            : () => context.push('${RoutePaths.adminCourseEditor}?new=1'),
        icon: const Icon(Icons.add),
        label: Text(tr('admin.courses_create')),
      ),
      body: DecoratedBox(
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
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CoursesHeader(onCreate: _showNewCourseDialog),
                const SizedBox(height: 16),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.pageHorizontalPadding,
                  ),
                  child: _CourseFilters(
                    searchController: _searchController,
                    statusFilter: _statusFilter,
                    onSearchChanged: (_) => setState(() {}),
                    onStatusChanged: (value) =>
                        setState(() => _statusFilter = value),
                  ),
                ),
                const SizedBox(height: 16),
                coursesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => _InlineError(
                    message: tr('admin.courses_load_failed'),
                    onRetry: () => ref.invalidate(adminCoursesProvider(_query)),
                  ),
                  data: (courses) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (courses.isEmpty)
                        _EmptyCourses(onCreate: _showNewCourseDialog)
                      else
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.pageHorizontalPadding,
                          ),
                          child: ResponsiveWrapGrid(
                            minItemWidth: 240,
                            maxColumns: 2,
                            children: [
                              for (final course in courses)
                                _CourseSummaryCard(
                                  course: course,
                                  selected: false,
                                  onTap: () => context.push(
                                    '${RoutePaths.adminCourseEditor}?courseId=${course.id}',
                                  ),
                                  onEdit: () => context.push(
                                    '${RoutePaths.adminCourseEditor}?courseId=${course.id}',
                                  ),
                                  onDelete: () => _deleteCourse(course),
                                ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 92),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(adminCoursesProvider(_query));
    if (_selectedCourseId != null) {
      ref.invalidate(adminCourseDetailProvider(_selectedCourseId!));
    }
    await ref.read(adminCoursesProvider(_query).future);
  }

  Future<void> _runAction(Future<void> Function() action) async {
    setState(() => _isSaving = true);
    try {
      await action();
      if (!mounted) return;
      _showSnack(tr('admin.courses_action_success'), AppColors.success);
      await _refresh();
    } on DioException catch (error) {
      if (!mounted) return;
      final message = _errorMessage(error);
      _showSnack(message, AppColors.error);
    } catch (_) {
      if (!mounted) return;
      _showSnack(tr('admin.courses_action_failed'), AppColors.error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _errorMessage(DioException error) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final issues = data['issues'] as List<dynamic>?;
      if (issues != null && issues.isNotEmpty) {
        final first = issues.first;
        if (first is Map<String, dynamic>) {
          return first['message']?.toString() ??
              tr('admin.courses_action_failed');
        }
      }
      return data['detail']?.toString() ?? tr('admin.courses_action_failed');
    }
    return tr('admin.courses_action_failed');
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: color,
        ),
      );
  }

  Future<void> _showNewCourseDialog() => _showCourseDialog();

  Future<bool> _confirm(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('common.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('common.confirm')),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _showCourseDialog({AdminCourseModel? course}) async {
    final result = await showDialog<_CourseFormResult>(
      context: context,
      builder: (context) => _CourseDialog(course: course),
    );
    if (result == null) return;

    await _runAction(() async {
      final repository = ref.read(adminRepositoryProvider);
      final saved = course == null
          ? await repository.createAdminCourse(
              title: result.title,
              description: result.description,
              minGlobalProgress: result.minGlobalProgress,
              minPassScore: result.minPassScore,
              rewardGerms: result.rewardGerms,
              isCertificationCourse: result.isCertificationCourse,
              requiredForMentorCertification:
                  result.requiredForMentorCertification,
            )
          : await repository.updateAdminCourse(
              course.id,
              title: result.title,
              description: result.description,
              minGlobalProgress: result.minGlobalProgress,
              minPassScore: result.minPassScore,
              rewardGerms: result.rewardGerms,
              isCertificationCourse: result.isCertificationCourse,
              requiredForMentorCertification:
                  result.requiredForMentorCertification,
            );
      _selectedCourseId = saved.id;
    });
  }

  Future<void> _deleteCourse(AdminCourseModel course) async {
    final confirmed = await _confirm(
      tr('admin.courses_delete_title'),
      tr('admin.courses_delete_message', namedArgs: {'title': course.title}),
    );
    if (!confirmed) return;
    await _runAction(() async {
      await ref.read(adminRepositoryProvider).deleteAdminCourse(course.id);
      if (_selectedCourseId == course.id) _selectedCourseId = null;
    });
  }

  Future<void> _showSectionDialog({
    required AdminCourseModel course,
    AdminSectionModel? section,
  }) async {
    final result = await showDialog<_SectionFormResult>(
      context: context,
      builder: (context) => _SectionDialog(section: section),
    );
    if (result == null) return;

    await _runAction(() async {
      final repository = ref.read(adminRepositoryProvider);
      if (section == null) {
        await repository.createAdminSection(
          courseId: course.id,
          title: result.title,
          description: result.description,
          orderIndex: course.sections.length + 1,
        );
      } else {
        await repository.updateAdminSection(
          courseId: course.id,
          sectionId: section.id,
          title: result.title,
          description: result.description,
          orderIndex: section.orderIndex,
        );
      }
    });
  }

  Future<void> _deleteSection({
    required AdminCourseModel course,
    required AdminSectionModel section,
  }) async {
    final confirmed = await _confirm(
      tr('admin.courses_delete_section_title'),
      tr(
        'admin.courses_delete_section_message',
        namedArgs: {'title': section.title},
      ),
    );
    if (!confirmed) return;
    await _runAction(
      () => ref
          .read(adminRepositoryProvider)
          .deleteAdminSection(courseId: course.id, sectionId: section.id),
    );
  }

  Future<void> _showModuleDialog({
    required AdminCourseModel course,
    required AdminSectionModel section,
    AdminModuleModel? module,
  }) async {
    final result = await showDialog<_ModuleFormResult>(
      context: context,
      builder: (context) => _ModuleDialog(module: module),
    );
    if (result == null) return;

    await _runAction(() async {
      final repository = ref.read(adminRepositoryProvider);
      if (module == null) {
        await repository.createAdminModule(
          courseId: course.id,
          sectionId: section.id,
          title: result.title,
          type: result.type,
          textContent: result.textContent,
          orderIndex: section.modules.length + 1,
          durationMinutes: result.durationMinutes,
        );
      } else {
        await repository.updateAdminModule(
          courseId: course.id,
          sectionId: section.id,
          moduleId: module.id,
          title: result.title,
          type: result.type,
          textContent: result.textContent,
          orderIndex: module.orderIndex,
          durationMinutes: result.durationMinutes,
        );
      }
    });
  }

  Future<void> _uploadModuleAsset({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required AdminModuleModel module,
  }) async {
    final pickerResult = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _allowedExtensionsForModule(module.type),
      withData: true,
      withReadStream: true,
    );
    if (pickerResult == null || pickerResult.files.isEmpty) return;

    final file = pickerResult.files.single;
    final bytes = file.bytes;
    final stream =
        file.readStream ??
        (bytes == null ? null : Stream<List<int>>.value(bytes));
    if (stream == null || file.size <= 0) {
      _showSnack(tr('admin.courses_asset_pick_failed'), AppColors.error);
      return;
    }

    final mimeType = _mimeTypeForModuleFile(module.type, file.name);
    setState(() {
      _isSaving = true;
      _uploadingModuleId = module.id;
      _uploadProgress = 0;
    });

    try {
      await ref
          .read(adminRepositoryProvider)
          .uploadAdminModuleAsset(
            courseId: course.id,
            moduleId: module.id,
            filename: file.name,
            mimeType: mimeType,
            fileSize: file.size,
            fileStream: stream,
            onSendProgress: (sent, total) {
              if (!mounted || total <= 0) return;
              setState(() => _uploadProgress = sent / total);
            },
          );
      if (!mounted) return;
      _showSnack(tr('admin.courses_asset_uploaded'), AppColors.success);
      ref
        ..invalidate(adminCourseDetailProvider(course.id))
        ..invalidate(adminCoursesProvider(_query));
      await ref.read(adminCourseDetailProvider(course.id).future);
    } on DioException catch (error) {
      if (!mounted) return;
      _showSnack(_errorMessage(error), AppColors.error);
    } catch (_) {
      if (!mounted) return;
      _showSnack(tr('admin.courses_asset_upload_failed'), AppColors.error);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _uploadingModuleId = null;
          _uploadProgress = null;
        });
      }
    }
  }

  Future<void> _deleteModule({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required AdminModuleModel module,
  }) async {
    final confirmed = await _confirm(
      tr('admin.courses_delete_module_title'),
      tr(
        'admin.courses_delete_module_message',
        namedArgs: {'title': module.title},
      ),
    );
    if (!confirmed) return;
    await _runAction(
      () => ref
          .read(adminRepositoryProvider)
          .deleteAdminModule(
            courseId: course.id,
            sectionId: section.id,
            moduleId: module.id,
          ),
    );
  }

  Future<void> _showSectionQuizDialog({
    required AdminCourseModel course,
    required AdminSectionModel section,
  }) async {
    final result = await showDialog<_QuizFormResult>(
      context: context,
      builder: (context) => _QuizDialog(quiz: section.quiz),
    );
    if (result == null) return;
    await _runAction(
      () => ref
          .read(adminRepositoryProvider)
          .saveAdminSectionQuiz(
            courseId: course.id,
            sectionId: section.id,
            minPassScore: result.minPassScore,
            questions: result.questions,
          ),
    );
  }

  Future<void> _deleteSectionQuiz({
    required AdminCourseModel course,
    required AdminSectionModel section,
  }) async {
    final confirmed = await _confirm(
      tr('admin.courses_delete_quiz_title'),
      tr('admin.courses_delete_quiz_message'),
    );
    if (!confirmed) return;
    await _runAction(
      () => ref
          .read(adminRepositoryProvider)
          .deleteAdminSectionQuiz(courseId: course.id, sectionId: section.id),
    );
  }

  Future<void> _showFinalQuizDialog(AdminCourseModel course) async {
    final result = await showDialog<_QuizFormResult>(
      context: context,
      builder: (context) => _QuizDialog(quiz: course.finalQuiz),
    );
    if (result == null) return;
    await _runAction(
      () => ref
          .read(adminRepositoryProvider)
          .saveAdminFinalQuiz(
            courseId: course.id,
            minPassScore: result.minPassScore,
            questions: result.questions,
          ),
    );
  }

  Future<void> _deleteFinalQuiz(AdminCourseModel course) async {
    final confirmed = await _confirm(
      tr('admin.courses_delete_quiz_title'),
      tr('admin.courses_delete_quiz_message'),
    );
    if (!confirmed) return;
    await _runAction(
      () => ref.read(adminRepositoryProvider).deleteAdminFinalQuiz(course.id),
    );
  }

  Future<void> _validateCourse(AdminCourseModel course) async {
    await _runAction(() async {
      final validation = await ref
          .read(adminRepositoryProvider)
          .validateAdminCourse(course.id);
      if (!mounted) return;
      final message = validation.canPublish
          ? tr('admin.courses_validation_ready')
          : validation.issues.firstOrNull?.message ??
                tr('admin.courses_validation_not_ready');
      _showSnack(
        message,
        validation.canPublish ? AppColors.success : AppColors.warning,
      );
    });
  }

  Future<void> _publishCourse(AdminCourseModel course) async {
    await _runAction(
      () => ref.read(adminRepositoryProvider).publishAdminCourse(course.id),
    );
  }

  Future<void> _unpublishCourse(AdminCourseModel course) async {
    await _runAction(
      () => ref.read(adminRepositoryProvider).unpublishAdminCourse(course.id),
    );
  }
}

class _CoursesHeader extends StatelessWidget {
  const _CoursesHeader({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.primary,
      border: Border.symmetric(
        horizontal: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('admin.courses_header_title'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr('admin.courses_header_subtitle'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.88),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onCreate,
          icon: const Icon(Icons.add),
          label: Text(tr('admin.courses_create')),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.primary,
          ),
        ),
      ],
    ),
  );
}

class _CourseFilters extends StatelessWidget {
  const _CourseFilters({
    required this.searchController,
    required this.statusFilter,
    required this.onSearchChanged,
    required this.onStatusChanged,
  });

  final TextEditingController searchController;
  final String? statusFilter;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onStatusChanged;

  @override
  Widget build(BuildContext context) => ResponsiveWrapGrid(
    minItemWidth: 180,
    maxColumns: 2,
    children: [
      TextField(
        controller: searchController,
        onChanged: onSearchChanged,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: tr('admin.courses_search_hint'),
          filled: true,
          fillColor: AppColors.surface,
        ),
      ),
      DropdownButtonFormField<String?>(
        initialValue: statusFilter,
        decoration: InputDecoration(
          labelText: tr('admin.courses_status'),
          filled: true,
          fillColor: AppColors.surface,
        ),
        items: [
          DropdownMenuItem<String?>(
            child: Text(tr('admin.courses_all_statuses')),
          ),
          DropdownMenuItem(
            value: 'draft',
            child: Text(tr('admin.courses_draft')),
          ),
          DropdownMenuItem(
            value: 'published',
            child: Text(tr('admin.courses_published')),
          ),
        ],
        onChanged: onStatusChanged,
      ),
    ],
  );
}

class _CourseSummaryCard extends StatelessWidget {
  const _CourseSummaryCard({
    required this.course,
    required this.selected,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final AdminCourseModel course;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.zero,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: selected ? AppColors.primaryLight : AppColors.surface,
        border: Border.symmetric(
          horizontal: BorderSide(
            color: selected ? AppColors.primary : AppColors.divider,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  course.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _StatusPill(course: course),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            course.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          ResponsiveMetaWrap(
            children: [
              _MiniPill(
                icon: Icons.view_list_outlined,
                label: tr(
                  'admin.courses_sections_count',
                  namedArgs: {'count': '${course.sectionCount}'},
                ),
              ),
              _MiniPill(
                icon: Icons.play_lesson_outlined,
                label: tr(
                  'admin.courses_modules_count',
                  namedArgs: {'count': '${course.moduleCount}'},
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ResponsiveWrapGrid(
            minItemWidth: 120,
            maxColumns: 2,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(tr('common.edit')),
              ),
              TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(tr('common.delete')),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _CourseBuilderPanel extends ConsumerWidget {
  const _CourseBuilderPanel({
    required this.courseId,
    required this.isSaving,
    required this.uploadingModuleId,
    required this.uploadProgress,
    required this.onEditCourse,
    required this.onAddSection,
    required this.onEditSection,
    required this.onDeleteSection,
    required this.onAddModule,
    required this.onEditModule,
    required this.onUploadModule,
    required this.onDeleteModule,
    required this.onEditSectionQuiz,
    required this.onDeleteSectionQuiz,
    required this.onEditFinalQuiz,
    required this.onDeleteFinalQuiz,
    required this.onValidate,
    required this.onPublish,
    required this.onUnpublish,
  });

  final String courseId;
  final bool isSaving;
  final String? uploadingModuleId;
  final double? uploadProgress;
  final void Function({AdminCourseModel? course}) onEditCourse;
  final void Function({
    required AdminCourseModel course,
    AdminSectionModel? section,
  })
  onAddSection;
  final void Function({
    required AdminCourseModel course,
    AdminSectionModel? section,
  })
  onEditSection;
  final void Function({
    required AdminCourseModel course,
    required AdminSectionModel section,
  })
  onDeleteSection;
  final void Function({
    required AdminCourseModel course,
    required AdminSectionModel section,
    AdminModuleModel? module,
  })
  onAddModule;
  final void Function({
    required AdminCourseModel course,
    required AdminSectionModel section,
    AdminModuleModel? module,
  })
  onEditModule;
  final void Function({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required AdminModuleModel module,
  })
  onUploadModule;
  final void Function({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required AdminModuleModel module,
  })
  onDeleteModule;
  final void Function({
    required AdminCourseModel course,
    required AdminSectionModel section,
  })
  onEditSectionQuiz;
  final void Function({
    required AdminCourseModel course,
    required AdminSectionModel section,
  })
  onDeleteSectionQuiz;
  final void Function(AdminCourseModel course) onEditFinalQuiz;
  final void Function(AdminCourseModel course) onDeleteFinalQuiz;
  final void Function(AdminCourseModel course) onValidate;
  final void Function(AdminCourseModel course) onPublish;
  final void Function(AdminCourseModel course) onUnpublish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courseAsync = ref.watch(adminCourseDetailProvider(courseId));

    return courseAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => _InlineError(
        message: tr('admin.courses_detail_failed'),
        onRetry: () => ref.invalidate(adminCourseDetailProvider(courseId)),
      ),
      data: (course) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BuilderToolbar(
            course: course,
            isSaving: isSaving,
            onEdit: () => onEditCourse(course: course),
            onValidate: () => onValidate(course),
            onPublish: () => onPublish(course),
            onUnpublish: () => onUnpublish(course),
          ),
          const SizedBox(height: 14),
          _ValidationPanel(validation: course.validation),
          const SizedBox(height: 14),
          for (final section in course.sections)
            _SectionBuilderCard(
              course: course,
              section: section,
              isSaving: isSaving,
              onEditSection: () =>
                  onEditSection(course: course, section: section),
              onDeleteSection: () =>
                  onDeleteSection(course: course, section: section),
              onAddModule: () => onAddModule(course: course, section: section),
              onEditModule: (module) => onEditModule(
                course: course,
                section: section,
                module: module,
              ),
              onUploadModule: (module) => onUploadModule(
                course: course,
                section: section,
                module: module,
              ),
              onDeleteModule: (module) => onDeleteModule(
                course: course,
                section: section,
                module: module,
              ),
              uploadingModuleId: uploadingModuleId,
              uploadProgress: uploadProgress,
              onEditQuiz: () =>
                  onEditSectionQuiz(course: course, section: section),
              onDeleteQuiz: () =>
                  onDeleteSectionQuiz(course: course, section: section),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: isSaving ? null : () => onAddSection(course: course),
            icon: const Icon(Icons.add),
            label: Text(tr('admin.courses_add_section')),
          ),
          const SizedBox(height: 14),
          _FinalQuizCard(
            course: course,
            isSaving: isSaving,
            onEdit: () => onEditFinalQuiz(course),
            onDelete: () => onDeleteFinalQuiz(course),
          ),
        ],
      ),
    );
  }
}

class _BuilderToolbar extends StatelessWidget {
  const _BuilderToolbar({
    required this.course,
    required this.isSaving,
    required this.onEdit,
    required this.onValidate,
    required this.onPublish,
    required this.onUnpublish,
  });

  final AdminCourseModel course;
  final bool isSaving;
  final VoidCallback onEdit;
  final VoidCallback onValidate;
  final VoidCallback onPublish;
  final VoidCallback onUnpublish;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.symmetric(
        horizontal: BorderSide(color: AppColors.divider),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                course.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            _StatusPill(course: course),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          course.description,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        ResponsiveWrapGrid(
          maxColumns: 4,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: isSaving ? null : onEdit,
              icon: const Icon(Icons.edit_outlined),
              label: Text(tr('common.edit')),
            ),
            OutlinedButton.icon(
              onPressed: isSaving ? null : onValidate,
              icon: const Icon(Icons.fact_check_outlined),
              label: Text(tr('admin.courses_validate')),
            ),
            FilledButton.icon(
              onPressed: isSaving ? null : onPublish,
              icon: const Icon(Icons.publish_outlined),
              label: Text(tr('admin.courses_publish')),
            ),
            TextButton.icon(
              onPressed: isSaving || !course.isPublished ? null : onUnpublish,
              icon: const Icon(Icons.visibility_off_outlined),
              label: Text(tr('admin.courses_unpublish')),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ValidationPanel extends StatelessWidget {
  const _ValidationPanel({required this.validation});

  final AdminCourseValidationModel validation;

  @override
  Widget build(BuildContext context) {
    final color = validation.canPublish ? AppColors.success : AppColors.warning;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.symmetric(
          horizontal: BorderSide(color: color.withValues(alpha: 0.3)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            validation.canPublish
                ? tr('admin.courses_ready')
                : tr('admin.courses_not_ready'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (validation.issues.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final issue in validation.issues.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  issue.message,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _SectionBuilderCard extends StatelessWidget {
  const _SectionBuilderCard({
    required this.course,
    required this.section,
    required this.isSaving,
    required this.onEditSection,
    required this.onDeleteSection,
    required this.onAddModule,
    required this.onEditModule,
    required this.onUploadModule,
    required this.onDeleteModule,
    required this.uploadingModuleId,
    required this.uploadProgress,
    required this.onEditQuiz,
    required this.onDeleteQuiz,
  });

  final AdminCourseModel course;
  final AdminSectionModel section;
  final bool isSaving;
  final VoidCallback onEditSection;
  final VoidCallback onDeleteSection;
  final VoidCallback onAddModule;
  final ValueChanged<AdminModuleModel> onEditModule;
  final ValueChanged<AdminModuleModel> onUploadModule;
  final ValueChanged<AdminModuleModel> onDeleteModule;
  final String? uploadingModuleId;
  final double? uploadProgress;
  final VoidCallback onEditQuiz;
  final VoidCallback onDeleteQuiz;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.symmetric(
        horizontal: BorderSide(color: AppColors.divider),
      ),
    ),
    child: ExpansionTile(
      initiallyExpanded: true,
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Text(
        section.title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w900,
        ),
      ),
      subtitle: Text(section.description),
      children: [
        ResponsiveWrapGrid(
          minItemWidth: 120,
          maxColumns: 3,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: isSaving ? null : onEditSection,
              icon: const Icon(Icons.edit_outlined),
              label: Text(tr('common.edit')),
            ),
            OutlinedButton.icon(
              onPressed: isSaving ? null : onAddModule,
              icon: const Icon(Icons.add),
              label: Text(tr('admin.courses_add_module')),
            ),
            TextButton.icon(
              onPressed: isSaving ? null : onDeleteSection,
              icon: const Icon(Icons.delete_outline),
              label: Text(tr('common.delete')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (section.modules.isEmpty)
          _SoftNotice(text: tr('admin.courses_no_modules'))
        else
          for (final module in section.modules)
            _ModuleRow(
              module: module,
              isSaving: isSaving,
              isUploading: uploadingModuleId == module.id,
              uploadProgress: uploadingModuleId == module.id
                  ? uploadProgress
                  : null,
              onEdit: () => onEditModule(module),
              onUpload: module.needsAsset ? () => onUploadModule(module) : null,
              onDelete: () => onDeleteModule(module),
            ),
        const SizedBox(height: 12),
        _QuizSummary(
          quiz: section.quiz,
          title: tr('admin.courses_section_quiz'),
          onEdit: isSaving ? null : onEditQuiz,
          onDelete: isSaving || !section.quiz.exists ? null : onDeleteQuiz,
        ),
      ],
    ),
  );
}

class _ModuleRow extends StatelessWidget {
  const _ModuleRow({
    required this.module,
    required this.isSaving,
    required this.isUploading,
    required this.uploadProgress,
    required this.onEdit,
    required this.onUpload,
    required this.onDelete,
  });

  final AdminModuleModel module;
  final bool isSaving;
  final bool isUploading;
  final double? uploadProgress;
  final VoidCallback onEdit;
  final VoidCallback? onUpload;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.surfaceVariant,
      border: Border.symmetric(
        horizontal: BorderSide(color: AppColors.divider),
      ),
    ),
    child: Column(
      children: [
        Row(
          children: [
            Icon(_moduleIcon(module.type), color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${_moduleTypeLabel(module.type)} · ${_assetStatusLabel(module)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (onUpload != null)
              IconButton(
                tooltip: tr('admin.courses_upload_asset'),
                onPressed: isSaving ? null : onUpload,
                icon: isUploading
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_outlined),
              ),
            IconButton(
              tooltip: tr('common.edit'),
              onPressed: isSaving ? null : onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: tr('common.delete'),
              onPressed: isSaving ? null : onDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        if (isUploading && uploadProgress != null) ...[
          const SizedBox(height: 8),
          LinearProgressIndicator(value: uploadProgress!.clamp(0, 1)),
        ],
      ],
    ),
  );
}

class _FinalQuizCard extends StatelessWidget {
  const _FinalQuizCard({
    required this.course,
    required this.isSaving,
    required this.onEdit,
    required this.onDelete,
  });

  final AdminCourseModel course;
  final bool isSaving;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.symmetric(
        horizontal: BorderSide(color: AppColors.divider),
      ),
    ),
    child: _QuizSummary(
      quiz: course.finalQuiz,
      title: tr('admin.courses_final_quiz'),
      onEdit: isSaving ? null : onEdit,
      onDelete: isSaving || !course.finalQuiz.exists ? null : onDelete,
    ),
  );
}

class _QuizSummary extends StatelessWidget {
  const _QuizSummary({
    required this.quiz,
    required this.title,
    required this.onEdit,
    required this.onDelete,
  });

  final AdminQuizModel quiz;
  final String title;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(
        quiz.exists ? Icons.quiz_outlined : Icons.quiz,
        color: quiz.exists ? AppColors.success : AppColors.warning,
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
            Text(
              quiz.exists
                  ? tr(
                      'admin.courses_questions_count',
                      namedArgs: {'count': '${quiz.questions.length}'},
                    )
                  : tr('admin.courses_quiz_missing'),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
      IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
      IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline)),
    ],
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.course});

  final AdminCourseModel course;

  @override
  Widget build(BuildContext context) {
    final color = course.isPublished ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.zero,
      ),
      child: Text(
        course.isPublished
            ? tr('admin.courses_published')
            : tr('admin.courses_draft'),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.surfaceVariant,
      borderRadius: BorderRadius.zero,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    ),
  );
}

class _SoftNotice extends StatelessWidget {
  const _SoftNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.warning.withValues(alpha: 0.08),
      border: Border.symmetric(
        horizontal: BorderSide(
          color: AppColors.warning.withValues(alpha: 0.22),
        ),
      ),
    ),
    child: Text(text),
  );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 42, color: AppColors.error),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(tr('common.retry'))),
        ],
      ),
    ),
  );
}

class _EmptyCourses extends StatelessWidget {
  const _EmptyCourses({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.symmetric(
        horizontal: BorderSide(color: AppColors.divider),
      ),
    ),
    child: Column(
      children: [
        const Icon(Icons.school_outlined, size: 44, color: AppColors.textHint),
        const SizedBox(height: 12),
        Text(
          tr('admin.courses_empty'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onCreate,
          icon: const Icon(Icons.add),
          label: Text(tr('admin.courses_create')),
        ),
      ],
    ),
  );
}

class _CourseDialog extends StatefulWidget {
  const _CourseDialog({this.course});

  final AdminCourseModel? course;

  @override
  State<_CourseDialog> createState() => _CourseDialogState();
}

class _CourseDialogState extends State<_CourseDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _progressController;
  late final TextEditingController _scoreController;
  late final TextEditingController _rewardController;
  late bool _certification;
  late bool _requiredForMentor;

  @override
  void initState() {
    super.initState();
    final course = widget.course;
    _titleController = TextEditingController(text: course?.title ?? '');
    _descriptionController = TextEditingController(
      text: course?.description ?? '',
    );
    _progressController = TextEditingController(
      text: '${course?.minGlobalProgress ?? 65}',
    );
    _scoreController = TextEditingController(
      text: '${course?.minPassScore ?? 80}',
    );
    _rewardController = TextEditingController(
      text: '${course?.rewardGerms ?? 500}',
    );
    _certification = course?.isCertificationCourse ?? true;
    _requiredForMentor = course?.requiredForMentorCertification ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _progressController.dispose();
    _scoreController.dispose();
    _rewardController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.course == null
          ? tr('admin.courses_create_title')
          : tr('admin.courses_edit_title'),
    ),
    content: SizedBox(
      width: context.isCompactWidth ? context.screenWidth - 32 : 560,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: tr('admin.courses_course_title'),
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: tr('admin.courses_description'),
                ),
                minLines: 3,
                maxLines: 5,
              ),
              const SizedBox(height: 12),
              ResponsiveWrapGrid(
                minItemWidth: 150,
                maxColumns: 3,
                children: [
                  TextFormField(
                    controller: _progressController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr('admin.courses_min_progress'),
                    ),
                    validator: _number,
                  ),
                  TextFormField(
                    controller: _scoreController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr('admin.courses_min_score'),
                    ),
                    validator: _number,
                  ),
                  TextFormField(
                    controller: _rewardController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr('admin.courses_reward'),
                    ),
                    validator: _number,
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _certification,
                onChanged: (value) => setState(() => _certification = value),
                title: Text(tr('admin.courses_certification')),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _requiredForMentor,
                onChanged: (value) =>
                    setState(() => _requiredForMentor = value),
                title: Text(tr('admin.courses_required_for_mentor')),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('common.cancel')),
      ),
      FilledButton(onPressed: _submit, child: Text(tr('common.save'))),
    ],
  );

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? tr('admin.courses_required')
      : null;

  String? _number(String? value) {
    final parsed = int.tryParse(value ?? '');
    if (parsed == null || parsed < 0 || parsed > 10000) {
      return tr('admin.courses_invalid_number');
    }
    return null;
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.pop(
      context,
      _CourseFormResult(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        minGlobalProgress: int.parse(_progressController.text),
        minPassScore: int.parse(_scoreController.text),
        rewardGerms: int.parse(_rewardController.text),
        isCertificationCourse: _certification,
        requiredForMentorCertification: _requiredForMentor,
      ),
    );
  }
}

class _SectionDialog extends StatefulWidget {
  const _SectionDialog({this.section});

  final AdminSectionModel? section;

  @override
  State<_SectionDialog> createState() => _SectionDialogState();
}

class _SectionDialogState extends State<_SectionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.section?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.section?.description ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('admin.courses_section')),
    content: SizedBox(
      width: context.isCompactWidth ? context.screenWidth - 32 : 520,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: tr('admin.courses_section_title'),
              ),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: tr('admin.courses_description'),
              ),
              minLines: 3,
              maxLines: 5,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('common.cancel')),
      ),
      FilledButton(onPressed: _submit, child: Text(tr('common.save'))),
    ],
  );

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? tr('admin.courses_required')
      : null;

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.pop(
      context,
      _SectionFormResult(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
      ),
    );
  }
}

class _ModuleDialog extends StatefulWidget {
  const _ModuleDialog({this.module});

  final AdminModuleModel? module;

  @override
  State<_ModuleDialog> createState() => _ModuleDialogState();
}

class _ModuleDialogState extends State<_ModuleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _durationController;
  late final TextEditingController _textController;
  late String _type;

  @override
  void initState() {
    super.initState();
    final module = widget.module;
    _titleController = TextEditingController(text: module?.title ?? '');
    _durationController = TextEditingController(
      text: module?.durationMinutes == 0
          ? ''
          : '${module?.durationMinutes ?? ''}',
    );
    _textController = TextEditingController(text: module?.textContent ?? '');
    _type = module?.type ?? 'TEXT_ARTICLE';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('admin.courses_module')),
    content: SizedBox(
      width: context.isCompactWidth ? context.screenWidth - 32 : 560,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: tr('admin.courses_module_title'),
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              ResponsiveWrapGrid(
                minItemWidth: 160,
                maxColumns: 2,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _type,
                    decoration: InputDecoration(
                      labelText: tr('admin.courses_module_type'),
                    ),
                    items: [
                      for (final type in _moduleTypes)
                        DropdownMenuItem(
                          value: type,
                          child: Text(_moduleTypeLabel(type)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _type = value);
                    },
                  ),
                  TextFormField(
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr('admin.courses_duration'),
                    ),
                  ),
                ],
              ),
              if (_type == 'TEXT_ARTICLE') ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _textController,
                  decoration: InputDecoration(
                    labelText: tr('admin.courses_text_content'),
                  ),
                  minLines: 6,
                  maxLines: 12,
                  validator: _required,
                ),
              ] else ...[
                const SizedBox(height: 12),
                _SoftNotice(text: tr('admin.courses_asset_notice')),
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('common.cancel')),
      ),
      FilledButton(onPressed: _submit, child: Text(tr('common.save'))),
    ],
  );

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? tr('admin.courses_required')
      : null;

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.pop(
      context,
      _ModuleFormResult(
        title: _titleController.text.trim(),
        type: _type,
        textContent: _type == 'TEXT_ARTICLE' ? _textController.text.trim() : '',
        durationMinutes: int.tryParse(_durationController.text.trim()),
      ),
    );
  }
}

class _QuizDialog extends StatefulWidget {
  const _QuizDialog({required this.quiz});

  final AdminQuizModel quiz;

  @override
  State<_QuizDialog> createState() => _QuizDialogState();
}

class _QuizDialogState extends State<_QuizDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _scoreController;
  late final List<_QuestionDraft> _questions;

  @override
  void initState() {
    super.initState();
    _scoreController = TextEditingController(
      text: '${widget.quiz.minPassScore == 0 ? 80 : widget.quiz.minPassScore}',
    );
    _questions = widget.quiz.questions.isEmpty
        ? [_QuestionDraft()]
        : widget.quiz.questions.map(_QuestionDraft.fromModel).toList();
  }

  @override
  void dispose() {
    _scoreController.dispose();
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('admin.courses_quiz')),
    content: SizedBox(
      width: context.isCompactWidth ? context.screenWidth - 32 : 640,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _scoreController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: tr('admin.courses_min_score'),
                ),
                validator: _number,
              ),
              const SizedBox(height: 12),
              for (var index = 0; index < _questions.length; index++)
                _QuestionEditor(
                  index: index,
                  draft: _questions[index],
                  canRemove: _questions.length > 1,
                  onRemove: () => setState(() {
                    _questions.removeAt(index).dispose();
                  }),
                ),
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _questions.add(_QuestionDraft())),
                icon: const Icon(Icons.add),
                label: Text(tr('admin.courses_add_question')),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('common.cancel')),
      ),
      FilledButton(onPressed: _submit, child: Text(tr('common.save'))),
    ],
  );

  String? _number(String? value) {
    final parsed = int.tryParse(value ?? '');
    if (parsed == null || parsed < 0 || parsed > 100) {
      return tr('admin.courses_invalid_number');
    }
    return null;
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.pop(
      context,
      _QuizFormResult(
        minPassScore: int.parse(_scoreController.text),
        questions: [
          for (var i = 0; i < _questions.length; i++)
            _questions[i].toJson(orderIndex: i + 1),
        ],
      ),
    );
  }
}

class _QuestionEditor extends StatelessWidget {
  const _QuestionEditor({
    required this.index,
    required this.draft,
    required this.canRemove,
    required this.onRemove,
  });

  final int index;
  final _QuestionDraft draft;
  final bool canRemove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                tr(
                  'admin.courses_question_number',
                  namedArgs: {'number': '${index + 1}'},
                ),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            IconButton(
              onPressed: canRemove ? onRemove : null,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        TextFormField(
          controller: draft.questionController,
          decoration: InputDecoration(
            labelText: tr('admin.courses_question_text'),
          ),
          validator: _required,
        ),
        const SizedBox(height: 10),
        ResponsiveWrapGrid(
          minItemWidth: 190,
          maxColumns: 2,
          children: [
            _optionField(draft.optionAController, 'A'),
            _optionField(draft.optionBController, 'B'),
            _optionField(draft.optionCController, 'C', required: false),
            _optionField(draft.optionDController, 'D', required: false),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: draft.correctOption,
          decoration: InputDecoration(
            labelText: tr('admin.courses_correct_answer'),
          ),
          items: const [
            DropdownMenuItem(value: 'A', child: Text('A')),
            DropdownMenuItem(value: 'B', child: Text('B')),
            DropdownMenuItem(value: 'C', child: Text('C')),
            DropdownMenuItem(value: 'D', child: Text('D')),
          ],
          onChanged: (value) {
            if (value != null) draft.correctOption = value;
          },
        ),
      ],
    ),
  );

  Widget _optionField(
    TextEditingController controller,
    String option, {
    bool required = true,
  }) => TextFormField(
    controller: controller,
    decoration: InputDecoration(
      labelText: tr('admin.courses_option', namedArgs: {'option': option}),
    ),
    validator: required ? _required : null,
  );

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? tr('admin.courses_required')
      : null;
}

class _QuestionDraft {
  _QuestionDraft({
    String question = '',
    String optionA = '',
    String optionB = '',
    String optionC = '',
    String optionD = '',
    this.correctOption = 'A',
  }) : questionController = TextEditingController(text: question),
       optionAController = TextEditingController(text: optionA),
       optionBController = TextEditingController(text: optionB),
       optionCController = TextEditingController(text: optionC),
       optionDController = TextEditingController(text: optionD);

  factory _QuestionDraft.fromModel(AdminQuizQuestionModel model) =>
      _QuestionDraft(
        question: model.questionText,
        optionA: model.optionA,
        optionB: model.optionB,
        optionC: model.optionC,
        optionD: model.optionD,
        correctOption: model.correctOption,
      );

  final TextEditingController questionController;
  final TextEditingController optionAController;
  final TextEditingController optionBController;
  final TextEditingController optionCController;
  final TextEditingController optionDController;
  String correctOption;

  Map<String, dynamic> toJson({required int orderIndex}) => {
    'question_text': questionController.text.trim(),
    'option_a': optionAController.text.trim(),
    'option_b': optionBController.text.trim(),
    'option_c': optionCController.text.trim(),
    'option_d': optionDController.text.trim(),
    'correct_option': correctOption,
    'order_index': orderIndex,
  };

  void dispose() {
    questionController.dispose();
    optionAController.dispose();
    optionBController.dispose();
    optionCController.dispose();
    optionDController.dispose();
  }
}

class _CourseFormResult {
  const _CourseFormResult({
    required this.title,
    required this.description,
    required this.minGlobalProgress,
    required this.minPassScore,
    required this.rewardGerms,
    required this.isCertificationCourse,
    required this.requiredForMentorCertification,
  });

  final String title;
  final String description;
  final int minGlobalProgress;
  final int minPassScore;
  final int rewardGerms;
  final bool isCertificationCourse;
  final bool requiredForMentorCertification;
}

class _SectionFormResult {
  const _SectionFormResult({required this.title, required this.description});

  final String title;
  final String description;
}

class _ModuleFormResult {
  const _ModuleFormResult({
    required this.title,
    required this.type,
    required this.textContent,
    required this.durationMinutes,
  });

  final String title;
  final String type;
  final String textContent;
  final int? durationMinutes;
}

class _QuizFormResult {
  const _QuizFormResult({required this.minPassScore, required this.questions});

  final int minPassScore;
  final List<Map<String, dynamic>> questions;
}

IconData _moduleIcon(String type) {
  switch (type) {
    case 'VIDEO_MP4':
      return Icons.play_circle_outline;
    case 'AUDIO_MP3':
      return Icons.graphic_eq;
    case 'PDF_DOC':
      return Icons.picture_as_pdf_outlined;
    default:
      return Icons.article_outlined;
  }
}

String _moduleTypeLabel(String type) {
  switch (type) {
    case 'VIDEO_MP4':
      return tr('admin.courses_type_video');
    case 'AUDIO_MP3':
      return tr('admin.courses_type_audio');
    case 'PDF_DOC':
      return tr('admin.courses_type_pdf');
    default:
      return tr('admin.courses_type_text');
  }
}

String _assetStatusLabel(AdminModuleModel module) {
  if (!module.needsAsset) return tr('admin.courses_inline_content');
  if (module.assetStatus == 'READY') return tr('admin.courses_asset_ready');
  if (module.assetStatus == 'PROCESSING') {
    return tr('admin.courses_asset_processing');
  }
  if (module.assetStatus == 'FAILED') return tr('admin.courses_asset_failed');
  return tr('admin.courses_asset_missing');
}

List<String> _allowedExtensionsForModule(String type) {
  switch (type) {
    case 'VIDEO_MP4':
      return ['mp4', 'mov', 'm4v', 'webm'];
    case 'AUDIO_MP3':
      return ['mp3', 'm4a', 'aac', 'wav'];
    case 'PDF_DOC':
      return ['pdf'];
    default:
      return [];
  }
}

String _mimeTypeForModuleFile(String type, String filename) {
  final extension = filename.split('.').last.toLowerCase();
  if (type == 'PDF_DOC') return 'application/pdf';
  if (type == 'AUDIO_MP3') {
    return switch (extension) {
      'm4a' => 'audio/mp4',
      'aac' => 'audio/aac',
      'wav' => 'audio/wav',
      _ => 'audio/mpeg',
    };
  }
  if (type == 'VIDEO_MP4') {
    return switch (extension) {
      'webm' => 'video/webm',
      'mov' => 'video/quicktime',
      _ => 'video/mp4',
    };
  }
  return 'application/octet-stream';
}
