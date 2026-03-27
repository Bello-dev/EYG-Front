import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../../core/theme/app_colors.dart';
import '../../mentees/model/mentee_model.dart';
import '../../mentorship/providers/mentorship_provider.dart';

/// Add Mentee Form — POST /mentors/mentees/
class AddMenteeView extends ConsumerStatefulWidget {
  const AddMenteeView({super.key});

  @override
  ConsumerState<AddMenteeView> createState() => _AddMenteeViewState();
}

class _AddMenteeViewState extends ConsumerState<AddMenteeView> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _schoolCtrl = TextEditingController();
  final _gradeCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  SchoolStatus _schoolStatus = SchoolStatus.enrolled;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _schoolCtrl.dispose();
    _gradeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorshipProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text('add_mentee.title'.tr()),
        centerTitle: true,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Illustration ──
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.person_add_rounded,
                    size: 48,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'add_mentee.subtitle'.tr(),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Full Name ──
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _inputDecoration(
                label: 'add_mentee.full_name'.tr(),
                icon: Icons.person_outline_rounded,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'add_mentee.name_required'.tr()
                  : null,
            ),
            const SizedBox(height: 16),

            // ── Age ──
            TextFormField(
              controller: _ageCtrl,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration(
                label: 'add_mentee.age'.tr(),
                icon: Icons.cake_outlined,
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null; // optional
                final n = int.tryParse(v.trim());
                if (n == null || n < 5 || n > 25) {
                  return 'add_mentee.age_invalid'.tr();
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ── Phone Number ──
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: _inputDecoration(
                label: 'add_mentee.phone'.tr(),
                icon: Icons.phone_outlined,
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null; // optional
                // Basic phone validation - at least 7 digits
                final digits = v.replaceAll(RegExp(r'\D'), '');
                if (digits.length < 7) {
                  return 'add_mentee.phone_invalid'.tr();
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ── Email ──
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: _inputDecoration(
                label: 'add_mentee.email'.tr(),
                icon: Icons.email_outlined,
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null; // optional
                final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                if (!emailRegex.hasMatch(v.trim())) {
                  return 'add_mentee.email_invalid'.tr();
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<SchoolStatus>(
              value: _schoolStatus,
              decoration: _inputDecoration(
                label: 'add_mentee.school_status'.tr(),
                icon: Icons.school_outlined,
              ),
              items: SchoolStatus.values.map((s) {
                return DropdownMenuItem(value: s, child: Text(s.label));
              }).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _schoolStatus = v);
              },
            ),
            const SizedBox(height: 16),

            // ── School Name ──
            if (_schoolStatus == SchoolStatus.enrolled) ...[
              TextFormField(
                controller: _schoolCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(
                  label: 'add_mentee.school_name'.tr(),
                  icon: Icons.location_city_outlined,
                ),
              ),
              const SizedBox(height: 16),

              // ── Grade ──
              TextFormField(
                controller: _gradeCtrl,
                decoration: _inputDecoration(
                  label: 'add_mentee.grade'.tr(),
                  icon: Icons.grade_outlined,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Notes ──
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: _inputDecoration(
                label: 'add_mentee.notes'.tr(),
                icon: Icons.notes_outlined,
              ),
            ),
            const SizedBox(height: 32),

            // ── Submit ──
            FilledButton.icon(
              onPressed: state.isLoading ? null : _submit,
              icon: state.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                state.isLoading
                    ? 'add_mentee.saving'.tr()
                    : 'add_mentee.submit'.tr(),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            // ── Error message ──
            if (state.errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                state.errorMessage!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(mentorshipProvider.notifier)
        .addMentee(
          fullName: _nameCtrl.text.trim(),
          age: int.tryParse(_ageCtrl.text.trim()),
          phone: _phoneCtrl.text.trim().isNotEmpty
              ? _phoneCtrl.text.trim()
              : null,
          email: _emailCtrl.text.trim().isNotEmpty
              ? _emailCtrl.text.trim()
              : null,
          schoolStatus: _schoolStatus.value,
          schoolName: _schoolCtrl.text.trim().isNotEmpty
              ? _schoolCtrl.text.trim()
              : null,
          grade: _gradeCtrl.text.trim().isNotEmpty
              ? _gradeCtrl.text.trim()
              : null,
          notes: _notesCtrl.text.trim().isNotEmpty
              ? _notesCtrl.text.trim()
              : null,
        );

    if (success && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('add_mentee.success'.tr())));
      context.pop();
    }
  }
}
