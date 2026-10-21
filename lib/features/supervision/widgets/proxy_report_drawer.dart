import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo.dart';
import '../../admin/provider/admin_provider.dart';
import '../../reporting/model/report_model.dart';
import '../../reporting/providers/reporting_provider.dart';
import '../../reporting/widgets/session_proofs.dart';
import '../supervision_providers.dart';

/// Rapport de séance saisi par le chef pour une mentore (procuration).
Future<bool> showProxyReportDrawer(
  BuildContext context, {
  String? mentorId,
}) async {
  final sent = await showMaquetteDrawer<bool>(
    context,
    builder: (ctx) => _ProxyReportBody(initialMentorId: mentorId),
  );
  return sent ?? false;
}

class _ProxyReportBody extends ConsumerStatefulWidget {
  const _ProxyReportBody({this.initialMentorId});

  final String? initialMentorId;

  @override
  ConsumerState<_ProxyReportBody> createState() => _ProxyReportBodyState();
}

class _ProxyReportBodyState extends ConsumerState<_ProxyReportBody> {
  late String? _mentorId = widget.initialMentorId;
  var _sessionAt = DateTime.now();
  final _status = <String, String>{};
  final _notes = TextEditingController();
  var _proofs = <XFile>[];
  var _sending = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_mentorId == null) {
      setState(() => _error = context.tr('admin.proxy_select_required'));
      return;
    }
    final sessions = [
      for (final entry in _status.entries)
        ReportSessionInputModel(menteeId: entry.key, status: entry.value),
    ];
    if (sessions.isEmpty) {
      setState(() => _error = context.tr('admin.proxy_no_mentees'));
      return;
    }
    if (_notes.text.trim().isEmpty) {
      setState(() => _error = context.tr('admin.proxy_notes_required'));
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final repo = ref.read(reportRepositoryProvider);
      final keys = <String>[
        for (final file in _proofs)
          await repo.uploadSessionProof(
            bytes: await file.readAsBytes(),
            filename: file.name,
            mimeType: sessionProofMimeType(file.name),
          ),
      ];
      final ok = await ref
          .read(reportingProvider.notifier)
          .submitProxySessionReport(
            authorMentorId: _mentorId!,
            weekStartDate: _sessionAt,
            sessions: sessions,
            notes: _notes.text.trim(),
            proofKeys: keys,
          );
      if (!mounted) return;
      if (ok) {
        ref.invalidate(sectorReportsProvider);
        Navigator.pop(context, true);
        showMaquetteToast(
          context,
          context.tr('admin.proxy_submit_success'),
          icon: Icons.task_alt,
        );
      } else {
        setState(
          () => _error =
              ref.read(reportingProvider).errorMessage ??
              context.tr('admin.proxy_submit_failed'),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mentors = ref.watch(adminMentorsProvider).valueOrNull ?? const [];
    final menteesAsync = _mentorId == null
        ? null
        : ref.watch(mentorMenteesProvider(_mentorId!));
    final mentees = menteesAsync?.valueOrNull ?? const <Map<String, dynamic>>[];
    for (final row in mentees) {
      _status.putIfAbsent('${row['id']}', () => 'ABSENT');
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: MaquetteDrawerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            NeoDrawerHeader(
              eyebrow: context.tr('admin.proxy_eyebrow'),
              eyebrowColor: NeoColors.primary,
              title: context.tr('admin.proxy_report_title'),
              message: context.tr('admin.proxy_report_subtitle'),
            ),
            NeoDropdown<String>(
              label: context.tr('admin.proxy_select_mentor'),
              hint: context.tr('admin.proxy_choose_mentor'),
              value: _mentorId,
              items: [for (final m in mentors) m.mentorId],
              labelBuilder: (id) =>
                  mentors.firstWhere((m) => m.mentorId == id).name,
              onChanged: (v) => setState(() {
                _mentorId = v;
                _status.clear();
              }),
            ),
            const SizedBox(height: 10),
            NeoDateField(
              label: context.tr('admin.proxy_session_date'),
              value: _sessionAt,
              firstDate: DateTime.now().subtract(const Duration(days: 60)),
              lastDate: DateTime.now(),
              onChanged: (v) => setState(() => _sessionAt = v),
            ),
            const SizedBox(height: 10),
            NeoFieldLabel(context.tr('admin.proxy_attendance')),
            if (_mentorId == null)
              Text(
                context.tr('admin.proxy_choose_mentor_first'),
                style: NeoText.muted,
              )
            else if (menteesAsync?.isLoading ?? false)
              const LinearProgressIndicator(minHeight: 3)
            else if (mentees.isEmpty)
              Text(context.tr('admin.proxy_no_mentees'), style: NeoText.muted)
            else
              for (final row in mentees)
                NeoCheckTile(
                  label: '${row['name'] ?? ''}',
                  value: _status['${row['id']}'] == 'PRESENT',
                  onChanged: (v) => setState(
                    () => _status['${row['id']}'] = v ? 'PRESENT' : 'ABSENT',
                  ),
                ),
            const SizedBox(height: 10),
            NeoTextField(
              controller: _notes,
              label: context.tr('admin.proxy_notes'),
              hint: context.tr('admin.proxy_notes_hint'),
              minLines: 3,
              maxLines: 5,
            ),
            const SizedBox(height: 10),
            NeoPhotoPicker(
              files: _proofs,
              enabled: !_sending,
              label: context.tr('admin.proxy_photos'),
              onChanged: (f) => setState(() => _proofs = f),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              NeoStatusPill(label: _error!, tone: NeoTone.danger),
            ],
            const SizedBox(height: 14),
            LedgeButton(
              expand: true,
              icon: Icons.send,
              label: _sending
                  ? context.tr('admin.proxy_sending')
                  : context.tr('admin.proxy_submit'),
              color: NeoColors.primary,
              ledge: NeoColors.ledgeBlue,
              onPressed: _sending ? () {} : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
