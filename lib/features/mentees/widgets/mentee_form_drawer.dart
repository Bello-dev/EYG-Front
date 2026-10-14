import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/neo/neo.dart';
import '../../mentorship/providers/mentorship_provider.dart';
import '../model/mentee_model.dart';

/// Tiroir 3D d’ajout ou de modification d’une bénéficiaire.
/// Renvoie `true` si l’enregistrement a réussi.
Future<bool> showMenteeFormDrawer(BuildContext context, {MenteeModel? mentee}) async {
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
  late final _school = TextEditingController(text: widget.mentee?.schoolName ?? '');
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
    final parts = _name.text.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.length < 2) return 'Indiquez le prénom et le nom.';
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isNotEmpty && digits.length < 9) return 'Le numéro WhatsApp doit avoir au moins 9 chiffres.';
    final email = _email.text.trim();
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return 'Adresse e-mail invalide.';
    return null;
  }

  String? _clean(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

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
        _editing ? 'Fiche mise à jour.' : 'Bénéficiaire ajoutée à votre suivi.',
        icon: _editing ? Icons.check_circle : Icons.person_add,
      );
    } else {
      setState(() {
        _submitting = false;
        _error = ref.read(mentorshipProvider).errorMessage ?? (_editing ? 'Modification impossible.' : 'Ajout impossible.');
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
              eyebrow: 'Mon suivi',
              eyebrowColor: NeoColors.primary,
              title: _editing ? 'Modifier la fiche' : 'Ajouter un bénéficiaire',
            ),
            NeoTextField(controller: _name, label: 'Prénom et nom :', hint: 'Prénom et nom', textInputAction: TextInputAction.next),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: NeoDropdown<int?>(
                    label: 'Âge :',
                    value: _age,
                    items: [null, ..._ages],
                    labelBuilder: (v) => v == null ? 'Non précisé' : '$v ans',
                    onChanged: (v) => setState(() => _age = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: NeoDropdown<SchoolStatus>(
                    label: 'Situation :',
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
                  Expanded(flex: 3, child: NeoTextField(controller: _school, label: 'Établissement :', hint: 'Ex. Lycée Bilingue')),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: NeoTextField(controller: _grade, label: 'Classe :', hint: 'Ex. 3e')),
                ],
              ),
            ],
            const SizedBox(height: 10),
            NeoTextField(controller: _phone, label: 'Numéro WhatsApp :', hint: '6 70 11 22 33', keyboard: TextInputType.phone, prefixIcon: Icons.phone_outlined),
            const SizedBox(height: 10),
            NeoTextField(controller: _email, label: 'E-mail (facultatif) :', hint: 'prenom@exemple.com', keyboard: TextInputType.emailAddress, prefixIcon: Icons.alternate_email),
            const SizedBox(height: 10),
            NeoTextField(controller: _notes, label: 'Notes (facultatif) :', hint: 'Situation familiale, besoins, objectifs…', minLines: 2, maxLines: 4),
            if (_error != null) ...[
              const SizedBox(height: 10),
              NeoStatusPill(label: _error!, tone: NeoTone.danger),
            ],
            const SizedBox(height: 14),
            LedgeButton(
              expand: true,
              icon: _editing ? Icons.save_outlined : Icons.person_add,
              label: _submitting ? 'ENREGISTREMENT…' : (_editing ? 'Enregistrer les modifications' : 'Ajouter à mon suivi'),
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
