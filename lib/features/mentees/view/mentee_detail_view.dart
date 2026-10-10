import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_loading.dart';
import '../../mentees/model/mentee_model.dart';
import '../../mentorship/providers/mentorship_provider.dart';
import '../../reporting/widgets/flag_risk_dialog.dart';

/// Mentee Detail View — shows full info about a single mentee
class MenteeDetailView extends ConsumerStatefulWidget {
  const MenteeDetailView({super.key, required this.menteeId});
  final String menteeId;

  @override
  ConsumerState<MenteeDetailView> createState() => _MenteeDetailViewState();
}

class _MenteeDetailViewState extends ConsumerState<MenteeDetailView> {
  String? _validateFullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return tr('add_mentee.name_required');
    }

    final parts = name
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length < 2) {
      return tr('add_mentee.full_name_min_words');
    }

    return null;
  }

  Future<void> _openEditMenteeSheet(MenteeModel mentee) async {
    final formKey = GlobalKey<FormState>();
    final fullNameCtrl = TextEditingController(text: mentee.fullName);
    final ageCtrl = TextEditingController(
      text: mentee.age != null ? mentee.age.toString() : '',
    );
    final phoneCtrl = TextEditingController(text: mentee.phone ?? '');
    final schoolCtrl = TextEditingController(text: mentee.schoolName ?? '');

    var selectedStatus = mentee.schoolStatus;
    var isSubmitting = false;
    String? saveError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('mentee_detail.edit_title'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: fullNameCtrl,
                    textCapitalization: TextCapitalization.words,
                    validator: _validateFullName,
                    decoration: InputDecoration(
                      labelText: tr('mentee_detail.full_name'),
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: ageCtrl,
                    keyboardType: TextInputType.number,
                    validator: validateMenteeAgeInput,
                    decoration: InputDecoration(
                      labelText: tr('mentee_detail.age'),
                      prefixIcon: const Icon(Icons.cake_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final digits = v.replaceAll(RegExp(r'\D'), '');
                      if (digits.length < 7) {
                        return tr('add_mentee.phone_invalid');
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: tr('mentee_detail.phone'),
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<SchoolStatus>(
                    initialValue: selectedStatus,
                    decoration: InputDecoration(
                      labelText: tr('mentee_detail.school_status'),
                      prefixIcon: const Icon(Icons.school_outlined),
                    ),
                    items: SchoolStatus.values
                        .map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Text(status.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setModalState(() => selectedStatus = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  if (selectedStatus == SchoolStatus.enrolled)
                    TextFormField(
                      controller: schoolCtrl,
                      decoration: InputDecoration(
                        labelText: tr('mentee_detail.school_name'),
                        prefixIcon: const Icon(Icons.location_city_outlined),
                      ),
                    ),
                  if (saveError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      saveError!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) {
                                setModalState(() => saveError = null);
                                return;
                              }

                              setModalState(() {
                                isSubmitting = true;
                                saveError = null;
                              });

                              final success = await ref
                                  .read(mentorshipProvider.notifier)
                                  .updateMentee(widget.menteeId, {
                                    'full_name': fullNameCtrl.text.trim(),
                                    'age': int.tryParse(ageCtrl.text.trim()),
                                    'phone': phoneCtrl.text.trim().isNotEmpty
                                        ? phoneCtrl.text.trim()
                                        : null,
                                    'school_status': selectedStatus.value,
                                    'school_name':
                                        selectedStatus ==
                                                SchoolStatus.enrolled &&
                                            schoolCtrl.text.trim().isNotEmpty
                                        ? schoolCtrl.text.trim()
                                        : null,
                                  });

                              if (!mounted) return;

                              setModalState(() => isSubmitting = false);

                              if (success) {
                                Navigator.pop(this.context);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      tr('mentee_detail.update_success'),
                                    ),
                                  ),
                                );
                              } else {
                                final message =
                                    ref.read(mentorshipProvider).errorMessage ??
                                    tr('mentee_detail.update_failed');
                                setModalState(() => saveError = message);
                              }
                            },
                      icon: isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        isSubmitting
                            ? tr('mentee_detail.saving')
                            : tr('mentee_detail.save_changes'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final state = ref.read(mentorshipProvider);
      if (state.mentees.isEmpty) {
        ref.read(mentorshipProvider.notifier).loadMentees();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorshipProvider);

    final mentee = state.mentees
        .where((m) => m.id == widget.menteeId)
        .cast<MenteeModel?>()
        .firstWhere((m) => m != null, orElse: () => null);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: state.isLoading && mentee == null
          ? _buildLoading()
          : mentee == null
          ? _buildNotFound(context, state.errorMessage)
          : _buildContent(context, mentee),
    );
  }

  Widget _buildNotFound(BuildContext context, String? errorMessage) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.person_off_outlined,
            size: 56,
            color: Colors.grey.shade500,
          ),
          const SizedBox(height: 12),
          Text(
            tr('mentee_detail.not_found_title'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            errorMessage ?? tr('mentee_detail.not_found_body'),
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: () =>
                    ref.read(mentorshipProvider.notifier).loadMentees(),
                child: Text(tr('common.retry')),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr('common.back')),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _buildLoading() => ShimmerLoading(
    child: CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 200,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(color: Colors.grey.shade200),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const ShimmerBox(height: 24, width: 200),
              const SizedBox(height: 16),
              const ShimmerBox(height: 80),
              const SizedBox(height: 16),
              const ShimmerBox(height: 80),
            ]),
          ),
        ),
      ],
    ),
  );

  Widget _buildContent(BuildContext context, MenteeModel mentee) {
    final initials = mentee.fullName
        .split(' ')
        .map((w) => w.isNotEmpty ? w[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    return CustomScrollView(
      slivers: [
        // ── Hero Header ──
        SliverAppBar(
          expandedHeight: 220,
          pinned: true,
          actions: [
            IconButton(
              tooltip: tr('admin.flag_risk'),
              onPressed: () async {
                final saved = await showFlagRiskDialog(
                  context: context,
                  ref: ref,
                  menteeId: mentee.id,
                  menteeName: mentee.fullName,
                );
                if (saved && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(tr('admin.flag_risk_success'))),
                  );
                }
              },
              icon: const Icon(Icons.flag_outlined),
            ),
            IconButton(
              tooltip: tr('mentee_detail.tooltip_edit'),
              onPressed: () => _openEditMenteeSheet(mentee),
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary,
                    AppColors.primary.withValues(alpha: 0.7),
                  ],
                ),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 32),
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      child: Text(
                        initials,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor(
                          mentee.schoolStatus,
                        ).withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        mentee.schoolStatus.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // title: Text(mentee.fullName, style: const TextStyle(fontSize: 16)),
          ),
        ),

        // ── Detail Cards ──
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            context.pageHorizontalPadding,
            16,
            context.pageHorizontalPadding,
            context.viewPadding.bottom + 24,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Personal Info
              _InfoCard(
                title: tr('mentee_detail.personal_info'),
                icon: Icons.person_outline_rounded,
                children: [
                  _InfoRow(tr('mentee_detail.full_name'), mentee.fullName),
                  if (mentee.age != null)
                    _InfoRow(
                      tr('mentee_detail.age'),
                      tr(
                        'mentee_detail.age_years',
                        namedArgs: {'age': '${mentee.age}'},
                      ),
                    ),
                  _InfoRow(
                    tr('mentee_detail.status'),
                    mentee.schoolStatus.label,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // School Info
              if (mentee.schoolStatus == SchoolStatus.enrolled)
                _InfoCard(
                  title: tr('mentee_detail.school_info'),
                  icon: Icons.school_outlined,
                  children: [
                    if (mentee.schoolName != null)
                      _InfoRow(tr('mentee_detail.school'), mentee.schoolName!),
                    if (mentee.grade != null)
                      _InfoRow(tr('mentee_detail.grade'), mentee.grade!),
                  ],
                ),
              const SizedBox(height: 12),

              // Notes
              if (mentee.notes != null && mentee.notes!.isNotEmpty)
                _InfoCard(
                  title: tr('mentee_detail.notes'),
                  icon: Icons.notes_outlined,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Text(
                        mentee.notes!,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 12),

              // Dates
              _InfoCard(
                title: tr('mentee_detail.dates'),
                icon: Icons.calendar_today_outlined,
                children: [
                  _InfoRow(
                    tr('mentee_detail.added_on'),
                    _formatDate(mentee.createdAt),
                  ),
                  _InfoRow(
                    tr('mentee_detail.last_updated'),
                    _formatDate(mentee.updatedAt),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Color _statusColor(SchoolStatus status) {
    switch (status) {
      case SchoolStatus.enrolled:
        return Colors.green;
      case SchoolStatus.dropoutRisk:
        return Colors.orange;
      case SchoolStatus.droppedOut:
        return Colors.red;
      case SchoolStatus.graduated:
        return Colors.blue;
    }
  }

  String _formatDate(DateTime dt) => '${dt.day}/${dt.month}/${dt.year}';
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.children,
  });
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: Colors.grey.shade200),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        ...children,
      ],
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: MediaQuery.sizeOf(context).width < 380 ? 88 : 110,
          child: Text(
            label,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            softWrap: true,
          ),
        ),
      ],
    ),
  );
}
