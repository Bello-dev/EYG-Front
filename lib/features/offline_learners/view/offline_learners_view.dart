import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/core/theme/app_text_styles.dart';
import 'package:mentor_her/features/offline_learners/model/offline_learner_model.dart';
import 'package:mentor_her/features/trainning/providers/training_provider.dart';
import 'package:mentor_her/repositories/offline_learners_repository.dart';
import 'package:url_launcher/url_launcher.dart';

class OfflineLearnersView extends ConsumerWidget {
  const OfflineLearnersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncLearners = ref.watch(offlineLearnersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('offline_learners.title')),
        backgroundColor: AppColors.primaryDeep,
        foregroundColor: AppColors.white,
      ),
      body: asyncLearners.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
          ),
        ),
        data: (learners) {
          if (learners.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr('offline_learners.empty'),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () =>
                          context.push(RoutePaths.offlineLearnerCreate),
                      icon: const Icon(Icons.person_add_alt_1),
                      label: Text(tr('offline_learners.create')),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(offlineLearnersProvider),
            child: ResponsivePageScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: () =>
                        context.push(RoutePaths.offlineLearnerCreate),
                    icon: const Icon(Icons.person_add_alt_1),
                    label: Text(tr('offline_learners.create')),
                  ),
                  const SizedBox(height: 20),
                  ...learners.asMap().entries.map((entry) {
                    final learner = entry.value;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: entry.key == learners.length - 1 ? 0 : 1,
                      ),
                      child: Material(
                        color: AppColors.surface,
                        child: InkWell(
                          onTap: () => context.push(
                            RoutePaths.offlineLearnerDetailPath(learner.id),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: AppColors.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  child: Text(
                                    learner.fullName.isNotEmpty
                                        ? learner.fullName[0].toUpperCase()
                                        : '?',
                                    style: AppTextStyles.titleMedium.copyWith(
                                      color: AppColors.primaryDeep,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        learner.fullName,
                                        style: AppTextStyles.titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${learner.role} · ${learner.progressPercent}% · '
                                        '${learner.completedModules}/${learner.totalModules}',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      if (learner.hasCertificate)
                                        Text(
                                          tr('offline_learners.certified'),
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                                color: AppColors.success,
                                              ),
                                        ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

}

/// Full-page creation flow for an offline-managed account.
class OfflineLearnerCreateView extends ConsumerStatefulWidget {
  const OfflineLearnerCreateView({super.key});

  @override
  ConsumerState<OfflineLearnerCreateView> createState() =>
      _OfflineLearnerCreateViewState();
}

class _OfflineLearnerCreateViewState
    extends ConsumerState<OfflineLearnerCreateView> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  String _role = 'MENTEE';
  String? _courseId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(trainingProvider.notifier).loadCourses();
    });
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_firstNameController.text.trim().isEmpty ||
        _lastNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('offline_learners.required'))));
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(offlineLearnersRepositoryProvider)
          .create(
            firstName: _firstNameController.text.trim(),
            lastName: _lastNameController.text.trim(),
            role: _role,
            courseId: _courseId,
          );
      ref.invalidate(offlineLearnersProvider);
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('offline_learners.create_error'))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(trainingProvider).courses;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('offline_learners.create')),
        backgroundColor: AppColors.primaryDeep,
        foregroundColor: AppColors.white,
      ),
      body: ResponsiveScrollPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('offline_learners.create'),
              style: AppTextStyles.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              tr('offline_learners.create_subtitle'),
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _firstNameController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: tr('offline_learners.first_name'),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _lastNameController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: tr('offline_learners.last_name'),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: InputDecoration(
                labelText: tr('offline_learners.role'),
              ),
              items: [
                DropdownMenuItem(
                  value: 'MENTEE',
                  child: Text(tr('offline_learners.role_mentee')),
                ),
                DropdownMenuItem(
                  value: 'MENTOR',
                  child: Text(tr('offline_learners.role_mentor')),
                ),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _role = value!),
            ),
            if (courses.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _courseId,
                decoration: InputDecoration(
                  labelText: tr('offline_learners.course'),
                ),
                items: courses
                    .map(
                      (course) => DropdownMenuItem(
                        value: course.id,
                        child: Text(
                          course.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _courseId = value),
              ),
            ],
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _busy ? null : _create,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(tr('common.save')),
            ),
          ],
        ),
      ),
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
  final TextEditingController _scoreCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _scoreCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncLearner = ref.watch(offlineLearnerDetailProvider(widget.userId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('offline_learners.detail_title')),
        backgroundColor: AppColors.primaryDeep,
        foregroundColor: AppColors.white,
      ),
      body: asyncLearner.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (learner) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(learner.fullName, style: AppTextStyles.headlineSmall),
            const SizedBox(height: 4),
            Text(
              '${learner.role} · ${learner.courseTitle}',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: learner.totalModules == 0
                  ? 0
                  : learner.progressPercent / 100,
              minHeight: 8,
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'offline_learners.progress_label',
                namedArgs: {
                  'percent': '${learner.progressPercent}',
                  'done': '${learner.completedModules}',
                  'total': '${learner.totalModules}',
                },
              ),
            ),
            const SizedBox(height: 24),
            Text(
              tr('offline_learners.record_progress'),
              style: AppTextStyles.titleMedium,
            ),
            const SizedBox(height: 8),
            if (learner.incompleteModules.isEmpty)
              Text(tr('offline_learners.no_modules_left'))
            else
              ...learner.incompleteModules.map(
                (module) => CheckboxListTile(
                  value: _selectedModules.contains(module.id),
                  title: Text(module.title),
                  subtitle: module.sectionTitle.isEmpty
                      ? null
                      : Text(module.sectionTitle),
                  onChanged: _busy
                      ? null
                      : (checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedModules.add(module.id);
                            } else {
                              _selectedModules.remove(module.id);
                            }
                          });
                        },
                ),
              ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed:
                  _busy || _selectedModules.isEmpty || learner.courseId == null
                  ? null
                  : () => _saveProgress(learner),
              child: Text(tr('offline_learners.save_progress')),
            ),
            const SizedBox(height: 28),
            Text(
              tr('offline_learners.final_exam'),
              style: AppTextStyles.titleMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _scoreCtrl,
              keyboardType: TextInputType.number,
              enabled: !learner.finalQuizPassed && !_busy,
              decoration: InputDecoration(
                labelText: tr('offline_learners.score_percent'),
                hintText: '0-100',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed:
                  _busy || learner.finalQuizPassed || learner.courseId == null
                  ? null
                  : () => _saveExam(learner),
              child: Text(tr('offline_learners.submit_exam')),
            ),
            if (learner.hasCertificate) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: learner.certificateUrl.isEmpty
                    ? null
                    : () => _openCertificate(learner.certificateUrl),
                icon: const Icon(Icons.workspace_premium_outlined),
                label: Text(tr('offline_learners.open_certificate')),
              ),
            ],
          ],
        ),
      ),
    );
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
      ref
        ..invalidate(offlineLearnerDetailProvider(widget.userId))
        ..invalidate(offlineLearnersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('offline_learners.progress_saved'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveExam(OfflineLearnerModel learner) async {
    final score = int.tryParse(_scoreCtrl.text.trim());
    if (score == null || score < 0 || score > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('offline_learners.invalid_score'))),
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
      ref
        ..invalidate(offlineLearnerDetailProvider(widget.userId))
        ..invalidate(offlineLearnersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updated.hasCertificate
                  ? tr('offline_learners.exam_passed')
                  : tr('offline_learners.exam_failed'),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openCertificate(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
