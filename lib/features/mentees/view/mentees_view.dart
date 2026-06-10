import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/core/theme/app_text_styles.dart';
import 'package:mentor_her/features/home/widgets/app_header.dart';
import 'package:mentor_her/features/mentees/model/mentee_model.dart';
import 'package:mentor_her/features/mentees/widgets/new_mentee_modal.dart';
import 'package:mentor_her/features/mentorship/providers/mentorship_provider.dart';
import 'package:mentor_her/features/reporting/model/report_model.dart';
import 'package:mentor_her/features/reporting/providers/reporting_provider.dart';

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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primaryDeep,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDeep.withValues(alpha: 0.14),
                      blurRadius: 22,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(5),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: AppColors.primaryDeep,
                  unselectedLabelColor: AppColors.white.withValues(alpha: 0.7),
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    fontFamily: AppTextStyles.fontFamily,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    fontFamily: AppTextStyles.fontFamily,
                  ),
                  dividerColor: Colors.transparent,
                  padding: EdgeInsets.zero,
                  labelPadding: EdgeInsets.zero,
                  splashBorderRadius: BorderRadius.circular(20),
                  tabs: const [
                    Tab(text: 'Management'),
                    Tab(text: 'Past Sessions'),
                  ],
                ),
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
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isOnline = false;
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(mentorshipProvider.notifier).loadMentees();
      ref.read(reportingProvider.notifier).loadMyReports();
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

  Future<void> _submitSessionReport(List<MenteeModel> mentees) async {
    if (_selectedMenteeIds.isEmpty) {
      return;
    }

    final selectedMentees = mentees
        .where((mentee) => _selectedMenteeIds.contains(mentee.id))
        .toList();

    final reportDate = _selectedDate ?? DateTime.now();
    final sessionNotes = _notesController.text.trim();
    final sessionLabel = _isOnline ? 'Online' : 'In Person';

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
            'Format: $sessionLabel',
            if (_selectedTime != null)
              'Time: ${_selectedTime!.format(context)}',
          ].join(' • '),
        );

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() {
        _selectedMenteeIds.clear();
        _selectedDate = null;
        _selectedTime = null;
        _isOnline = false;
        _notesController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Session report submitted for ${selectedMentees.length} mentee${selectedMentees.length > 1 ? 's' : ''}.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      final err =
          ref.read(reportingProvider).errorMessage ??
          'Failed to submit session report.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: Colors.red.shade700,
          action: SnackBarAction(
            label: 'Certificates',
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
    final mentees = state.mentees;

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(mentorshipProvider.notifier).loadMentees();
        await ref.read(reportingProvider.notifier).loadMyReports();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              _buildReportSection(mentees, reportingState),
              const SizedBox(height: 24),
              _buildMenteesSection(state, mentees),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportSection(
    List<MenteeModel> mentees,
    ReportingState reportingState,
  ) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.08),
          blurRadius: 28,
          offset: const Offset(0, 14),
        ),
      ],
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
                'Report a Session',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Select Mentees',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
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
                  label: Text(
                    mentee.fullName,
                    style: const TextStyle(color: AppColors.primaryDark),
                  ),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedMenteeIds.add(mentee.id);
                      } else {
                        _selectedMenteeIds.remove(mentee.id);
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
                label: const Text(
                  'Add New Mentee',
                  style: TextStyle(color: AppColors.primaryDark),
                ),
                onPressed: _showAddMenteeDialog,
                side: BorderSide(color: Colors.grey.shade300),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _ReportField(
                label: 'Date',
                value: _selectedDate == null
                    ? 'dd/mm/yyyy'
                    : '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}',
                icon: Icons.calendar_today,
                onTap: () => _selectDate(context),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _ReportField(
                label: 'Time',
                value: _selectedTime == null
                    ? '--:--'
                    : _selectedTime!.format(context),
                icon: Icons.access_time,
                onTap: () => _selectTime(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Session Format',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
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
                  label: 'In Person',
                  onTap: () => setState(() => _isOnline = false),
                ),
              ),
              Expanded(
                child: _FormatToggle(
                  active: _isOnline,
                  icon: Icons.videocam_outlined,
                  label: 'Online',
                  onTap: () => setState(() => _isOnline = true),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Notes',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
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
              hintText: 'What did you discuss today?',
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _selectedMenteeIds.isEmpty || reportingState.isLoading
                ? null
                : () => _submitSessionReport(mentees),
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
              reportingState.isLoading
                  ? 'Submitting...'
                  : 'Submit Report${_selectedMenteeIds.length > 1 ? ' (${_selectedMenteeIds.length} mentees)' : ''}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildMenteesSection(
    MentorshipState state,
    List<MenteeModel> mentees,
  ) {
    final preview = mentees.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.07),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'My Mentees',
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
                  '${mentees.length} Active',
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
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          else if (mentees.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No mentees yet. Add your first mentee to get started.',
                style: TextStyle(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            )
          else ...[
            ...preview.map((mentee) {
              final isExpanded = _expandedMenteeId == mentee.id;
              return _buildMenteeCard(mentee, isExpanded);
            }),
            if (mentees.length > 3)
              Align(
                child: TextButton(
                  onPressed: () => context.push(RoutePaths.mentees),
                  child: const Text(
                    'VIEW ALL',
                    style: TextStyle(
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
            child: ElevatedButton.icon(
              onPressed: _showAddMenteeDialog,
              icon: const Icon(Icons.add, size: 20),
              label: const Text('Add Mentee'),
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
      SchoolStatus.enrolled => const Color(0xFF2E7D32),
      SchoolStatus.dropoutRisk => const Color(0xFFEF6C00),
      SchoolStatus.droppedOut => const Color(0xFFC62828),
      SchoolStatus.graduated => const Color(0xFF1565C0),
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
                      Text(
                        'Mentee since ${mentee.createdAt.day}/${mentee.createdAt.month}/${mentee.createdAt.year}',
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
                      label: 'AGE',
                      value: mentee.age != null
                          ? '${mentee.age} Years old'
                          : 'N/A',
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'STATUS',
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
                label: 'SCHOOL',
                value: mentee.schoolName ?? 'No school',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          context.push(RoutePaths.menteeDetailPath(mentee.id)),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFEFF6FF),
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'View Full Profile',
                        style: TextStyle(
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
                        'Refresh',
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

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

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
                    const Text(
                      'Past Reports',
                      style: TextStyle(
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
                      label: const Text(
                        'Refresh',
                        style: TextStyle(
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
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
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
                                  ? 'Week of ${_formatDate(report.weekStartDate!)}'
                                  : 'Weekly report',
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
                          report.hasRisk ? 'Risk flagged' : 'Reported',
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
                        '$sessionCount mentee${sessionCount == 1 ? '' : 's'}',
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
