import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/admin_pin_pad.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';

/// Admin course list — opens preview/edit flow per course.
class AdminCoursesView extends ConsumerStatefulWidget {
  const AdminCoursesView({super.key});

  @override
  ConsumerState<AdminCoursesView> createState() => _AdminCoursesViewState();
}

class _AdminCoursesViewState extends ConsumerState<AdminCoursesView> {
  final _searchController = TextEditingController();
  String? _statusFilter;
  bool _isSaving = false;

  AdminCoursesQuery get _query =>
      (search: _searchController.text.trim(), status: _statusFilter);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coursesAsync = ref.watch(adminCoursesProvider(_query));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.courses_title')),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSaving
            ? null
            : () => context.push(RoutePaths.adminCourseCreate),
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
                  onCreate: () => context.push(RoutePaths.adminCourseCreate),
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
                          onCreate: () =>
                              context.push(RoutePaths.adminCourseCreate),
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
                                  onOpen: () => context.push(
                                    RoutePaths.adminCourseDetailPath(course.id),
                                  ),
                                  onEdit: () => context.push(
                                    RoutePaths.adminCourseDetailPath(
                                      course.id,
                                      edit: true,
                                    ),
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
      return data['detail']?.toString() ?? tr('admin.courses_action_failed');
    }
    return tr('admin.courses_action_failed');
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Future<void> _deleteCourse(AdminCourseModel course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('admin.courses_delete_title')),
        content: Text(
          tr(
            'admin.courses_delete_message',
            namedArgs: {'title': course.title},
          ),
        ),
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
    if (confirmed != true) return;
    final currentContext = context;
    if (!currentContext.mounted) return;
    final stepUp = await ensureAdminStepUp(
      currentContext,
      ref.read(adminPinServiceProvider),
    );
    if (stepUp == null || !currentContext.mounted) return;
    await _runAction(
      () => ref
          .read(adminRepositoryProvider)
          .deleteAdminCourse(course.id, stepUpToken: stepUp),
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
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final AdminCourseModel course;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(context.isCompactWidth ? 18 : 24);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: radius,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.surface, AppColors.backgroundWarm],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: radius,
            border: Border.all(
              color: AppColors.divider.withValues(alpha: 0.85),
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
                      ),
                    ),
                  ),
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
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: Text(tr('admin.preview_mode')),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    TextButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: AppColors.error,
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
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(tr('admin.edit')),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
      ),
      child: Text(
        course.isPublished
            ? tr('admin.courses_published')
            : tr('admin.courses_draft'),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: Text(tr('common.retry'))),
      ],
    ),
  );
}

class _EmptyCourses extends StatelessWidget {
  const _EmptyCourses({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        Text(tr('admin.courses_empty'), textAlign: TextAlign.center),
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
