import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../model/admin_models.dart';
import '../models/admin_form_results.dart';

class CourseMetadataEditor extends StatefulWidget {
  const CourseMetadataEditor({super.key, this.course, this.initialDraft});

  final AdminCourseModel? course;
  final CourseFormResult? initialDraft;

  @override
  CourseMetadataEditorState createState() => CourseMetadataEditorState();
}

class CourseMetadataEditorState extends State<CourseMetadataEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _progressController;
  late final TextEditingController _scoreController;
  late final TextEditingController _rewardController;
  bool _certification = true;
  bool _requiredForMentor = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descriptionController = TextEditingController();
    _progressController = TextEditingController();
    _scoreController = TextEditingController();
    _rewardController = TextEditingController();
    _load();
  }

  void _load() {
    final draft = widget.initialDraft;
    final course = widget.course;
    _titleController.text = draft?.title ?? course?.title ?? '';
    _descriptionController.text =
        draft?.description ?? course?.description ?? '';
    _progressController.text =
        '${draft?.minGlobalProgress ?? course?.minGlobalProgress ?? 65}';
    _scoreController.text =
        '${draft?.minPassScore ?? course?.minPassScore ?? 80}';
    _rewardController.text =
        '${draft?.rewardGerms ?? course?.rewardGerms ?? 500}';
    _certification =
        draft?.isCertificationCourse ?? course?.isCertificationCourse ?? true;
    _requiredForMentor =
        draft?.requiredForMentorCertification ??
        course?.requiredForMentorCertification ??
        false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _progressController.dispose();
    _scoreController.dispose();
    _rewardController.dispose();
    super.dispose();
  }

  CourseFormResult? buildResult() {
    if (_formKey.currentState?.validate() != true) return null;
    return CourseFormResult(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      minGlobalProgress: int.parse(_progressController.text),
      minPassScore: int.parse(_scoreController.text),
      rewardGerms: int.parse(_rewardController.text),
      isCertificationCourse: _certification,
      requiredForMentorCertification: _requiredForMentor,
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
            labelText: tr('admin.courses_course_title'),
          ),
          validator: (v) =>
              (v ?? '').trim().isEmpty ? tr('admin.courses_required') : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _descriptionController,
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(
            labelText: tr('admin.courses_description'),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _progressController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: tr('admin.courses_min_progress'),
                ),
                validator: _number,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _scoreController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: tr('admin.courses_min_score'),
                ),
                validator: _number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _rewardController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: tr('admin.courses_reward')),
          validator: _number,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr('admin.courses_certification')),
          value: _certification,
          onChanged: (v) => setState(() => _certification = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr('admin.courses_required_mentor')),
          value: _requiredForMentor,
          onChanged: (v) => setState(() => _requiredForMentor = v),
        ),
      ],
    ),
  );

  String? _number(String? value) {
    final parsed = int.tryParse(value ?? '');
    if (parsed == null || parsed < 0 || parsed > 100) {
      return tr('admin.courses_invalid_number');
    }
    return null;
  }
}
