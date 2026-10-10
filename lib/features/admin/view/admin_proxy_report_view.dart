import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../../reporting/model/report_model.dart';
import '../../reporting/providers/reporting_provider.dart';
import '../../reporting/widgets/report_review_layout.dart';
import '../../reporting/widgets/session_proofs.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';

/// Staff proxy report form — submit session report on behalf of a mentor.
class AdminProxyReportView extends ConsumerStatefulWidget {
  const AdminProxyReportView({super.key});

  @override
  ConsumerState<AdminProxyReportView> createState() =>
      _AdminProxyReportViewState();
}

class _AdminProxyReportViewState extends ConsumerState<AdminProxyReportView> {
  String? _selectedMentorId;
  String? _selectedMenteeId;
  String _sessionStatus = 'PRESENT';
  final _notesController = TextEditingController();
  final DateTime _weekStart = DateTime.now();
  final List<XFile> _proofs = [];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedMentorId == null || _selectedMenteeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('admin.proxy_select_required'))),
      );
      return;
    }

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
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
      return;
    }

    final success = await ref
        .read(reportingProvider.notifier)
        .submitProxySessionReport(
          authorMentorId: _selectedMentorId!,
          weekStartDate: _weekStart,
          sessions: [
            ReportSessionInputModel(
              menteeId: _selectedMenteeId!,
              status: _sessionStatus,
            ),
          ],
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          proofKeys: proofKeys,
        );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('admin.proxy_submit_success'))));
      Navigator.pop(context);
    } else {
      final error = ref.read(reportingProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? tr('admin.proxy_submit_failed'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mentorsAsync = ref.watch(adminMentorsProvider);
    final menteesAsync = ref.watch(adminMenteesProvider);
    final isLoading = ref.watch(reportingProvider).isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.proxy_report_title')),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
      ),
      body: ResponsivePageScroll(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('admin.proxy_report_subtitle'),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            mentorsAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => Text(tr('admin.proxy_mentors_error')),
              data: (mentors) => DropdownButtonFormField<String>(
                initialValue: _selectedMentorId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr('admin.proxy_select_mentor'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: mentors
                    .map(
                      (m) => DropdownMenuItem(
                        value: m.mentorId,
                        child: Text(m.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _selectedMentorId = value),
              ),
            ),
            const SizedBox(height: 16),
            menteesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => Text(tr('admin.proxy_mentees_error')),
              data: (mentees) => DropdownButtonFormField<String>(
                initialValue: _selectedMenteeId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr('admin.proxy_select_mentee'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: mentees
                    .map(
                      (m) => DropdownMenuItem(
                        value: m.menteeId,
                        child: Text(m.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _selectedMenteeId = value),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _sessionStatus,
              decoration: InputDecoration(
                labelText: tr('admin.proxy_session_status'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              isExpanded: true,
              items: [
                DropdownMenuItem(
                  value: 'PRESENT',
                  child: Text(sessionStatusLabel('PRESENT')),
                ),
                DropdownMenuItem(
                  value: 'ABSENT',
                  child: Text(sessionStatusLabel('ABSENT')),
                ),
                DropdownMenuItem(
                  value: 'EXCUSED',
                  child: Text(sessionStatusLabel('EXCUSED')),
                ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _sessionStatus = value);
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: tr('admin.proxy_notes'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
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
            FilledButton(
              onPressed: isLoading ? null : _submit,
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr('admin.proxy_submit')),
            ),
          ],
        ),
      ),
    );
  }
}
