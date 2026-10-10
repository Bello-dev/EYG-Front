import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/responsive.dart';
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
  SchoolStatus _schoolStatus = SchoolStatus.enrolled;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _schoolCtrl.dispose();
    super.dispose();
  }

  String? _validateFullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'add_mentee.name_required'.tr();
    }

    final parts = name
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length < 2) {
      return 'add_mentee.full_name_min_words'.tr();
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorshipProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('add_mentee.title'.tr()),
        backgroundColor: AppColors.background,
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
        child: Form(
          key: _formKey,
          child: ListView(
            padding: context.listPagePadding,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.08),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.07),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: const Icon(
                        Icons.person_add_rounded,
                        size: 42,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'add_mentee.subtitle'.tr(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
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
                      validator: _validateFullName,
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
                      validator: validateMenteeAgeInput,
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
                        final phone = v?.trim() ?? '';
                        final email = _emailCtrl.text.trim();
                        if (phone.isEmpty && email.isEmpty) {
                          return 'v2.mentee_contact_required'.tr();
                        }
                        if (phone.isEmpty) return null;
                        final digits = phone.replaceAll(RegExp(r'\D'), '');
                        if (digits.length < 7) {
                          return 'add_mentee.phone_invalid'.tr();
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputDecoration(
                        label: 'v2.mentee_email'.tr(),
                        icon: Icons.email_outlined,
                      ),
                      validator: (v) {
                        final email = v?.trim() ?? '';
                        final phone = _phoneCtrl.text.trim();
                        if (phone.isEmpty && email.isEmpty) {
                          return 'v2.mentee_contact_required'.tr();
                        }
                        if (email.isEmpty) return null;
                        if (!email.contains('@')) return 'v2.email_invalid'.tr();
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<SchoolStatus>(
                      initialValue: _schoolStatus,
                      decoration: _inputDecoration(
                        label: 'add_mentee.school_status'.tr(),
                        icon: Icons.school_outlined,
                      ),
                      items: SchoolStatus.values
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.label),
                            ),
                          )
                          .toList(),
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
                    ],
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
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),

                    // ── Error message ──
                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        state.errorMessage!,
                        style: const TextStyle(color: AppColors.error),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
  }) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: AppColors.surfaceVariant,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: AppColors.primary.withValues(alpha: 0.08)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: AppColors.primary.withValues(alpha: 0.08)),
    ),
  );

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
        );

    if (success && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('add_mentee.success'.tr())));
      context.pop();
    }
  }
}
