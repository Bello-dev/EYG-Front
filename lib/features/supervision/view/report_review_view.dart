import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/neo/neo.dart';
import '../../../core/network/api_exceptions.dart';
import '../../admin/provider/admin_provider.dart';
import '../../reporting/model/report_model.dart';
import '../../reporting/widgets/neo_report_body.dart';
import '../supervision_providers.dart';

/// Relecture 3D d’un rapport : approuver, rejeter ou mentionner avec un commentaire.
class ReportReviewView extends ConsumerStatefulWidget {
  const ReportReviewView({super.key, required this.reportId});

  final String reportId;

  @override
  ConsumerState<ReportReviewView> createState() => _ReportReviewViewState();
}

class _ReportReviewViewState extends ConsumerState<ReportReviewView> {
  ReportModel? _report;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await ref.read(adminRepositoryProvider).getSectorReport(widget.reportId);
      if (!mounted) return;
      setState(() {
        _report = reportFromDashboard(raw);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is ApiException ? error.message : '$error';
      });
    }
  }

  Future<void> _decide(String status) async {
    final report = _report;
    if (report == null || _sending) return;
    final (title, hint, color, ledge, label) = switch (status) {
      'APPROVED' => ('Approuver le rapport', 'Bravo, merci pour…', NeoColors.green, NeoColors.ledgeGreen, 'Approuver'),
      'REJECTED' => ('Rejeter le rapport', 'Ce qu’il faut corriger…', NeoColors.accent, NeoColors.ledgeOrange, 'Rejeter'),
      _ => ('Mentionner la mentore', 'Votre message à la mentore…', NeoColors.primary, NeoColors.ledgeBlue, 'Envoyer'),
    };
    final text = await showNeoTextPrompt(
      context,
      eyebrow: report.mentorName ?? 'Rapport',
      title: title,
      message: 'La mentore reçoit votre réponse dans l’application.',
      hint: hint,
      initial: report.reviewNotes ?? '',
      minLength: 2,
      confirmLabel: label,
      color: color,
      ledge: ledge,
    );
    if (text == null || !mounted) return;
    setState(() => _sending = true);
    try {
      final raw = await ref.read(adminRepositoryProvider).reviewSectorReport(widget.reportId, status: status, responseText: text);
      ref.invalidate(sectorReportsProvider);
      if (!mounted) return;
      setState(() => _report = reportFromDashboard(raw));
      showMaquetteToast(context, 'Réponse envoyée à la mentore.', icon: Icons.send);
    } catch (error) {
      if (mounted) showMaquetteToast(context, error is ApiException ? error.message : '$error', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return NeoPageScaffold(
      eyebrow: 'Relecture',
      title: report?.mentorName ?? 'Rapport de séance',
      navIndex: 1,
      onRefresh: _load,
      bottomBar: report == null
          ? null
          : _sending
              ? const LinearProgressIndicator(minHeight: 4)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: LedgeButton(
                            expand: true,
                            icon: Icons.check,
                            label: 'Approuver',
                            color: NeoColors.green,
                            ledge: NeoColors.ledgeGreen,
                            onPressed: () => _decide('APPROVED'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: LedgeButton(
                            expand: true,
                            icon: Icons.close,
                            label: 'Rejeter',
                            onPressed: () => _decide('REJECTED'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    NeoChip(label: 'Mentionner avec un message', icon: Icons.alternate_email, wide: true, onTap: () => _decide('MENTION')),
                  ],
                ),
      children: [
        if (_loading && report == null)
          const NeoLoadingState(label: 'Chargement du rapport…')
        else if (_error != null && report == null)
          NeoErrorState(message: _error!, onRetry: _load)
        else if (report != null)
          NeoReportBody(report: report, showMentor: true),
      ],
    );
  }
}
