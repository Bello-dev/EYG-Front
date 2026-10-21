import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/neo/neo.dart';
import '../model/report_model.dart';
import 'report_review_layout.dart';

NeoTone reportStatusTone(String status) => switch (status) {
  'APPROVED' => NeoTone.success,
  'REJECTED' => NeoTone.danger,
  'FLAGGED_AUTO' => NeoTone.warning,
  'PROCESSING' || 'SYNCING' => NeoTone.info,
  _ => NeoTone.neutral,
};

String reportDateLabel(ReportModel report) {
  final date = report.weekStartDate ?? report.createdAt;
  return DateFormat(
    'EEEE d MMMM yyyy',
    Intl.getCurrentLocale(),
  ).format(date.toLocal());
}

/// Contenu 3D d’un rapport de séance : en-tête, présences, récit, photos, réponse.
class NeoReportBody extends StatelessWidget {
  const NeoReportBody({
    super.key,
    required this.report,
    this.showMentor = false,
  });

  final ReportModel report;
  final bool showMentor;

  @override
  Widget build(BuildContext context) {
    final present = report.sessions.where((s) => s.status == 'PRESENT').length;
    final details = [
      if ((report.sessionModeLabel ?? '').isNotEmpty) report.sessionModeLabel!,
      if ((report.sessionDurationLabel ?? '').isNotEmpty)
        report.sessionDurationLabel!,
    ];
    final reviewer = (report.reviewerName ?? '').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const MaquetteDrawerIconBadge(icon: Icons.event_available),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _capital(reportDateLabel(report)),
                          style: NeoText.heading,
                        ),
                        if (showMentor && (report.mentorName ?? '').isNotEmpty)
                          Text(
                            context.tr(
                              'reporting.mentor_named',
                              namedArgs: {'name': '${report.mentorName}'},
                            ),
                            style: NeoText.muted,
                          ),
                        if (details.isNotEmpty)
                          Text(details.join(' · '), style: NeoText.muted),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  NeoStatusPill(
                    label: reportStatusLabel(report.status),
                    tone: reportStatusTone(report.status),
                  ),
                  if (report.sessions.isNotEmpty)
                    NeoStatusPill(
                      label: context.tr(
                        'reporting.present_count',
                        namedArgs: {
                          'present': '$present',
                          'total': '${report.sessions.length}',
                        },
                      ),
                      tone: NeoTone.info,
                    ),
                  if (report.proofs.isNotEmpty)
                    NeoStatusPill(
                      label: context.tr(
                        'reporting.photo_count',
                        namedArgs: {'count': '${report.proofs.length}'},
                      ),
                    ),
                  if (report.hasRisk)
                    NeoStatusPill(
                      label: context.tr('reporting.risk_raised'),
                      tone: NeoTone.danger,
                    ),
                ],
              ),
            ],
          ),
        ),
        if (reviewer.isNotEmpty ||
            (report.reviewNotes ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: MaquetteLayout.sectionGap),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: report.status == 'REJECTED'
                  ? NeoColors.orangeSoft
                  : NeoColors.greenSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: report.status == 'REJECTED'
                    ? NeoColors.orangeEdge
                    : NeoColors.greenEdge,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: report.status == 'REJECTED'
                      ? NeoColors.orangeEdge
                      : const Color(0xFF86EFAC),
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      report.status == 'REJECTED'
                          ? Icons.reply
                          : Icons.verified,
                      size: 18,
                      color: report.status == 'REJECTED'
                          ? NeoColors.accent
                          : NeoColors.green,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        reviewer.isEmpty
                            ? context.tr('reporting.review_response')
                            : context.tr(
                                'reporting.review_response_by',
                                namedArgs: {'name': reviewer},
                              ),
                        style: NeoText.strong.copyWith(
                          color: report.status == 'REJECTED'
                              ? NeoColors.accent
                              : NeoColors.green,
                        ),
                      ),
                    ),
                  ],
                ),
                if ((report.reviewNotes ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(report.reviewNotes!.trim(), style: NeoText.body),
                ],
              ],
            ),
          ),
        ],
        if (report.sessions.isNotEmpty) ...[
          const SizedBox(height: MaquetteLayout.sectionGap),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(
                  context.tr('reporting.attendance'),
                  icon: Icons.fact_check_outlined,
                ),
                const SizedBox(height: 4),
                for (var i = 0; i < report.sessions.length; i++)
                  NeoListRow(
                    title: (report.sessions[i].menteeName ?? '').trim().isEmpty
                        ? context.tr('reporting.mentee_fallback')
                        : report.sessions[i].menteeName!.trim(),
                    leading: NeoInitials(
                      report.sessions[i].menteeName ?? '?',
                      photoUrl: report.sessions[i].menteePhotoUrl,
                      size: 30,
                    ),
                    trailing: NeoStatusPill(
                      label: sessionStatusLabel(report.sessions[i].status),
                      tone: report.sessions[i].status == 'PRESENT'
                          ? NeoTone.success
                          : NeoTone.neutral,
                    ),
                    showDivider: i < report.sessions.length - 1,
                  ),
              ],
            ),
          ),
        ],
        if ((report.notes ?? report.summary ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: MaquetteLayout.sectionGap),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(
                  context.tr('reporting.session_story'),
                  icon: Icons.menu_book_outlined,
                ),
                const SizedBox(height: 6),
                Text(
                  (report.notes ?? report.summary)!.trim(),
                  style: NeoText.body.copyWith(fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
        ],
        if (report.proofs.isNotEmpty) ...[
          const SizedBox(height: MaquetteLayout.sectionGap),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(
                  context.tr('reporting.proofs_title'),
                  icon: Icons.photo_library_outlined,
                ),
                const SizedBox(height: 8),
                NeoPhotoGallery(
                  urls: [for (final p in report.proofs) p.imageUrl],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

String _capital(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';
