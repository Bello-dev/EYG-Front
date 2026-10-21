import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../hq_common.dart';

/// Contenus de formation : liste, création, aperçu, édition, suppression.
class HqCoursesView extends ConsumerStatefulWidget {
  const HqCoursesView({super.key});

  @override
  ConsumerState<HqCoursesView> createState() => _HqCoursesViewState();
}

class _HqCoursesViewState extends ConsumerState<HqCoursesView> {
  var _search = '';
  String? _status;
  String? _busyId;

  AdminCoursesQuery get _query => (search: _search, status: _status);

  Future<void> _delete(AdminCourseModel course) async {
    final ok = await showNeoConfirm(
      context,
      title: context.tr(
        'admin.courses_delete_named_title',
        namedArgs: {'title': course.title},
      ),
      message: context.tr(
        'admin.courses_delete_counts',
        namedArgs: {
          'sections': '${course.sectionCount}',
          'modules': '${course.moduleCount}',
        },
      ),
      danger: true,
      confirmLabel: context.tr('admin.courses_delete_confirm'),
    );
    if (!ok || !mounted) return;
    final token = await hqStepUp(
      context,
      ref,
      title: context.tr('admin.courses_delete_confirm'),
    );
    if (token == null || !mounted) return;
    setState(() => _busyId = course.id);
    try {
      await ref
          .read(adminRepositoryProvider)
          .deleteAdminCourse(course.id, stepUpToken: token);
      ref.invalidate(adminCoursesProvider);
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr('admin.courses_deleted'),
          icon: Icons.delete_outline,
        );
      }
    } catch (e) {
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr('admin.courses_delete_failed', namedArgs: {'error': '$e'}),
          icon: Icons.error_outline,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminCoursesProvider(_query));
    final courses = async.valueOrNull ?? const <AdminCourseModel>[];
    return NeoPageScaffold(
      eyebrow: context.tr('admin.courses_eyebrow'),
      title: context.tr('admin.courses_title'),
      subtitle: async.hasValue
          ? context.tr(
              'admin.courses_summary',
              namedArgs: {
                'courses': '${courses.length}',
                'published': '${courses.where((c) => c.isPublished).length}',
              },
            )
          : null,
      navIndex: 0,
      onRefresh: () async {
        ref.invalidate(adminCoursesProvider);
        await ref.read(adminCoursesProvider(_query).future);
      },
      actions: [
        NeoIconButton(
          icon: Icons.add,
          tooltip: context.tr('admin.courses_create'),
          onTap: () => context.push(RoutePaths.adminCourseCreate),
        ),
      ],
      children: [
        NeoSearchField(
          hint: context.tr('admin.courses_search_hint'),
          onChanged: (v) => setState(() => _search = v.trim()),
        ),
        NeoFilterChips<String?>(
          value: _status,
          options: {
            null: context.tr('admin.courses_all_statuses'),
            'published': context.tr('admin.courses_published'),
            'draft': context.tr('admin.courses_draft'),
          },
          onChanged: (v) => setState(() => _status = v),
        ),
        if (async.isLoading && courses.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && courses.isEmpty)
          NeoErrorState(
            message: '${async.error}',
            onRetry: () => ref.invalidate(adminCoursesProvider),
          )
        else if (courses.isEmpty)
          NeoEmptyState(
            icon: Icons.menu_book_outlined,
            title: context.tr('admin.courses_empty_title'),
            message: context.tr('admin.courses_empty'),
            action: LedgeButton(
              icon: Icons.add,
              label: context.tr('admin.courses_create'),
              color: NeoColors.primary,
              ledge: NeoColors.ledgeBlue,
              onPressed: () => context.push(RoutePaths.adminCourseCreate),
            ),
          )
        else
          for (final course in courses)
            NeoCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MaquetteDrawerIconBadge(
                        icon: course.isCertificationCourse
                            ? Icons.workspace_premium
                            : Icons.menu_book,
                        iconColor: course.isPublished
                            ? NeoColors.green
                            : NeoColors.primary,
                        background: course.isPublished
                            ? NeoColors.greenSoft
                            : NeoColors.blueSoft,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(course.title, style: NeoText.strong),
                            if (course.description.isNotEmpty)
                              Text(
                                course.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: NeoText.muted,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      NeoStatusPill(
                        label: course.isPublished
                            ? context.tr('admin.courses_published')
                            : context.tr('admin.courses_draft'),
                        tone: course.isPublished
                            ? NeoTone.success
                            : NeoTone.warning,
                      ),
                      NeoStatusPill(
                        label: context.tr(
                          'admin.courses_structure_count',
                          namedArgs: {
                            'sections': '${course.sectionCount}',
                            'modules': '${course.moduleCount}',
                          },
                        ),
                      ),
                      if (course.isCertificationCourse)
                        NeoStatusPill(
                          label: context.tr('admin.courses_certification'),
                          tone: NeoTone.info,
                        ),
                      if (course.requiredForMentorCertification)
                        NeoStatusPill(
                          label: context.tr(
                            'admin.courses_required_for_mentor',
                          ),
                          tone: NeoTone.info,
                        ),
                      NeoStatusPill(
                        label: context.tr(
                          'admin.courses_pass_reward',
                          namedArgs: {
                            'score': '${course.minPassScore}',
                            'reward': '${course.rewardGerms}',
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_busyId == course.id)
                    const LinearProgressIndicator(minHeight: 3)
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        NeoChip(
                          label: context.tr('admin.courses_preview'),
                          icon: Icons.visibility_outlined,
                          compact: true,
                          onTap: () => context.push(
                            RoutePaths.adminCourseDetailPath(course.id),
                          ),
                        ),
                        NeoChip(
                          label: context.tr('common.edit'),
                          icon: Icons.edit_outlined,
                          compact: true,
                          onTap: () => context.push(
                            RoutePaths.adminCourseDetailPath(
                              course.id,
                              edit: true,
                            ),
                          ),
                        ),
                        NeoChip(
                          label: context.tr('common.delete'),
                          icon: Icons.delete_outline,
                          compact: true,
                          signal: true,
                          onTap: () => _delete(course),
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
