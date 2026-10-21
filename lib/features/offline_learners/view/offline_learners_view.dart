import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../../repositories/offline_learners_repository.dart';
import '../../admin/services/certificate_download.dart';
import '../../trainning/providers/training_provider.dart';
import '../model/offline_learner_model.dart';

String _roleLabel(String role) => role == 'MENTOR'
    ? tr('offline_learners.role_mentor')
    : tr('offline_learners.role_mentee');

class OfflineLearnersView extends ConsumerWidget {
  const OfflineLearnersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncLearners = ref.watch(offlineLearnersProvider);
    final learners = asyncLearners.valueOrNull ?? const <OfflineLearnerModel>[];
    final certified = learners.where((l) => l.hasCertificate).length;
    return NeoPageScaffold(
      eyebrow: tr('offline_learners.short_title'),
      title: tr('offline_learners.title'),
      subtitle: tr('offline_learners.entry_subtitle'),
      navIndex: 2,
      onRefresh: () async {
        ref.invalidate(offlineLearnersProvider);
        await ref.read(offlineLearnersProvider.future);
      },
      actions: [
        NeoIconButton(
          icon: Icons.person_add_alt_1,
          tooltip: tr('offline_learners.create'),
          onTap: () => context.push(RoutePaths.offlineLearnerCreate),
        ),
      ],
      children: [
        if (asyncLearners.isLoading && learners.isEmpty)
          const NeoLoadingState()
        else if (asyncLearners.hasError && learners.isEmpty)
          NeoErrorState(
            message: '${asyncLearners.error}',
            onRetry: () => ref.invalidate(offlineLearnersProvider),
          )
        else if (learners.isEmpty)
          NeoEmptyState(
            icon: Icons.cloud_off_outlined,
            title: tr('offline_learners.empty'),
            message: tr('offline_learners.create_subtitle'),
            action: LedgeButton(
              icon: Icons.person_add_alt_1,
              label: tr('offline_learners.create'),
              color: NeoColors.primary,
              ledge: NeoColors.ledgeBlue,
              onPressed: () => context.push(RoutePaths.offlineLearnerCreate),
            ),
          )
        else ...[
          NeoStatGrid(
            columns: 3,
            tiles: [
              NeoStatTile(
                value: '${learners.length}',
                label: tr('offline_learners.learners'),
                icon: Icons.groups_2_outlined,
              ),
              NeoStatTile(
                value:
                    '${learners.isEmpty ? 0 : (learners.fold<int>(0, (s, l) => s + l.progressPercent) / learners.length).round()}%',
                label: tr('offline_learners.average_progress'),
                color: NeoColors.green,
                icon: Icons.trending_up,
              ),
              NeoStatTile(
                value: '$certified',
                label: tr('offline_learners.certified'),
                color: NeoColors.amber,
                icon: Icons.workspace_premium_outlined,
              ),
            ],
          ),
          NeoCard(
            child: Column(
              children: [
                for (var i = 0; i < learners.length; i++)
                  NeoListRow(
                    leading: NeoInitials(
                      learners[i].fullName,
                      photoUrl: learners[i].photoUrl,
                    ),
                    title: learners[i].fullName,
                    subtitle: [
                      _roleLabel(learners[i].role),
                      if (learners[i].courseTitle.isNotEmpty)
                        learners[i].courseTitle,
                      '${learners[i].completedModules}/${learners[i].totalModules} modules',
                    ].join(' · '),
                    trailing: learners[i].hasCertificate
                        ? NeoStatusPill(
                            label: tr('offline_learners.certified'),
                            tone: NeoTone.success,
                          )
                        : NeoStatusPill(
                            label: '${learners[i].progressPercent}%',
                            tone: NeoTone.info,
                          ),
                    showDivider: i < learners.length - 1,
                    onTap: () => context.push(
                      RoutePaths.offlineLearnerDetailPath(learners[i].id),
                    ),
                  ),
              ],
            ),
          ),
          LedgeButton(
            expand: true,
            icon: Icons.person_add_alt_1,
            label: tr('offline_learners.create'),
            color: NeoColors.primary,
            ledge: NeoColors.ledgeBlue,
            onPressed: () => context.push(RoutePaths.offlineLearnerCreate),
          ),
        ],
      ],
    );
  }
}

/// Création d’un compte hors ligne.
class OfflineLearnerCreateView extends ConsumerStatefulWidget {
  const OfflineLearnerCreateView({super.key});

  @override
  ConsumerState<OfflineLearnerCreateView> createState() =>
      _OfflineLearnerCreateViewState();
}

