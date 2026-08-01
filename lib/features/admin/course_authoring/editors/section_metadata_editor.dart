import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../model/admin_models.dart';
import '../models/admin_form_results.dart';

class SectionMetadataEditor extends StatefulWidget {
  const SectionMetadataEditor({
    super.key,
    required this.section,
    this.initialDraft,
  });

  final AdminSectionModel? section;
  final SectionFormResult? initialDraft;

  @override
  SectionMetadataEditorState createState() => SectionMetadataEditorState();
}

class SectionMetadataEditorState extends State<SectionMetadataEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descriptionController = TextEditingController();
    _load();
  }

  void _load() {
    final draft = widget.initialDraft;
    final section = widget.section;
    _titleController.text = draft?.title ?? section?.title ?? '';
    _descriptionController.text =
        draft?.description ?? section?.description ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  SectionFormResult? buildResult() {
    if (_formKey.currentState?.validate() != true) return null;
    return SectionFormResult(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _titleController,
          decoration: InputDecoration(
            labelText: tr('admin.courses_section_title'),
          ),
          validator: (v) =>
              (v ?? '').trim().isEmpty ? tr('admin.courses_required') : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _descriptionController,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: tr('admin.courses_section_description'),
          ),
        ),
      ],
    ),
  );
}
