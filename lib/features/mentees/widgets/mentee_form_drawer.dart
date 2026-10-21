import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/neo/neo.dart';
import '../../mentorship/providers/mentorship_provider.dart';
import '../model/mentee_model.dart';

/// Tiroir 3D d’ajout ou de modification d’une bénéficiaire.
/// Renvoie `true` si l’enregistrement a réussi.
Future<bool> showMenteeFormDrawer(
  BuildContext context, {
  MenteeModel? mentee,
}) async {
  final saved = await showMaquetteDrawer<bool>(
    context,
    builder: (ctx) => _MenteeFormBody(mentee: mentee),
  );
  return saved ?? false;
}

class _MenteeFormBody extends ConsumerStatefulWidget {
  const _MenteeFormBody({this.mentee});

  final MenteeModel? mentee;

  @override
  ConsumerState<_MenteeFormBody> createState() => _MenteeFormBodyState();
}

class _MenteeFormBodyState extends ConsumerState<_MenteeFormBody> {
  late final _name = TextEditingController(text: widget.mentee?.fullName ?? '');
  late final _school = TextEditingController(
    text: widget.mentee?.schoolName ?? '',
  );
  late final _grade = TextEditingController(text: widget.mentee?.grade ?? '');
  late final _phone = TextEditingController(text: widget.mentee?.phone ?? '');
  late final _email = TextEditingController(text: widget.mentee?.email ?? '');
  late final _notes = TextEditingController(text: widget.mentee?.notes ?? '');
  late int? _age = widget.mentee == null ? 15 : widget.mentee!.age;
  late var _status = widget.mentee?.schoolStatus ?? SchoolStatus.enrolled;
  var _submitting = false;
  String? _error;

  static final _ages = [for (var a = 8; a <= 30; a++) a];

  bool get _editing => widget.mentee != null;

  @override
  void dispose() {
    for (final c in [_name, _school, _grade, _phone, _email, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validate() {
    final parts = _name.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty);
    if (parts.length < 2) {
      return context.tr('mentee_detail.full_name_min_words');
    }
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isNotEmpty && digits.length < 9) {
      return context.tr('mentee_detail.phone_invalid');
    }
    final email = _email.text.trim();
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return context.tr('add_mentee.email_invalid');
    }
    return null;
  }

  String? _clean(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _submit() async {
    final error = _validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final notifier = ref.read(mentorshipProvider.notifier);
    final enrolled = _status == SchoolStatus.enrolled;
    final ok = _editing
        ? await notifier.updateMentee(widget.mentee!.id, {
            'full_name': _name.text.trim(),
            'age': _age,
            'phone': _phone.text.trim(),
            'email': _email.text.trim(),
            'school_status': _status.value,
            'school_name': enrolled ? _school.text.trim() : '',
            'grade': enrolled ? _grade.text.trim() : '',
            'notes': _notes.text.trim(),
          })
        : await notifier.addMentee(
            fullName: _name.text.trim(),
            age: _age,
            phone: _clean(_phone),
            email: _clean(_email),
            schoolStatus: _status.value,
            schoolName: enrolled ? _clean(_school) : null,
            grade: enrolled ? _clean(_grade) : null,
            notes: _clean(_notes),
          );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
      showMaquetteToast(
        context,
        context.tr(
          _editing ? 'mentee_detail.update_success' : 'add_mentee.success',
        ),
        icon: _editing ? Icons.check_circle : Icons.person_add,
      );
    } else {
      setState(() {
        _submitting = false;
        _error =
            ref.read(mentorshipProvider).errorMessage ??
            context.tr(
              _editing
                  ? 'mentee_detail.update_failed'
                  : 'add_mentee.unable_to_add',
            );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final enrolled = _status == SchoolStatus.enrolled;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: MaquetteDrawerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            NeoDrawerHeader(
              eyebrow: context.tr('mentees.title'),
              eyebrowColor: NeoColors.primary,
              title: context.tr(
                _editing ? 'mentee_detail.edit_title' : 'add_mentee.title',
              ),
            ),
            NeoTextField(
              controller: _name,
              label: context.tr('add_mentee.full_name'),
              hint: context.tr('add_mentee.full_name_hint'),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: NeoDropdown<int?>(
                    label: context.tr('add_mentee.age'),
                    value: _age,
                    items: [null, ..._ages],
                    labelBuilder: (v) => v == null
                        ? context.tr('mentees.not_specified')
                        : context.tr(
                            'mentee_detail.age_years',
                            namedArgs: {'age': '$v'},
                          ),
                    onChanged: (v) => setState(() => _age = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: NeoDropdown<SchoolStatus>(
                    label: context.tr('add_mentee.school_status'),
                    value: _status,
                    items: SchoolStatus.values,
                    labelBuilder: (s) => s.label,
                    onChanged: (v) => setState(() => _status = v ?? _status),
                  ),
                ),
              ],
            ),
            if (enrolled) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: NeoTextField(
                      controller: _school,
                      label: context.tr('add_mentee.school_name'),
                      hint: context.tr('add_mentee.school_name_hint'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: NeoTextField(
                      controller: _grade,
                      label: context.tr('add_mentee.grade'),
                      hint: context.tr('add_mentee.grade_hint'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            NeoTextField(
              controller: _phone,
              label: context.tr('add_mentee.phone'),
              hint: context.tr('add_mentee.phone_hint'),
              keyboard: TextInputType.phone,
              prefixIcon: Icons.phone_outlined,
            ),
            const SizedBox(height: 10),
            NeoTextField(
              controller: _email,
              label: context.tr('add_mentee.email'),
              hint: context.tr('add_mentee.email_hint'),
              keyboard: TextInputType.emailAddress,
              prefixIcon: Icons.alternate_email,
            ),
            const SizedBox(height: 10),
            NeoTextField(
              controller: _notes,
              label: context.tr('add_mentee.notes'),
              hint: context.tr('add_mentee.notes_hint'),
              minLines: 2,
              maxLines: 4,
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              NeoStatusPill(label: _error!, tone: NeoTone.danger),
            ],
            const SizedBox(height: 14),
            LedgeButton(
              expand: true,
              icon: _editing ? Icons.save_outlined : Icons.person_add,
              label: _submitting
                  ? context.tr('add_mentee.saving')
                  : context.tr(
                      _editing
                          ? 'mentee_detail.save_changes'
                          : 'add_mentee.submit',
                    ),
              color: NeoColors.primary,
              ledge: NeoColors.ledgeBlue,
              onPressed: _submitting ? () {} : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
