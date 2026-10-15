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
      title: 'Supprimer « ${course.title} » ?',
      message: '${course.sectionCount} sections et ${course.moduleCount} modules seront supprimés.',
      danger: true,
      confirmLabel: 'Supprimer le cours',
    );
    if (!ok || !mounted) return;
    final token = await hqStepUp(context, ref, title: 'Supprimer le cours');
    if (token == null || !mounted) return;
    setState(() => _busyId = course.id);
    try {
      await ref.read(adminRepositoryProvider).deleteAdminCourse(course.id, stepUpToken: token);
      ref.invalidate(adminCoursesProvider);
      if (mounted) showMaquetteToast(context, 'Cours supprimé.', icon: Icons.delete_outline);
    } catch (e) {
      if (mounted) showMaquetteToast(context, 'Suppression impossible : $e', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminCoursesProvider(_query));
    final courses = async.valueOrNull ?? const <AdminCourseModel>[];
    return NeoPageScaffold(
      eyebrow: 'Contenus',
      title: 'Cours et modules',
      subtitle: async.hasValue ? '${courses.length} cours · ${courses.where((c) => c.isPublished).length} publiés' : null,
      navIndex: 0,
      onRefresh: () async {
        ref.invalidate(adminCoursesProvider);
        await ref.read(adminCoursesProvider(_query).future);
      },
      actions: [NeoIconButton(icon: Icons.add, tooltip: 'Créer un cours', onTap: () => context.push(RoutePaths.adminCourseCreate))],
      children: [
        NeoSearchField(hint: 'Titre du cours…', onChanged: (v) => setState(() => _search = v.trim())),
        NeoFilterChips<String?>(
          value: _status,
          options: const {null: 'Tous', 'published': 'Publiés', 'draft': 'Brouillons'},
          onChanged: (v) => setState(() => _status = v),
        ),
        if (async.isLoading && courses.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && courses.isEmpty)
          NeoErrorState(message: '${async.error}', onRetry: () => ref.invalidate(adminCoursesProvider))
        else if (courses.isEmpty)
          NeoEmptyState(
            icon: Icons.menu_book_outlined,
            title: 'Aucun cours',
            message: 'Créez le premier cours du cursus.',
            action: LedgeButton(
              icon: Icons.add,
              label: 'Créer un cours',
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
                        icon: course.isCertificationCourse ? Icons.workspace_premium : Icons.menu_book,
                        iconColor: course.isPublished ? NeoColors.green : NeoColors.primary,
                        background: course.isPublished ? NeoColors.greenSoft : NeoColors.blueSoft,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(course.title, style: NeoText.strong),
                            if (course.description.isNotEmpty) Text(course.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: NeoText.muted),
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
                      NeoStatusPill(label: course.isPublished ? 'Publié' : 'Brouillon', tone: course.isPublished ? NeoTone.success : NeoTone.warning),
                      NeoStatusPill(label: '${course.sectionCount} sections · ${course.moduleCount} modules', tone: NeoTone.neutral),
                      if (course.isCertificationCourse) const NeoStatusPill(label: 'Certifiant', tone: NeoTone.info),
                      if (course.requiredForMentorCertification) const NeoStatusPill(label: 'Requis pour être mentore', tone: NeoTone.info),
                      NeoStatusPill(label: 'Réussite ${course.minPassScore}% · ${course.rewardGerms} Germs', tone: NeoTone.neutral),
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
                        NeoChip(label: 'Aperçu', icon: Icons.visibility_outlined, compact: true, onTap: () => context.push(RoutePaths.adminCourseDetailPath(course.id))),
                        NeoChip(label: 'Modifier', icon: Icons.edit_outlined, compact: true, onTap: () => context.push(RoutePaths.adminCourseDetailPath(course.id, edit: true))),
                        NeoChip(label: 'Supprimer', icon: Icons.delete_outline, compact: true, signal: true, onTap: () => _delete(course)),
                      ],
                    ),
                ],
              ),
            ),
      ],
    );
  }
}
