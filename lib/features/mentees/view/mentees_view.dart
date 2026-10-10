import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/layout/responsive.dart';
import 'package:omundu/core/router/app_router.dart';
import 'package:omundu/core/theme/app_colors.dart';
import 'package:omundu/core/theme/app_text_styles.dart';
import 'package:omundu/features/home/widgets/app_header.dart';
import 'package:omundu/features/mentees/model/mentee_model.dart';
import 'package:omundu/features/mentees/widgets/new_mentee_modal.dart';
import 'package:omundu/features/mentorship/providers/mentorship_provider.dart';
import 'package:omundu/features/offline_learners/model/offline_learner_model.dart';
import 'package:omundu/features/reporting/model/report_model.dart';
import 'package:omundu/features/reporting/providers/reporting_provider.dart';
import 'package:omundu/features/reporting/widgets/session_proofs.dart';
import 'package:omundu/repositories/offline_learners_repository.dart';

class MenteesView extends StatefulWidget {
  const MenteesView({super.key});

  @override
  State<MenteesView> createState() => _MenteesViewState();
}

class _MenteesViewState extends State<MenteesView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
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
      child: SafeArea(
        child: Column(
          children: [
            const AppHeader(),
            Container(
              width: double.infinity,
              height: 56,
              margin: const EdgeInsets.only(top: 8, bottom: 12),
              padding: EdgeInsets.symmetric(
                horizontal: context.pageHorizontalPadding,
              ),
              color: AppColors.primaryDeep,
              child: TabBar(
                controller: _tabController,
                indicator: const UnderlineTabIndicator(
                  borderSide: BorderSide(color: AppColors.white, width: 3),
                ),
                indicatorSize: TabBarIndicatorSize.label,
                labelColor: AppColors.white,
                unselectedLabelColor: AppColors.white.withValues(alpha: 0.68),
                labelStyle: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: AppColors.white,
                ),
                unselectedLabelStyle: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.white.withValues(alpha: 0.68),
                ),
                dividerColor: Colors.transparent,
                padding: EdgeInsets.zero,
                labelPadding: EdgeInsets.zero,
                tabs: [
                  Tab(text: tr('mentees.tab_management')),
                  Tab(text: tr('mentees.tab_past_sessions')),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const BouncingScrollPhysics(),
                children: const [
                  MenteesManagementTab(),
                  MenteesPastSessionsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class MenteesManagementTab extends ConsumerStatefulWidget {
  const MenteesManagementTab({super.key});

  @override
  ConsumerState<MenteesManagementTab> createState() =>
      _MenteesManagementTabState();
}

class _MenteesManagementTabState extends ConsumerState<MenteesManagementTab> {
  String? _expandedMenteeId;
  final Set<String> _selectedMenteeIds = <String>{};

  /// userId → module ids marked complete for this session
  final Map<String, Set<String>> _sessionModuleIdsByUserId = {};
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isOnline = false;
  bool _isSavingProgress = false;
  final TextEditingController _notesController = TextEditingController();
  final List<XFile> _proofs = [];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(mentorshipProvider.notifier).loadMentees();
      ref.read(reportingProvider.notifier).loadMyReports();
      ref.invalidate(offlineLearnersProvider);
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _showAddMenteeDialog() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const NewMenteeModal(),
    );

    if (created == true && mounted) {
      await ref.read(mentorshipProvider.notifier).loadMentees();
    }
  }

  List<MenteeModel> _selectedOfflineMentees(List<MenteeModel> mentees) =>
      mentees
          .where(
            (m) =>
                _selectedMenteeIds.contains(m.id) &&
                m.isOfflineManaged &&
                (m.userId ?? '').isNotEmpty,
          )
          .toList();

  OfflineLearnerModel? _offlineForMentee(
    MenteeModel mentee,
    List<OfflineLearnerModel> offlineLearners,
  ) {
    final userId = mentee.userId;
    if (userId == null || userId.isEmpty) return null;
    for (final learner in offlineLearners) {
      if (learner.id == userId) return learner;
    }
    return null;
  }

  void _toggleModule(String userId, String moduleId, bool selected) {
    setState(() {
      final modules = _sessionModuleIdsByUserId.putIfAbsent(
        userId,
        () => <String>{},
      );
      if (selected) {
        modules.add(moduleId);
      } else {
        modules.remove(moduleId);
      }
    });
  }

  Future<void> _submitSessionReport(
    List<MenteeModel> mentees,
    List<OfflineLearnerModel> offlineLearners,
  ) async {
    if (_selectedMenteeIds.isEmpty || _isSavingProgress) {
      return;
    }

    final selectedMentees = mentees
        .where((mentee) => _selectedMenteeIds.contains(mentee.id))
        .toList();
    final offlinePresent = _selectedOfflineMentees(selectedMentees);
    final reportDate = _selectedDate ?? DateTime.now();
    setState(() => _isSavingProgress = true);
    var proofKeys = <String>[];
    try {
      final repo = ref.read(reportRepositoryProvider);
      proofKeys = [
        for (final file in _proofs)
          await repo.uploadSessionProof(
            bytes: await file.readAsBytes(),
            filename: file.name,
            mimeType: sessionProofMimeType(file.name),
          ),
      ];
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSavingProgress = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    if (!mounted) return;
    final sessionNotes = _notesController.text.trim();
    final sessionLabel = _isOnline
        ? tr('mentees.online')
        : tr('mentees.in_person');
    final timeLabel = _selectedTime?.format(context);

    try {
      final repo = ref.read(offlineLearnersRepositoryProvider);
      for (final mentee in offlinePresent) {
        final userId = mentee.userId!;
        final moduleIds =
            _sessionModuleIdsByUserId[userId]?.toList() ?? const <String>[];
        if (moduleIds.isEmpty) continue;
        final learner = _offlineForMentee(mentee, offlineLearners);
        final courseId = learner?.courseId;
        if (courseId == null || courseId.isEmpty) {
          throw Exception(tr('mentees.offline_progress_missing_course'));
        }
        await repo.recordProgress(
          userId: userId,
          courseId: courseId,
          moduleIds: moduleIds,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSavingProgress = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    final success = await ref
        .read(reportingProvider.notifier)
        .submitSessionReport(
          weekStartDate: reportDate,
          sessions: selectedMentees
              .map(
                (mentee) => ReportSessionInputModel(
                  menteeId: mentee.id,
                  status: 'PRESENT',
                ),
              )
              .toList(),
          notes: [
            if (sessionNotes.isNotEmpty) sessionNotes,
            tr(
              'mentees.session_format_value',
              namedArgs: {'format': sessionLabel},
            ),
            if (timeLabel != null)
              tr('mentees.session_time_value', namedArgs: {'time': timeLabel}),
            if (offlinePresent.isNotEmpty)
              tr(
                'mentees.offline_progress_note',
                namedArgs: {'count': '${offlinePresent.length}'},
              ),
          ].join(' • '),
          proofKeys: proofKeys,
        );

    if (!mounted) {
      return;
    }

    setState(() => _isSavingProgress = false);

    if (success) {
      setState(() {
        _selectedMenteeIds.clear();
        _sessionModuleIdsByUserId.clear();
        _selectedDate = null;
        _selectedTime = null;
        _isOnline = false;
        _notesController.clear();
        _proofs.clear();
      });
      ref.invalidate(offlineLearnersProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            selectedMentees.length == 1
                ? tr('mentees.submit_session_success_one')
                : tr(
                    'mentees.submit_session_success_many',
                    namedArgs: {'count': '${selectedMentees.length}'},
                  ),
          ),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      final err =
          ref.read(reportingProvider).errorMessage ??
          tr('mentees.submit_session_failed');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: Colors.red.shade700,
          action: SnackBarAction(
            label: tr('mentees.certificates'),
            textColor: Colors.white,
            onPressed: () => context.push(RoutePaths.certificates),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorshipProvider);
    final reportingState = ref.watch(reportingProvider);
    final offlineAsync = ref.watch(offlineLearnersProvider);
    final mentees = state.mentees;
    final ownMentees = mentees.where((mentee) => mentee.isOwn).toList();
    final offlineLearners =
        offlineAsync.valueOrNull ?? const <OfflineLearnerModel>[];

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(mentorshipProvider.notifier).loadMentees();
        await ref.read(reportingProvider.notifier).loadMyReports();
        ref.invalidate(offlineLearnersProvider);
        await ref.read(offlineLearnersProvider.future);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            _buildReportSection(ownMentees, reportingState, offlineLearners),
            const SizedBox(height: 24),
            _buildMenteesSection(state, mentees),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildReportSection(
    List<MenteeModel> mentees,
    ReportingState reportingState,
    List<OfflineLearnerModel> offlineLearners,
  ) {
    final offlinePresent = _selectedOfflineMentees(mentees);
    final busy = reportingState.isLoading || _isSavingProgress;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
        vertical: 16,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.symmetric(
          horizontal: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.assignment_turned_in_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('mentees.report_session'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr('mentees.report_session_hint'),
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          Text(
            tr('mentees.select_mentees'),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...mentees.map((mentee) {
                  final isSelected = _selectedMenteeIds.contains(mentee.id);
                  return FilterChip(
                    selected: isSelected,
                    avatar: mentee.isOfflineManaged
                        ? Icon(
                            Icons.school_outlined,
                            size: 16,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          )
                        : null,
                    label: Text(
                      mentee.isOfflineManaged
                          ? '${mentee.fullName} · ${tr('mentees.offline_badge')}'
                          : mentee.fullName,
                      style: const TextStyle(color: AppColors.primaryDark),
                    ),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedMenteeIds.add(mentee.id);
                        } else {
                          _selectedMenteeIds.remove(mentee.id);
                          final userId = mentee.userId;
                          if (userId != null) {
                            _sessionModuleIdsByUserId.remove(userId);
                          }
                        }
                      });
                    },
                    selectedColor: AppColors.primary.withValues(alpha: 0.15),
                    checkmarkColor: AppColors.primary,
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.primary
                          : Colors.grey.shade300,
                    ),
                  );
                }),
                ActionChip(
                  avatar: const Icon(
                    Icons.add,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    tr('mentees.add_new_mentee'),
                    style: const TextStyle(color: AppColors.primaryDark),
                  ),
                  onPressed: _showAddMenteeDialog,
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                ActionChip(
                  avatar: const Icon(
                    Icons.school_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    tr('mentees.add_offline_learner'),
                    style: const TextStyle(color: AppColors.primaryDark),
                  ),
                  onPressed: () => context.push(RoutePaths.offlineLearners),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
              ],
            ),
          ),
          if (offlinePresent.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              tr('mentees.offline_progress_title'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr('mentees.offline_progress_hint'),
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            ...offlinePresent.map((mentee) {
              final learner = _offlineForMentee(mentee, offlineLearners);
              final userId = mentee.userId!;
              final selectedModules =
                  _sessionModuleIdsByUserId[userId] ?? const <String>{};
              final modules = learner?.incompleteModules ?? const [];

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.12),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mentee.fullName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    if (learner != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          'offline_learners.progress_label',
                          namedArgs: {
                            'percent': '${learner.progressPercent}',
                            'done': '${learner.completedModules}',
                            'total': '${learner.totalModules}',
                          },
                        ),
                        style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (learner == null)
                      Text(
                        tr('mentees.offline_progress_loading'),
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      )
                    else if (modules.isEmpty)
                      Text(
                        tr('offline_learners.no_modules_left'),
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      )
                    else
                      ...modules.map(
                        (module) => CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: selectedModules.contains(module.id),
                          title: Text(
                            module.title,
                            style: AppTextStyles.bodySmall,
                          ),
                          subtitle: module.sectionTitle.isEmpty
                              ? null
                              : Text(
                                  module.sectionTitle,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                ),
                          onChanged: busy
                              ? null
                              : (checked) => _toggleModule(
                                  userId,
                                  module.id,
                                  checked == true,
                                ),
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.push(
                          RoutePaths.offlineLearnerDetailPath(userId),
                        ),
                        child: Text(tr('mentees.offline_open_detail')),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final stack = constraints.maxWidth < 340;
              final dateField = _ReportField(
                label: tr('mentees.date'),
                value: _selectedDate == null
                    ? 'dd/mm/yyyy'
                    : '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}',
                icon: Icons.calendar_today,
                onTap: () => _selectDate(context),
              );
              final timeField = _ReportField(
                label: tr('mentees.time'),
                value: _selectedTime == null
                    ? '--:--'
                    : _selectedTime!.format(context),
                icon: Icons.access_time,
                onTap: () => _selectTime(context),
              );

              if (stack) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [dateField, const SizedBox(height: 12), timeField],
                );
              }

              return Row(
                children: [
                  Expanded(child: dateField),
                  const SizedBox(width: 16),
                  Expanded(child: timeField),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            tr('mentees.session_format'),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _FormatToggle(
                    active: !_isOnline,
                    icon: Icons.people,
                    label: tr('mentees.in_person'),
                    onTap: () => setState(() => _isOnline = false),
                  ),
                ),
                Expanded(
                  child: _FormatToggle(
                    active: _isOnline,
                    icon: Icons.videocam_outlined,
                    label: tr('mentees.online'),
                    onTap: () => setState(() => _isOnline = true),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            tr('mentees.notes'),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Container(
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(20),
            ),
            child: TextField(
              controller: _notesController,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                hintText: tr('mentees.notes_hint'),
                hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SessionProofPicker(
            files: _proofs,
            onAdd: () async {
              final picked = await ImagePicker().pickMultiImage(limit: 6);
              if (!mounted || picked.isEmpty) return;
              setState(() {
                _proofs.addAll(picked);
                if (_proofs.length > 6) {
                  _proofs.removeRange(6, _proofs.length);
                }
              });
            },
            onRemove: (index) => setState(() => _proofs.removeAt(index)),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selectedMenteeIds.isEmpty || busy
                  ? null
                  : () => _submitSessionReport(mentees, offlineLearners),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 0,
              ),
              child: Text(
                busy
                    ? tr('mentees.submitting')
                    : (_selectedMenteeIds.length == 1
                          ? tr('mentees.submit_report_count_one')
                          : tr(
                              'mentees.submit_report_count_many',
                              namedArgs: {
                                'count': '${_selectedMenteeIds.length}',
                              },
                            )),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<({String? title, List<MenteeModel> mentees})> _menteeGroups(
    List<MenteeModel> mentees,
  ) {
    final shared = mentees.where((mentee) => !mentee.isOwn).toList();
    if (shared.isEmpty) {
      return [(title: null, mentees: mentees)];
    }
    final mine = mentees.where((mentee) => mentee.isOwn).toList();
    return [
      if (mine.isNotEmpty)
        (title: tr('mentees.mine_title'), mentees: mine),
      (title: tr('mentees.of_mentors_title'), mentees: shared),
    ];
  }

  Widget _buildMenteesSection(
    MentorshipState state,
    List<MenteeModel> mentees,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
        vertical: 16,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.symmetric(
          horizontal: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr('mentees.my_mentees'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.impact.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  mentees.length == 1
                      ? tr('mentees.active_count_one')
                      : tr(
                          'mentees.active_count_many',
                          namedArgs: {'count': '${mentees.length}'},
                        ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.impactDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.isLoading && mentees.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: CircularProgressIndicator(),
            )
          else if (state.errorMessage != null && mentees.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Text(
                    state.errorMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () =>
                        ref.read(mentorshipProvider.notifier).loadMentees(),
                    child: Text(tr('mentees.retry')),
                  ),
                ],
              ),
            )
          else if (mentees.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                tr('mentees.empty_mentees'),
                style: TextStyle(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            )
          else ...[
            ..._menteeGroups(mentees).expand((group) sync* {
              if (group.title != null) {
                yield Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      group.title!,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                );
              }
              final shown = group.mentees.take(group.title == null ? 3 : 8);
              yield* shown.map(
                (mentee) => _buildMenteeCard(
                  mentee,
                  _expandedMenteeId == mentee.id,
                ),
              );
            }),
            if (mentees.length > 3)
              Align(
                child: TextButton(
                  onPressed: () => context.push(RoutePaths.mentees),
                  child: Text(
                    tr('mentees.view_all'),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push(RoutePaths.offlineLearners),
              icon: const Icon(Icons.school_outlined, size: 20),
              label: Text(tr('mentees.offline_manage_exams')),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryDeep,
                side: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.35),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _showAddMenteeDialog,
              icon: const Icon(Icons.add, size: 20),
              label: Text(tr('mentees.add_mentee')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenteeCard(MenteeModel mentee, bool isExpanded) {
    final statusColor = switch (mentee.schoolStatus) {
      SchoolStatus.enrolled => AppColors.impactDark,
      SchoolStatus.dropoutRisk => AppColors.orange,
      SchoolStatus.droppedOut => AppColors.error,
      SchoolStatus.graduated => AppColors.primary,
    };

    return GestureDetector(
      onTap: () {
        setState(() {
          _expandedMenteeId = _expandedMenteeId == mentee.id ? null : mentee.id;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isExpanded ? AppColors.surfaceTint : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                  child: Text(
                    mentee.fullName.isNotEmpty
                        ? mentee.fullName.substring(0, 1).toUpperCase()
                        : '?',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mentee.fullName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (!mentee.isOwn && (mentee.mentorName ?? '').isNotEmpty)
                        Text(
                          tr(
                            'mentees.followed_by',
                            namedArgs: {'name': mentee.mentorName!},
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      Text(
                        tr(
                          'mentees.mentee_since',
                          namedArgs: {
                            'date':
                                '${mentee.createdAt.day}/${mentee.createdAt.month}/${mentee.createdAt.year}',
                          },
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: Colors.grey[600],
                ),
              ],
            ),
            if (isExpanded) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _QuickInfo(
                      label: tr('mentees.age'),
                      value: mentee.age != null
                          ? tr(
                              'mentees.years_old',
                              namedArgs: {'age': '${mentee.age}'},
                            )
                          : tr('mentees.na'),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('mentees.status'),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[500],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            mentee.schoolStatus.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _QuickInfo(
                label: tr('mentees.school'),
                value: mentee.schoolName ?? tr('mentees.no_school'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          context.push(RoutePaths.menteeDetailPath(mentee.id)),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.primaryLight,
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        tr('mentees.view_full_profile'),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          ref.read(mentorshipProvider.notifier).loadMentees(),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.grey.shade200),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        tr('mentees.refresh'),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReportField extends StatelessWidget {
  const _ReportField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
      const SizedBox(height: 8),
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: value == 'dd/mm/yyyy' || value == '--:--'
                      ? AppColors.textHint
                      : AppColors.textPrimary,
                  fontSize: 14,
                ),
              ),
              Icon(icon, size: 16, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    ],
  );
}

class _FormatToggle extends StatelessWidget {
  const _FormatToggle({
    required this.active,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final bool active;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: active ? AppColors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        boxShadow: active
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : [],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 16,
            color: active ? AppColors.primary : AppColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: active ? AppColors.primary : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    ),
  );
}

class _QuickInfo extends StatelessWidget {
  const _QuickInfo({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    ],
  );
}

class MenteesPastSessionsTab extends StatelessWidget {
  const MenteesPastSessionsTab({super.key});

  String _formatDate(DateTime dt) => DateFormat('MMM d, yyyy').format(dt);

  @override
  Widget build(BuildContext context) => Consumer(
    builder: (context, ref, _) {
      final reportingState = ref.watch(reportingProvider);

      return RefreshIndicator(
        onRefresh: () => ref.read(reportingProvider.notifier).loadMyReports(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: reportingState.myReports.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tr('mentees.past_reports'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          ref.read(reportingProvider.notifier).loadMyReports(),
                      icon: const Icon(
                        Icons.refresh,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      label: Text(
                        tr('mentees.refresh'),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            final report = reportingState.myReports[index - 1];
            final firstSession = report.sessions.isNotEmpty
                ? report.sessions.first
                : null;
            final sessionCount = report.sessions.isNotEmpty
                ? report.sessions.length
                : report.sessionsCount;

            return Container(
              margin: const EdgeInsets.only(bottom: 1),
              padding: EdgeInsets.symmetric(
                horizontal: context.pageHorizontalPadding,
                vertical: 16,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.symmetric(
                  horizontal: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.12,
                        ),
                        child: Text(
                          sessionCount > 0 ? sessionCount.toString() : '0',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              report.weekStartDate != null
                                  ? tr(
                                      'mentees.week_of',
                                      namedArgs: {
                                        'date': _formatDate(
                                          report.weekStartDate!,
                                        ),
                                      },
                                    )
                                  : tr('mentees.weekly_report'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatDate(report.createdAt),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: report.hasRisk
                              ? Colors.red.shade50
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          report.hasRisk
                              ? tr('mentees.risk_flagged')
                              : tr('mentees.reported'),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: report.hasRisk
                                ? Colors.red.shade700
                                : Colors.green.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.people_outline,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        sessionCount == 1
                            ? tr('mentees.mentee_count_one')
                            : tr(
                                'mentees.mentee_count_many',
                                namedArgs: {'count': '$sessionCount'},
                              ),
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                      if (firstSession != null) ...[
                        const SizedBox(width: 24),
                        const Icon(
                          Icons.verified_outlined,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          firstSession.status,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if ((report.notes ?? report.summary ?? '')
                      .trim()
                      .isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      report.notes ?? report.summary ?? '',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      );
    },
  );
}