class _OfflineLearnerCreateViewState
    extends ConsumerState<OfflineLearnerCreateView> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  String _role = 'MENTEE';
  String? _courseId;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(trainingProvider.notifier).loadCourses(),
    );
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_firstName.text.trim().isEmpty || _lastName.text.trim().isEmpty) {
      setState(() => _error = tr('offline_learners.required'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(offlineLearnersRepositoryProvider)
          .create(
            firstName: _firstName.text.trim(),
            lastName: _lastName.text.trim(),
            role: _role,
            courseId: _courseId,
          );
      ref.invalidate(offlineLearnersProvider);
      if (mounted) {
        showMaquetteToast(
          context,
          tr('offline_learners.created'),
          icon: Icons.person_add_alt_1,
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = '${tr('offline_learners.create_error')} ($e)');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(trainingProvider).courses;
    return NeoPageScaffold(
      eyebrow: tr('offline_learners.short_title'),
      title: tr('offline_learners.create'),
      subtitle: tr('offline_learners.create_subtitle'),
      navIndex: 2,
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NeoTextField(
                controller: _firstName,
                label: tr('offline_learners.first_name'),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 10),
              NeoTextField(
                controller: _lastName,
                label: tr('offline_learners.last_name'),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 10),
              NeoFieldLabel(tr('offline_learners.role')),
              NeoSegmented<String>(
                value: _role,
                options: {
                  'MENTEE': tr('offline_learners.role_mentee'),
                  'MENTOR': tr('offline_learners.role_mentor'),
                },
                onChanged: (v) => setState(() => _role = v),
              ),
              if (courses.isNotEmpty) ...[
                const SizedBox(height: 10),
                NeoDropdown<String?>(
                  label: tr('offline_learners.course'),
                  value: _courseId,
                  items: [null, ...courses.map((c) => c.id)],
                  labelBuilder: (id) => id == null
                      ? tr('offline_learners.no_course_yet')
                      : courses.firstWhere((c) => c.id == id).title,
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _courseId = v),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                NeoStatusPill(label: _error!, tone: NeoTone.danger),
              ],
              const SizedBox(height: 16),
              LedgeButton(
                expand: true,
                icon: Icons.check,
                label: _busy ? '…' : tr('common.save'),
                color: NeoColors.primary,
                ledge: NeoColors.ledgeBlue,
                onPressed: _busy ? () {} : _create,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class OfflineLearnerDetailView extends ConsumerStatefulWidget {
  const OfflineLearnerDetailView({required this.userId, super.key});

  final String userId;

  @override
  ConsumerState<OfflineLearnerDetailView> createState() =>
      _OfflineLearnerDetailViewState();
}

class _OfflineLearnerDetailViewState
    extends ConsumerState<OfflineLearnerDetailView> {
  final Set<String> _selectedModules = {};
  final _score = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _score.dispose();
    super.dispose();
  }

  void _refresh() {
    ref
      ..invalidate(offlineLearnerDetailProvider(widget.userId))
      ..invalidate(offlineLearnersProvider);
  }

  Future<void> _saveProgress(OfflineLearnerModel learner) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(offlineLearnersRepositoryProvider)
          .recordProgress(
            userId: learner.id,
            courseId: learner.courseId!,
            moduleIds: _selectedModules.toList(),
          );
      _selectedModules.clear();
      _refresh();
      if (mounted) {
        showMaquetteToast(
          context,
          tr('offline_learners.progress_saved'),
          icon: Icons.task_alt,
        );
      }
    } catch (e) {
      if (mounted) showMaquetteToast(context, '$e', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveExam(OfflineLearnerModel learner) async {
    final score = int.tryParse(_score.text.trim());
    if (score == null || score < 0 || score > 100) {
      showMaquetteToast(
        context,
        tr('offline_learners.invalid_score'),
        icon: Icons.info_outline,
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final updated = await ref
          .read(offlineLearnersRepositoryProvider)
          .recordFinalExam(
            userId: learner.id,
            courseId: learner.courseId!,
            scorePercent: score,
          );
      _refresh();
      if (mounted) {
        showMaquetteToast(
          context,
          updated.hasCertificate
              ? tr('offline_learners.exam_passed')
              : tr('offline_learners.exam_failed'),
          icon: updated.hasCertificate
              ? Icons.workspace_premium
              : Icons.info_outline,
        );
      }
    } catch (e) {
      if (mounted) showMaquetteToast(context, '$e', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncLearner = ref.watch(offlineLearnerDetailProvider(widget.userId));
    final learner = asyncLearner.valueOrNull;
    return NeoPageScaffold(
      eyebrow: tr('offline_learners.short_title'),
      title: learner?.fullName ?? tr('offline_learners.detail_title'),
      subtitle: learner == null
          ? null
          : [
              _roleLabel(learner.role),
              if (learner.courseTitle.isNotEmpty) learner.courseTitle,
            ].join(' · '),
      navIndex: 2,
      onRefresh: () async {
        _refresh();
        await ref.read(offlineLearnerDetailProvider(widget.userId).future);
      },
      children: [
        if (learner == null && asyncLearner.hasError)
          NeoErrorState(message: '${asyncLearner.error}', onRetry: _refresh)
        else if (learner == null)
          const NeoLoadingState()
        else ...[
          NeoCard(
            child: Row(
              children: [
                NeoInitials(
                  learner.fullName,
                  photoUrl: learner.photoUrl,
                  size: 52,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(learner.fullName, style: NeoText.heading),
                      const SizedBox(height: 4),
                      Text(_roleLabel(learner.role), style: NeoText.muted),
                    ],
                  ),
                ),
              ],
            ),
          ),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(
                  tr('offline_learners.progress_title'),
                  icon: Icons.trending_up,
                  trailing: Text(
                    '${learner.progressPercent}%',
                    style: NeoText.heading.copyWith(color: NeoColors.primary),
                  ),
                ),
                const SizedBox(height: 8),
                NeoBar3DTrack(
                  progress: learner.progressPercent / 100,
                  color: NeoColors.primary,
                ),
                const SizedBox(height: 6),
                Text(
                  tr(
                    'offline_learners.progress_label',
                    namedArgs: {
                      'percent': '${learner.progressPercent}',
                      'done': '${learner.completedModules}',
                      'total': '${learner.totalModules}',
                    },
                  ),
                  style: NeoText.muted,
                ),
                if (learner.managedByName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    tr(
                      'offline_learners.managed_by',
                      namedArgs: {'name': learner.managedByName},
                    ),
                    style: NeoText.muted,
                  ),
                ],
              ],
            ),
          ),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(
                  tr('offline_learners.record_progress'),
                  icon: Icons.checklist,
                ),
                const SizedBox(height: 8),
                if (learner.courseId == null)
                  Text(
                    tr('offline_learners.no_course_linked'),
                    style: NeoText.muted,
                  )
                else if (learner.incompleteModules.isEmpty)
                  Text(
                    tr('offline_learners.no_modules_left'),
                    style: NeoText.muted.copyWith(color: NeoColors.green),
                  )
                else ...[
                  for (final module in learner.incompleteModules)
                    NeoCheckTile(
                      label: module.title,
                      subtitle: module.sectionTitle,
                      value: _selectedModules.contains(module.id),
                      onChanged: _busy
                          ? (_) {}
                          : (v) => setState(
                              () => v
                                  ? _selectedModules.add(module.id)
                                  : _selectedModules.remove(module.id),
                            ),
                    ),
                  const SizedBox(height: 8),
                  LedgeButton(
                    expand: true,
                    icon: Icons.save_outlined,
                    label: _selectedModules.isEmpty
                        ? tr('offline_learners.save_progress')
                        : '${tr('offline_learners.save_progress')} (${_selectedModules.length})',
                    color: _selectedModules.isEmpty
                        ? NeoColors.faint
                        : NeoColors.primary,
                    ledge: _selectedModules.isEmpty
                        ? NeoColors.ledge
                        : NeoColors.ledgeBlue,
                    onPressed: _busy || _selectedModules.isEmpty
                        ? () {}
                        : () => _saveProgress(learner),
                  ),
                ],
              ],
            ),
          ),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(
                  tr('offline_learners.final_exam'),
                  icon: Icons.quiz_outlined,
                ),
                const SizedBox(height: 8),
                if (learner.finalQuizPassed)
                  NeoStatusPill(
                    label: tr('offline_learners.final_exam_passed'),
                    tone: NeoTone.success,
                  )
                else if (learner.courseId == null)
                  const Text(
                    'Associez un cours pour noter l’examen.',
                    style: NeoText.muted,
                  )
                else ...[
                  if (!learner.finalQuizUnlocked &&
                      learner.minGlobalProgress > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        tr(
                          'offline_learners.exam_unlock_at',
                          namedArgs: {
                            'percent': '${learner.minGlobalProgress}',
                          },
                        ),
                        style: NeoText.muted,
                      ),
                    ),
                  NeoTextField(
                    controller: _score,
                    label: tr('offline_learners.score_percent'),
                    hint: '0-100',
                    keyboard: TextInputType.number,
                    enabled: !_busy,
                  ),
                  const SizedBox(height: 10),
                  LedgeButton(
                    expand: true,
                    icon: Icons.send,
                    label: tr('offline_learners.submit_exam'),
                    onPressed: _busy ? () {} : () => _saveExam(learner),
                  ),
                ],
                if (learner.hasCertificate) ...[
                  const SizedBox(height: 12),
                  LedgeButton(
                    expand: true,
                    icon: Icons.workspace_premium_outlined,
                    label: tr('offline_learners.open_certificate'),
                    color: NeoColors.green,
                    ledge: NeoColors.ledgeGreen,
                    onPressed: learner.certificateUrl.isEmpty
                        ? () {}
                        : () async {
                            try {
                              final location = await downloadCertificate(
                                url: learner.certificateUrl,
                                filename:
                                    'Omundu_certificat_${learner.fullName}.pdf',
                              );
                              if (context.mounted) {
                                showMaquetteToast(
                                  context,
                                  tr(
                                    'training.saved_to',
                                    namedArgs: {'location': location},
                                  ),
                                  icon: Icons.download_done,
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                showMaquetteToast(
                                  context,
                                  tr(
                                    'offline_learners.download_failed',
                                    namedArgs: {'error': '$e'},
                                  ),
                                  icon: Icons.error_outline,
                                );
                              }
                            }
                          },
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
