// ignore_for_file: cascade_invocations, prefer_const_constructors, unused_element_parameter

library;

import 'dart:async';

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
      return _AdminCourseDocumentEditorScreen(
        initialCourseId: widget.initialCourseId,
        startCreate: widget.startCreate,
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
                _CoursesHeader(
                  onCreate: () =>
                      context.push('${RoutePaths.adminCourseEditor}?new=1'),
                ),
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
                        _EmptyCourses(
                          onCreate: () => context.push(
                            '${RoutePaths.adminCourseEditor}?new=1',
                          ),
                        )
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
    spacing: 10,
    runSpacing: 10,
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
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(context.isCompactWidth ? 18 : 24);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: selected
                  ? [AppColors.primaryLight, AppColors.surface]
                  : [AppColors.surface, AppColors.backgroundWarm],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: radius,
            border: Border.all(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.55)
                  : AppColors.divider.withValues(alpha: 0.85),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.softShadow.withValues(alpha: 0.7),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  const SizedBox(width: 8),
                  _StatusPill(course: course),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                course.description.trim().isEmpty
                    ? tr('admin.courses_preview_no_description')
                    : course.description,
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
              const SizedBox(height: 14),
              _ResponsiveActionGroup(
                children: [
                  FilledButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(tr('common.edit')),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: Text(tr('common.delete')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef _SaveSectionCallback =
    Future<void> Function({
      required _SectionFormResult result,
      required int orderIndex,
      AdminSectionModel? section,
      int? draftId,
      bool addNextDraft,
    });

typedef _SaveModuleCallback =
    Future<void> Function({
      required AdminSectionModel section,
      required _ModuleFormResult result,
      required int orderIndex,
      AdminModuleModel? module,
      int? draftId,
      bool addNextDraft,
    });

class _AdminCourseDocumentEditorScreen extends ConsumerStatefulWidget {
  const _AdminCourseDocumentEditorScreen({
    this.initialCourseId,
    this.startCreate = false,
  });

  final String? initialCourseId;
  final bool startCreate;

  @override
  ConsumerState<_AdminCourseDocumentEditorScreen> createState() =>
      _AdminCourseDocumentEditorScreenState();
}

class _AdminCourseDocumentEditorScreenState
    extends ConsumerState<_AdminCourseDocumentEditorScreen> {
  String? _courseId;
  bool _isSaving = false;
  String? _uploadingModuleId;
  double? _uploadProgress;
  int _nextSectionDraftId = 1;
  int _nextModuleDraftId = 1;
  final List<int> _sectionDraftIds = [];
  final Map<String, List<int>> _moduleDraftIdsBySection = {};

  @override
  void initState() {
    super.initState();
    _courseId = widget.initialCourseId;
  }

  AdminCoursesQuery get _defaultCoursesQuery => (search: '', status: null);

  @override
  Widget build(BuildContext context) {
    final courseId = _courseId;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          courseId == null
              ? tr('admin.courses_create_title')
              : tr('admin.courses_edit_title'),
        ),
        backgroundColor: AppColors.background,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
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
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: context.viewPadding.bottom + 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _EditorHero(
                hasCourse: courseId != null,
                startCreate: widget.startCreate,
              ),
              if (courseId == null)
                _CourseBasicsDocumentForm(
                  course: null,
                  isSaving: _isSaving,
                  onSubmit: (result) => _saveCourseBasics(null, result),
                )
              else
                Consumer(
                  builder: (context, ref, _) {
                    final courseAsync = ref.watch(
                      adminCourseDetailProvider(courseId),
                    );
                    return courseAsync.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, _) => _InlineError(
                        message: tr('admin.courses_detail_failed'),
                        onRetry: () =>
                            ref.invalidate(adminCourseDetailProvider(courseId)),
                      ),
                      data: (course) => _CourseDocumentView(
                        course: course,
                        isSaving: _isSaving,
                        sectionDraftIds: _sectionDraftIds,
                        moduleDraftIdsBySection: _moduleDraftIdsBySection,
                        uploadingModuleId: _uploadingModuleId,
                        uploadProgress: _uploadProgress,
                        onSaveCourse: (result) =>
                            _saveCourseBasics(course, result),
                        onSaveSection:
                            ({
                              required result,
                              required orderIndex,
                              section,
                              draftId,
                              addNextDraft = false,
                            }) => _saveSection(
                              course: course,
                              result: result,
                              section: section,
                              draftId: draftId,
                              orderIndex: orderIndex,
                              addNextDraft: addNextDraft,
                            ),
                        onDeleteSection: (section) =>
                            _deleteSection(course: course, section: section),
                        onSaveModule:
                            ({
                              required section,
                              required result,
                              required orderIndex,
                              module,
                              draftId,
                              addNextDraft = false,
                            }) => _saveModule(
                              course: course,
                              section: section,
                              result: result,
                              module: module,
                              draftId: draftId,
                              orderIndex: orderIndex,
                              addNextDraft: addNextDraft,
                            ),
                        onUploadModule: (module) =>
                            _uploadModuleAsset(course: course, module: module),
                        onDeleteModule: (section, module) => _deleteModule(
                          course: course,
                          section: section,
                          module: module,
                        ),
                        onSaveSectionQuiz: (section, result) =>
                            _saveSectionQuiz(
                              course: course,
                              section: section,
                              result: result,
                            ),
                        onDeleteSectionQuiz: (section) => _deleteSectionQuiz(
                          course: course,
                          section: section,
                        ),
                        onSaveFinalQuiz: (result) =>
                            _saveFinalQuiz(course: course, result: result),
                        onDeleteFinalQuiz: () => _deleteFinalQuiz(course),
                        onValidate: () => _validateCourse(course),
                        onPublish: () => _publishCourse(course),
                        onUnpublish: () => _unpublishCourse(course),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _runEditorAction(
    Future<void> Function() action, {
    String? successMessage,
    bool showSuccess = true,
  }) async {
    setState(() => _isSaving = true);
    try {
      await action();
      if (!mounted) return;
      if (showSuccess) {
        _showSnack(
          successMessage ?? tr('admin.courses_action_success'),
          AppColors.success,
        );
      }
    } on DioException catch (error) {
      if (!mounted) return;
      _showSnack(_errorMessage(error), AppColors.error);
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

  Future<bool> _confirmWithSnack(String message) async {
    final completer = Completer<bool>();
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final controller = messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 7),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.warning,
        action: SnackBarAction(
          label: tr('common.confirm'),
          textColor: Colors.white,
          onPressed: () {
            if (!completer.isCompleted) completer.complete(true);
          },
        ),
      ),
    );
    unawaited(
      controller.closed.then((_) {
        if (!completer.isCompleted) completer.complete(false);
      }),
    );
    return completer.future;
  }

  Future<void> _refreshCourse(String courseId) async {
    ref
      ..invalidate(adminCourseDetailProvider(courseId))
      ..invalidate(adminCoursesProvider(_defaultCoursesQuery));
    await ref.read(adminCourseDetailProvider(courseId).future);
  }

  Future<void> _saveCourseBasics(
    AdminCourseModel? course,
    _CourseFormResult result,
  ) async {
    await _runEditorAction(
      () async {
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
        if (!mounted) return;
        setState(() {
          _courseId = saved.id;
          if (course == null && _sectionDraftIds.isEmpty) {
            _sectionDraftIds.add(_nextSectionDraftId++);
          }
        });
        await _refreshCourse(saved.id);
      },
      successMessage: course == null
          ? tr('admin.courses_course_created')
          : tr('admin.courses_course_saved'),
    );
  }

  Future<void> _saveSection({
    required AdminCourseModel course,
    required _SectionFormResult result,
    required int orderIndex,
    AdminSectionModel? section,
    int? draftId,
    bool addNextDraft = false,
  }) async {
    await _runEditorAction(
      () async {
        final repository = ref.read(adminRepositoryProvider);
        if (section == null) {
          await repository.createAdminSection(
            courseId: course.id,
            title: result.title,
            description: result.description,
            orderIndex: orderIndex,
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
        if (mounted) {
          setState(() {
            if (draftId != null) {
              _sectionDraftIds.remove(draftId);
            }
            if (addNextDraft && _sectionDraftIds.isEmpty) {
              _sectionDraftIds.add(_nextSectionDraftId++);
            }
          });
        }
        await _refreshCourse(course.id);
      },
      successMessage: section == null
          ? tr('admin.courses_section_created')
          : tr('admin.courses_section_saved'),
    );
  }

  Future<void> _deleteSection({
    required AdminCourseModel course,
    required AdminSectionModel section,
  }) async {
    final confirmed = await _confirmWithSnack(
      tr(
        'admin.courses_delete_section_message',
        namedArgs: {'title': section.title},
      ),
    );
    if (!confirmed || !mounted) return;
    await _runEditorAction(() async {
      await ref
          .read(adminRepositoryProvider)
          .deleteAdminSection(courseId: course.id, sectionId: section.id);
      _moduleDraftIdsBySection.remove(section.id);
      await _refreshCourse(course.id);
    }, successMessage: tr('admin.courses_section_deleted'));
  }

  Future<void> _saveModule({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required _ModuleFormResult result,
    required int orderIndex,
    AdminModuleModel? module,
    int? draftId,
    bool addNextDraft = false,
  }) async {
    await _runEditorAction(
      () async {
        final repository = ref.read(adminRepositoryProvider);
        if (module == null) {
          await repository.createAdminModule(
            courseId: course.id,
            sectionId: section.id,
            title: result.title,
            type: result.type,
            textContent: result.textContent,
            orderIndex: orderIndex,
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
        if (mounted) {
          setState(() {
            final drafts = _moduleDraftIdsBySection.putIfAbsent(
              section.id,
              () => [],
            );
            if (draftId != null) {
              drafts.remove(draftId);
            }
            if (addNextDraft && drafts.isEmpty) {
              drafts.add(_nextModuleDraftId++);
            }
          });
        }
        await _refreshCourse(course.id);
      },
      successMessage: module == null
          ? tr('admin.courses_module_created')
          : tr('admin.courses_module_saved'),
    );
  }

  Future<void> _uploadModuleAsset({
    required AdminCourseModel course,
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
      await _refreshCourse(course.id);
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
    final confirmed = await _confirmWithSnack(
      tr(
        'admin.courses_delete_module_message',
        namedArgs: {'title': module.title},
      ),
    );
    if (!confirmed || !mounted) return;
    await _runEditorAction(() async {
      await ref
          .read(adminRepositoryProvider)
          .deleteAdminModule(
            courseId: course.id,
            sectionId: section.id,
            moduleId: module.id,
          );
      await _refreshCourse(course.id);
    }, successMessage: tr('admin.courses_module_deleted'));
  }

  Future<void> _saveSectionQuiz({
    required AdminCourseModel course,
    required AdminSectionModel section,
    required _QuizFormResult result,
  }) async {
    await _runEditorAction(() async {
      await ref
          .read(adminRepositoryProvider)
          .saveAdminSectionQuiz(
            courseId: course.id,
            sectionId: section.id,
            minPassScore: result.minPassScore,
            questions: result.questions,
          );
      await _refreshCourse(course.id);
    }, successMessage: tr('admin.courses_quiz_saved'));
  }

  Future<void> _deleteSectionQuiz({
    required AdminCourseModel course,
    required AdminSectionModel section,
  }) async {
    final confirmed = await _confirmWithSnack(
      tr('admin.courses_delete_quiz_message'),
    );
    if (!confirmed || !mounted) return;
    await _runEditorAction(() async {
      await ref
          .read(adminRepositoryProvider)
          .deleteAdminSectionQuiz(courseId: course.id, sectionId: section.id);
      await _refreshCourse(course.id);
    }, successMessage: tr('admin.courses_quiz_deleted'));
  }

  Future<void> _saveFinalQuiz({
    required AdminCourseModel course,
    required _QuizFormResult result,
  }) async {
    await _runEditorAction(() async {
      await ref
          .read(adminRepositoryProvider)
          .saveAdminFinalQuiz(
            courseId: course.id,
            minPassScore: result.minPassScore,
            questions: result.questions,
          );
      await _refreshCourse(course.id);
    }, successMessage: tr('admin.courses_quiz_saved'));
  }

  Future<void> _deleteFinalQuiz(AdminCourseModel course) async {
    final confirmed = await _confirmWithSnack(
      tr('admin.courses_delete_quiz_message'),
    );
    if (!confirmed || !mounted) return;
    await _runEditorAction(() async {
      await ref.read(adminRepositoryProvider).deleteAdminFinalQuiz(course.id);
      await _refreshCourse(course.id);
    }, successMessage: tr('admin.courses_quiz_deleted'));
  }

  Future<void> _validateCourse(AdminCourseModel course) async {
    await _runEditorAction(() async {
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
      await _refreshCourse(course.id);
    }, showSuccess: false);
  }

  Future<void> _publishCourse(AdminCourseModel course) async {
    if (!course.validation.canPublish) {
      _showSnack(tr('admin.courses_publish_blocked'), AppColors.warning);
      return;
    }
    await _runEditorAction(() async {
      final validation = await ref
          .read(adminRepositoryProvider)
          .validateAdminCourse(course.id);
      if (!validation.canPublish) {
        if (mounted) {
          _showSnack(
            validation.issues.firstOrNull?.message ??
                tr('admin.courses_publish_blocked'),
            AppColors.warning,
          );
        }
        await _refreshCourse(course.id);
        return;
      }
      await ref.read(adminRepositoryProvider).publishAdminCourse(course.id);
      if (mounted) {
        _showSnack(tr('admin.courses_course_published'), AppColors.success);
      }
      await _refreshCourse(course.id);
    }, showSuccess: false);
  }

  Future<void> _unpublishCourse(AdminCourseModel course) async {
    await _runEditorAction(() async {
      await ref.read(adminRepositoryProvider).unpublishAdminCourse(course.id);
      await _refreshCourse(course.id);
    }, successMessage: tr('admin.courses_course_unpublished'));
  }
}

class _CourseDocumentView extends StatelessWidget {
  const _CourseDocumentView({
    required this.course,
    required this.isSaving,
    required this.sectionDraftIds,
    required this.moduleDraftIdsBySection,
    required this.uploadingModuleId,
    required this.uploadProgress,
    required this.onSaveCourse,
    required this.onSaveSection,
    required this.onDeleteSection,
    required this.onSaveModule,
    required this.onUploadModule,
    required this.onDeleteModule,
    required this.onSaveSectionQuiz,
    required this.onDeleteSectionQuiz,
    required this.onSaveFinalQuiz,
    required this.onDeleteFinalQuiz,
    required this.onValidate,
    required this.onPublish,
    required this.onUnpublish,
  });

  final AdminCourseModel course;
  final bool isSaving;
  final List<int> sectionDraftIds;
  final Map<String, List<int>> moduleDraftIdsBySection;
  final String? uploadingModuleId;
  final double? uploadProgress;
  final Future<void> Function(_CourseFormResult result) onSaveCourse;
  final _SaveSectionCallback onSaveSection;
  final ValueChanged<AdminSectionModel> onDeleteSection;
  final _SaveModuleCallback onSaveModule;
  final ValueChanged<AdminModuleModel> onUploadModule;
  final void Function(AdminSectionModel section, AdminModuleModel module)
  onDeleteModule;
  final Future<void> Function(AdminSectionModel section, _QuizFormResult result)
  onSaveSectionQuiz;
  final ValueChanged<AdminSectionModel> onDeleteSectionQuiz;
  final Future<void> Function(_QuizFormResult result) onSaveFinalQuiz;
  final VoidCallback onDeleteFinalQuiz;
  final VoidCallback onValidate;
  final VoidCallback onPublish;
  final VoidCallback onUnpublish;

  @override
  Widget build(BuildContext context) {
    final canPublish = course.validation.canPublish;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CourseBasicsDocumentForm(
          course: course,
          isSaving: isSaving,
          onSubmit: onSaveCourse,
        ),
        _CourseStructuredPreview(course: course),
        _DocumentSection(
          title: tr('admin.courses_content_structure'),
          subtitle: tr('admin.courses_content_structure_hint'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (course.sections.isEmpty)
                _SoftNotice(text: tr('admin.courses_no_sections')),
              for (var index = 0; index < course.sections.length; index++)
                _SectionDocumentPanel(
                  key: ValueKey('section-${course.sections[index].id}'),
                  section: course.sections[index],
                  draftId: null,
                  orderIndex: course.sections[index].orderIndex == 0
                      ? index + 1
                      : course.sections[index].orderIndex,
                  isSaving: isSaving,
                  moduleDraftIds:
                      moduleDraftIdsBySection[course.sections[index].id] ??
                      const [],
                  uploadingModuleId: uploadingModuleId,
                  uploadProgress: uploadProgress,
                  onSaveSection: onSaveSection,
                  onDeleteSection: onDeleteSection,
                  onSaveModule: onSaveModule,
                  onUploadModule: onUploadModule,
                  onDeleteModule: onDeleteModule,
                  onSaveSectionQuiz: onSaveSectionQuiz,
                  onDeleteSectionQuiz: onDeleteSectionQuiz,
                ),
              for (var index = 0; index < sectionDraftIds.length; index++)
                _SectionDocumentPanel(
                  key: ValueKey('section-draft-${sectionDraftIds[index]}'),
                  section: null,
                  draftId: sectionDraftIds[index],
                  orderIndex: course.sections.length + index + 1,
                  isSaving: isSaving,
                  moduleDraftIds: const [],
                  uploadingModuleId: uploadingModuleId,
                  uploadProgress: uploadProgress,
                  onSaveSection: onSaveSection,
                  onDeleteSection: onDeleteSection,
                  onSaveModule: onSaveModule,
                  onUploadModule: onUploadModule,
                  onDeleteModule: onDeleteModule,
                  onSaveSectionQuiz: onSaveSectionQuiz,
                  onDeleteSectionQuiz: onDeleteSectionQuiz,
                ),
              if (sectionDraftIds.isEmpty)
                _SectionDocumentPanel(
                  key: ValueKey('section-draft-auto-${course.sections.length}'),
                  section: null,
                  draftId: null,
                  orderIndex: course.sections.length + 1,
                  isSaving: isSaving,
                  moduleDraftIds: const [],
                  uploadingModuleId: uploadingModuleId,
                  uploadProgress: uploadProgress,
                  onSaveSection: onSaveSection,
                  onDeleteSection: onDeleteSection,
                  onSaveModule: onSaveModule,
                  onUploadModule: onUploadModule,
                  onDeleteModule: onDeleteModule,
                  onSaveSectionQuiz: onSaveSectionQuiz,
                  onDeleteSectionQuiz: onDeleteSectionQuiz,
                ),
            ],
          ),
        ),
        _DocumentSection(
          title: tr('admin.courses_final_evaluation'),
          subtitle: tr('admin.courses_final_evaluation_hint'),
          child: _QuizDocumentEditor(
            key: ValueKey('final-quiz-${course.id}-${course.finalQuiz.id}'),
            title: tr('admin.courses_final_quiz'),
            quiz: course.finalQuiz,
            isSaving: isSaving,
            onSubmit: onSaveFinalQuiz,
            onDelete: course.finalQuiz.exists ? onDeleteFinalQuiz : null,
          ),
        ),
        _DocumentSection(
          title: tr('admin.courses_publish_controls'),
          subtitle: tr('admin.courses_publish_controls_hint'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ValidationPanel(validation: course.validation),
              if (!canPublish) ...[
                const SizedBox(height: 10),
                _SoftNotice(text: tr('admin.courses_publish_blocked')),
              ],
              const SizedBox(height: 12),
              _ResponsiveActionGroup(
                children: [
                  OutlinedButton.icon(
                    onPressed: isSaving ? null : onValidate,
                    icon: const Icon(Icons.fact_check_outlined),
                    label: Text(tr('admin.courses_validate')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.info,
                      side: const BorderSide(color: AppColors.info),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: isSaving || !canPublish ? null : onPublish,
                    icon: const Icon(Icons.publish_outlined),
                    label: Text(tr('admin.courses_publish')),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: isSaving || !course.isPublished
                        ? null
                        : onUnpublish,
                    icon: const Icon(Icons.visibility_off_outlined),
                    label: Text(tr('admin.courses_unpublish')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.warning,
                      side: const BorderSide(color: AppColors.warning),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CourseBasicsDocumentForm extends StatefulWidget {
  const _CourseBasicsDocumentForm({
    required this.course,
    required this.isSaving,
    required this.onSubmit,
  });

  final AdminCourseModel? course;
  final bool isSaving;
  final Future<void> Function(_CourseFormResult result) onSubmit;

  @override
  State<_CourseBasicsDocumentForm> createState() =>
      _CourseBasicsDocumentFormState();
}

class _CourseBasicsDocumentFormState extends State<_CourseBasicsDocumentForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _progressController;
  late final TextEditingController _scoreController;
  late final TextEditingController _rewardController;
  bool _certification = true;
  bool _requiredForMentor = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descriptionController = TextEditingController();
    _progressController = TextEditingController();
    _scoreController = TextEditingController();
    _rewardController = TextEditingController();
    _loadCourse(widget.course);
  }

  @override
  void didUpdateWidget(covariant _CourseBasicsDocumentForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.course?.id != widget.course?.id) {
      _loadCourse(widget.course);
    }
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

  void _loadCourse(AdminCourseModel? course) {
    _titleController.text = course?.title ?? '';
    _descriptionController.text = course?.description ?? '';
    _progressController.text = '${course?.minGlobalProgress ?? 65}';
    _scoreController.text = '${course?.minPassScore ?? 80}';
    _rewardController.text = '${course?.rewardGerms ?? 500}';
    _certification = course?.isCertificationCourse ?? true;
    _requiredForMentor = course?.requiredForMentorCertification ?? false;
  }

  @override
  Widget build(BuildContext context) => _DocumentSection(
    title: tr('admin.courses_course_info'),
    subtitle: tr('admin.courses_course_info_hint'),
    child: Form(
      key: _formKey,
      child: Column(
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
            spacing: 10,
            runSpacing: 10,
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
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _certification,
              onChanged: widget.isSaving || _submitting
                  ? null
                  : (value) => setState(() => _certification = value),
              title: Text(tr('admin.courses_certification')),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _requiredForMentor,
              onChanged: widget.isSaving || _submitting
                  ? null
                  : (value) => setState(() => _requiredForMentor = value),
              title: Text(tr('admin.courses_required_for_mentor')),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: widget.isSaving || _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                widget.course == null
                    ? tr('admin.courses_save_draft')
                    : tr('admin.courses_save_course'),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ),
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

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _submitting = true);
    try {
      await widget.onSubmit(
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
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _DocumentSection extends StatelessWidget {
  const _DocumentSection({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(
      context.pageHorizontalPadding,
      18,
      context.pageHorizontalPadding,
      18,
    ),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.symmetric(
        horizontal: BorderSide(color: AppColors.divider),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (trailing == null)
          _DocumentSectionTitle(title: title, subtitle: subtitle)
        else
          ResponsiveWrapGrid(
            minItemWidth: 220,
            maxColumns: 2,
            children: [
              _DocumentSectionTitle(title: title, subtitle: subtitle),
              Align(alignment: Alignment.centerRight, child: trailing),
            ],
          ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

class _DocumentSectionTitle extends StatelessWidget {
  const _DocumentSectionTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w900,
        ),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 4),
        Text(
          subtitle!,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    ],
  );
}

class _ResponsiveActionGroup extends StatelessWidget {
  const _ResponsiveActionGroup({required this.children, this.alignment});

  final List<Widget> children;
  final WrapAlignment? alignment;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    if (context.screenWidth < 420) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: children[index]),
          ],
        ],
      );
    }
    return Wrap(
      alignment: alignment ?? WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: children,
    );
  }
}

class _CourseStructuredPreview extends StatelessWidget {
  const _CourseStructuredPreview({required this.course});

  final AdminCourseModel course;

  @override
  Widget build(BuildContext context) => _DocumentSection(
    title: tr('admin.courses_preview_title'),
    subtitle: tr('admin.courses_preview_hint'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          course.title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        if (course.description.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            course.description,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
        const SizedBox(height: 14),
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
            _MiniPill(
              icon: Icons.verified_outlined,
              label: course.isCertificationCourse
                  ? tr('admin.courses_certification')
                  : tr('admin.courses_preview_standard_course'),
            ),
            _MiniPill(
              icon: Icons.track_changes_outlined,
              label: tr(
                'admin.courses_preview_pass_rules',
                namedArgs: {
                  'progress': '${course.minGlobalProgress}',
                  'score': '${course.minPassScore}',
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (course.sections.isEmpty)
          _SoftNotice(text: tr('admin.courses_no_sections'))
        else
          for (var index = 0; index < course.sections.length; index++)
            _CourseSectionPreview(
              section: course.sections[index],
              index: index + 1,
            ),
        const SizedBox(height: 8),
        _CourseQuizPreview(
          title: tr('admin.courses_final_quiz'),
          quiz: course.finalQuiz,
        ),
      ],
    ),
  );
}

class _CourseSectionPreview extends StatelessWidget {
  const _CourseSectionPreview({required this.section, required this.index});

  final AdminSectionModel section;
  final int index;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: AppColors.divider.withValues(alpha: 0.8)),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _NumberBadge(label: '$index'),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (section.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      section.description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (section.modules.isEmpty)
          _SoftNotice(text: tr('admin.courses_no_modules'))
        else
          for (var index = 0; index < section.modules.length; index++)
            _CourseModulePreview(
              module: section.modules[index],
              index: index + 1,
            ),
        const SizedBox(height: 10),
        _CourseQuizPreview(
          title: tr('admin.courses_section_quiz'),
          quiz: section.quiz,
        ),
      ],
    ),
  );
}

class _CourseModulePreview extends StatelessWidget {
  const _CourseModulePreview({required this.module, required this.index});

  final AdminModuleModel module;
  final int index;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: context.isCompactWidth ? 0 : 42, bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(_moduleIcon(module.type), size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  'admin.courses_preview_module_line',
                  namedArgs: {
                    'number': '$index',
                    'title': module.title,
                    'type': _moduleTypeLabel(module.type),
                  },
                ),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Text(
                _modulePreviewMeta(module),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CourseQuizPreview extends StatelessWidget {
  const _CourseQuizPreview({required this.title, required this.quiz});

  final String title;
  final AdminQuizModel quiz;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: AppColors.divider.withValues(alpha: 0.6)),
      ),
    ),
    child: Row(
      children: [
        Icon(
          quiz.exists ? Icons.quiz_outlined : Icons.warning_amber_outlined,
          color: quiz.exists ? AppColors.primary : AppColors.warning,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            quiz.exists
                ? tr(
                    'admin.courses_preview_quiz_ready',
                    namedArgs: {
                      'title': title,
                      'count': '${quiz.questionCount}',
                      'score': '${quiz.minPassScore}',
                    },
                  )
                : tr(
                    'admin.courses_preview_quiz_missing',
                    namedArgs: {'title': title},
                  ),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    ),
  );
}

class _SectionDocumentPanel extends StatelessWidget {
  const _SectionDocumentPanel({
    super.key,
    required this.section,
    required this.draftId,
    required this.orderIndex,
    required this.isSaving,
    required this.moduleDraftIds,
    required this.uploadingModuleId,
    required this.uploadProgress,
    required this.onSaveSection,
    required this.onDeleteSection,
    required this.onSaveModule,
    required this.onUploadModule,
    required this.onDeleteModule,
    required this.onSaveSectionQuiz,
    required this.onDeleteSectionQuiz,
  });

  final AdminSectionModel? section;
  final int? draftId;
  final int orderIndex;
  final bool isSaving;
  final List<int> moduleDraftIds;
  final String? uploadingModuleId;
  final double? uploadProgress;
  final _SaveSectionCallback onSaveSection;
  final ValueChanged<AdminSectionModel> onDeleteSection;
  final _SaveModuleCallback onSaveModule;
  final ValueChanged<AdminModuleModel> onUploadModule;
  final void Function(AdminSectionModel section, AdminModuleModel module)
  onDeleteModule;
  final Future<void> Function(AdminSectionModel section, _QuizFormResult result)
  onSaveSectionQuiz;
  final ValueChanged<AdminSectionModel> onDeleteSectionQuiz;

  @override
  Widget build(BuildContext context) {
    final currentSection = section;
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.divider.withValues(alpha: 0.75)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _NumberBadge(label: '$orderIndex'),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  currentSection == null
                      ? tr('admin.courses_new_section')
                      : currentSection.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (currentSection != null)
                IconButton(
                  tooltip: tr('common.delete'),
                  onPressed: isSaving
                      ? null
                      : () => onDeleteSection(currentSection),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (currentSection == null) ...[
            _SoftNotice(text: tr('admin.courses_save_section_before_modules')),
            const SizedBox(height: 12),
          ],
          _SectionDocumentForm(
            section: currentSection,
            isDraft: currentSection == null,
            isSaving: isSaving,
            onSubmit: (result) => onSaveSection(
              result: result,
              section: currentSection,
              draftId: draftId,
              orderIndex: orderIndex,
              addNextDraft: currentSection == null,
            ),
          ),
          const SizedBox(height: 14),
          if (currentSection != null) ...[
            Text(
              tr(
                'admin.courses_modules_count',
                namedArgs: {'count': '${currentSection.modules.length}'},
              ),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            if (currentSection.modules.isEmpty && moduleDraftIds.isEmpty)
              _SoftNotice(text: tr('admin.courses_no_modules')),
            for (var index = 0; index < currentSection.modules.length; index++)
              _ModuleDocumentPanel(
                key: ValueKey('module-${currentSection.modules[index].id}'),
                module: currentSection.modules[index],
                draftId: null,
                orderIndex: currentSection.modules[index].orderIndex == 0
                    ? index + 1
                    : currentSection.modules[index].orderIndex,
                isSaving: isSaving,
                isUploading:
                    uploadingModuleId == currentSection.modules[index].id,
                uploadProgress:
                    uploadingModuleId == currentSection.modules[index].id
                    ? uploadProgress
                    : null,
                onSubmit:
                    ({required result, required orderIndex, module, draftId}) =>
                        onSaveModule(
                          section: currentSection,
                          result: result,
                          module: module,
                          draftId: draftId,
                          orderIndex: orderIndex,
                          addNextDraft: module == null,
                        ),
                onUpload: onUploadModule,
                onDelete: (module) => onDeleteModule(currentSection, module),
              ),
            for (var index = 0; index < moduleDraftIds.length; index++)
              _ModuleDocumentPanel(
                key: ValueKey(
                  'module-draft-${currentSection.id}-${moduleDraftIds[index]}',
                ),
                module: null,
                draftId: moduleDraftIds[index],
                orderIndex: currentSection.modules.length + index + 1,
                isSaving: isSaving,
                isUploading: false,
                uploadProgress: null,
                onSubmit:
                    ({required result, required orderIndex, module, draftId}) =>
                        onSaveModule(
                          section: currentSection,
                          result: result,
                          module: module,
                          draftId: draftId,
                          orderIndex: orderIndex,
                          addNextDraft: module == null,
                        ),
                onUpload: onUploadModule,
                onDelete: (module) => onDeleteModule(currentSection, module),
              ),
            if (moduleDraftIds.isEmpty)
              _ModuleDocumentPanel(
                key: ValueKey(
                  'module-draft-auto-${currentSection.id}-${currentSection.modules.length}',
                ),
                module: null,
                draftId: null,
                orderIndex: currentSection.modules.length + 1,
                isSaving: isSaving,
                isUploading: false,
                uploadProgress: null,
                onSubmit:
                    ({required result, required orderIndex, module, draftId}) =>
                        onSaveModule(
                          section: currentSection,
                          result: result,
                          module: module,
                          draftId: draftId,
                          orderIndex: orderIndex,
                          addNextDraft: module == null,
                        ),
                onUpload: onUploadModule,
                onDelete: (module) => onDeleteModule(currentSection, module),
              ),
            const SizedBox(height: 12),
            _QuizDocumentEditor(
              key: ValueKey(
                'section-quiz-${currentSection.id}-${currentSection.quiz.id}',
              ),
              title: tr('admin.courses_section_quiz'),
              quiz: currentSection.quiz,
              isSaving: isSaving,
              onSubmit: (result) => onSaveSectionQuiz(currentSection, result),
              onDelete: currentSection.quiz.exists
                  ? () => onDeleteSectionQuiz(currentSection)
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionDocumentForm extends StatefulWidget {
  const _SectionDocumentForm({
    required this.section,
    required this.isDraft,
    required this.isSaving,
    required this.onSubmit,
  });

  final AdminSectionModel? section;
  final bool isDraft;
  final bool isSaving;
  final Future<void> Function(_SectionFormResult result) onSubmit;

  @override
  State<_SectionDocumentForm> createState() => _SectionDocumentFormState();
}

class _SectionDocumentFormState extends State<_SectionDocumentForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  bool _submitting = false;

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
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      children: [
        TextFormField(
          controller: _titleController,
          decoration: InputDecoration(
            labelText: tr('admin.courses_section_title'),
          ),
          validator: _required,
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _descriptionController,
          decoration: InputDecoration(
            labelText: tr('admin.courses_description'),
          ),
          minLines: 2,
          maxLines: 4,
        ),
        const SizedBox(height: 10),
        _ResponsiveActionGroup(
          children: [
            FilledButton.icon(
              onPressed: widget.isSaving || _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                widget.isDraft
                    ? tr('admin.courses_add_this_section')
                    : tr('admin.courses_save_section'),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? tr('admin.courses_required')
      : null;

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _submitting = true);
    try {
      await widget.onSubmit(
        _SectionFormResult(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _ModuleDocumentPanel extends StatelessWidget {
  const _ModuleDocumentPanel({
    super.key,
    required this.module,
    required this.draftId,
    required this.orderIndex,
    required this.isSaving,
    required this.isUploading,
    required this.uploadProgress,
    required this.onSubmit,
    required this.onUpload,
    required this.onDelete,
  });

  final AdminModuleModel? module;
  final int? draftId;
  final int orderIndex;
  final bool isSaving;
  final bool isUploading;
  final double? uploadProgress;
  final Future<void> Function({
    required _ModuleFormResult result,
    required int orderIndex,
    AdminModuleModel? module,
    int? draftId,
  })
  onSubmit;
  final ValueChanged<AdminModuleModel> onUpload;
  final ValueChanged<AdminModuleModel> onDelete;

  @override
  Widget build(BuildContext context) {
    final currentModule = module;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.55),
        border: Border.symmetric(
          horizontal: BorderSide(color: AppColors.divider),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _NumberBadge(label: '$orderIndex'),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  currentModule == null
                      ? tr('admin.courses_new_module')
                      : currentModule.title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              if (currentModule != null)
                IconButton(
                  tooltip: tr('common.delete'),
                  onPressed: isSaving ? null : () => onDelete(currentModule),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _ModuleDocumentForm(
            module: currentModule,
            isDraft: currentModule == null,
            isSaving: isSaving,
            isUploading: isUploading,
            uploadProgress: uploadProgress,
            onSubmit: (result) => onSubmit(
              result: result,
              module: currentModule,
              draftId: draftId,
              orderIndex: orderIndex,
            ),
            onUpload: currentModule != null && currentModule.needsAsset
                ? () => onUpload(currentModule)
                : null,
          ),
        ],
      ),
    );
  }
}

class _ModuleDocumentForm extends StatefulWidget {
  const _ModuleDocumentForm({
    required this.module,
    required this.isDraft,
    required this.isSaving,
    required this.isUploading,
    required this.uploadProgress,
    required this.onSubmit,
    required this.onUpload,
  });

  final AdminModuleModel? module;
  final bool isDraft;
  final bool isSaving;
  final bool isUploading;
  final double? uploadProgress;
  final Future<void> Function(_ModuleFormResult result) onSubmit;
  final VoidCallback? onUpload;

  @override
  State<_ModuleDocumentForm> createState() => _ModuleDocumentFormState();
}

class _ModuleDocumentFormState extends State<_ModuleDocumentForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _durationController;
  late final TextEditingController _textController;
  late String _type;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final module = widget.module;
    _titleController = TextEditingController(text: module?.title ?? '');
    _durationController = TextEditingController(
      text: module == null || module.durationMinutes == 0
          ? ''
          : '${module.durationMinutes}',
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
  Widget build(BuildContext context) {
    final module = widget.module;
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: tr('admin.courses_module_title'),
            ),
            validator: _required,
          ),
          const SizedBox(height: 10),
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
                onChanged: widget.isSaving || _submitting
                    ? null
                    : (value) {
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
            const SizedBox(height: 10),
            TextFormField(
              controller: _textController,
              decoration: InputDecoration(
                labelText: tr('admin.courses_text_content'),
              ),
              minLines: 5,
              maxLines: 12,
              validator: _required,
            ),
          ] else ...[
            const SizedBox(height: 10),
            _AssetDocumentStatus(
              module: module,
              isUploading: widget.isUploading,
              uploadProgress: widget.uploadProgress,
              onUpload: widget.onUpload,
            ),
          ],
          const SizedBox(height: 10),
          _ResponsiveActionGroup(
            children: [
              FilledButton.icon(
                onPressed: widget.isSaving || _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  widget.isDraft
                      ? tr('admin.courses_add_this_module')
                      : tr('admin.courses_save_module'),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? tr('admin.courses_required')
      : null;

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _submitting = true);
    try {
      await widget.onSubmit(
        _ModuleFormResult(
          title: _titleController.text.trim(),
          type: _type,
          textContent: _type == 'TEXT_ARTICLE'
              ? _textController.text.trim()
              : '',
          durationMinutes: int.tryParse(_durationController.text.trim()),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _AssetDocumentStatus extends StatelessWidget {
  const _AssetDocumentStatus({
    required this.module,
    required this.isUploading,
    required this.uploadProgress,
    required this.onUpload,
  });

  final AdminModuleModel? module;
  final bool isUploading;
  final double? uploadProgress;
  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) {
    final currentModule = module;
    if (currentModule == null) {
      return _SoftNotice(text: tr('admin.courses_save_module_before_asset'));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResponsiveWrapGrid(
          minItemWidth: 190,
          maxColumns: 2,
          spacing: 8,
          runSpacing: 8,
          children: [
            Row(
              children: [
                Icon(_moduleIcon(currentModule.type), color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(_assetStatusLabel(currentModule))),
              ],
            ),
            Align(
              alignment: context.isCompactWidth
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: isUploading ? null : onUpload,
                icon: isUploading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_outlined),
                label: Text(tr('admin.courses_upload_asset')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.info,
                  side: const BorderSide(color: AppColors.info),
                ),
              ),
            ),
          ],
        ),
        if (isUploading && uploadProgress != null) ...[
          const SizedBox(height: 8),
          LinearProgressIndicator(value: uploadProgress!.clamp(0, 1)),
        ],
      ],
    );
  }
}

class _QuizDocumentEditor extends StatefulWidget {
  const _QuizDocumentEditor({
    super.key,
    required this.title,
    required this.quiz,
    required this.isSaving,
    required this.onSubmit,
    required this.onDelete,
  });

  final String title;
  final AdminQuizModel quiz;
  final bool isSaving;
  final Future<void> Function(_QuizFormResult result) onSubmit;
  final VoidCallback? onDelete;

  @override
  State<_QuizDocumentEditor> createState() => _QuizDocumentEditorState();
}

class _QuizDocumentEditorState extends State<_QuizDocumentEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _scoreController;
  late final List<_QuestionDraft> _questions;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _scoreController = TextEditingController(
      text: '${widget.quiz.minPassScore == 0 ? 80 : widget.quiz.minPassScore}',
    );
    _questions = widget.quiz.questions.isEmpty
        ? [_QuestionDraft()]
        : widget.quiz.questions.map(_QuestionDraft.fromModel).toList();
    if (_questions.isEmpty || !_questions.last.isBlank) {
      _questions.add(_QuestionDraft());
    }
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
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.title,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            if (widget.onDelete != null)
              IconButton(
                tooltip: tr('common.delete'),
                onPressed: widget.isSaving ? null : widget.onDelete,
                icon: const Icon(Icons.delete_outline, color: AppColors.error),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _scoreController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: tr('admin.courses_min_score')),
          validator: _number,
        ),
        const SizedBox(height: 12),
        for (var index = 0; index < _questions.length; index++)
          _DocumentQuestionEditor(
            index: index,
            draft: _questions[index],
            canRemove: _questions.length > 1,
            allowBlank: index == _questions.length - 1 && _questions.length > 1,
            onRemove: () => setState(() {
              _questions.removeAt(index).dispose();
              if (_questions.isEmpty) {
                _questions.add(_QuestionDraft());
              }
            }),
          ),
        _ResponsiveActionGroup(
          alignment: WrapAlignment.start,
          children: [
            FilledButton.icon(
              onPressed: widget.isSaving || _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(tr('admin.courses_add_question')),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  String? _number(String? value) {
    final parsed = int.tryParse(value ?? '');
    if (parsed == null || parsed < 0 || parsed > 100) {
      return tr('admin.courses_invalid_number');
    }
    return null;
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    final completedQuestions = _questions
        .where((question) => !question.isBlank)
        .toList(growable: false);
    if (completedQuestions.isEmpty) return;
    setState(() => _submitting = true);
    try {
      await widget.onSubmit(
        _QuizFormResult(
          minPassScore: int.parse(_scoreController.text),
          questions: [
            for (var index = 0; index < completedQuestions.length; index++)
              completedQuestions[index].toJson(orderIndex: index + 1),
          ],
        ),
      );
      if (!mounted) return;
      setState(() {
        if (_questions.isEmpty || !_questions.last.isBlank) {
          _questions.add(_QuestionDraft());
        }
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _DocumentQuestionEditor extends StatelessWidget {
  const _DocumentQuestionEditor({
    required this.index,
    required this.draft,
    required this.canRemove,
    required this.allowBlank,
    required this.onRemove,
  });

  final int index;
  final _QuestionDraft draft;
  final bool canRemove;
  final bool allowBlank;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.fromLTRB(0, 0, 0, 12),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: AppColors.divider.withValues(alpha: 0.75)),
      ),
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
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
            ),
          ],
        ),
        TextFormField(
          controller: draft.questionController,
          decoration: InputDecoration(
            labelText: tr('admin.courses_question_text'),
          ),
          validator: (value) => _required(value, draft),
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
    validator: required ? (value) => _required(value, draft) : null,
  );

  String? _required(String? value, _QuestionDraft draft) {
    if (allowBlank && draft.isBlank) return null;
    return value == null || value.trim().isEmpty
        ? tr('admin.courses_required')
        : null;
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: 0.12),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

class _EditorHero extends StatelessWidget {
  const _EditorHero({required this.hasCourse, required this.startCreate});

  final bool hasCourse;
  final bool startCreate;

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
          hasCourse
              ? tr('admin.courses_edit_title')
              : tr('admin.courses_create_title'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr('admin.courses_editor_subtitle'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.88),
          ),
        ),
        if (!hasCourse && startCreate) const SizedBox(height: 4),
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
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.2)),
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
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.divider.withValues(alpha: 0.55)),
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

  bool get isBlank =>
      questionController.text.trim().isEmpty &&
      optionAController.text.trim().isEmpty &&
      optionBController.text.trim().isEmpty &&
      optionCController.text.trim().isEmpty &&
      optionDController.text.trim().isEmpty;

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

String _modulePreviewMeta(AdminModuleModel module) {
  final duration = module.durationMinutes > 0
      ? tr(
          'admin.courses_preview_duration',
          namedArgs: {'minutes': '${module.durationMinutes}'},
        )
      : tr('admin.courses_preview_duration_missing');
  return module.needsAsset
      ? '$duration • ${_assetStatusLabel(module)}'
      : '$duration • ${tr('admin.courses_inline_content')}';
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
