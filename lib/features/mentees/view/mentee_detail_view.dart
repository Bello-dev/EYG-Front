import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';



import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/whatsapp_contact.dart';
import '../../home/widgets/maquette_role_drawers.dart';
import '../../mentees/model/mentee_model.dart';
import '../../mentorship/providers/mentorship_provider.dart';
import '../../reporting/model/report_model.dart';
import '../../reporting/providers/reporting_provider.dart';
import '../widgets/mentee_form_drawer.dart';

final _menteeDetailProvider = FutureProvider.autoDispose
    .family<MenteeModel, String>(
      (ref, id) => ref.watch(mentorRepositoryProvider).getMenteeDetail(id),
    );

/// Fiche bénéficiaire 3D : identité, scolarité, contact, présences, actions.
class MenteeDetailView extends ConsumerStatefulWidget {
  const MenteeDetailView({super.key, required this.menteeId});

  final String menteeId;

  @override
  ConsumerState<MenteeDetailView> createState() => _MenteeDetailViewState();
}

class _MenteeDetailViewState extends ConsumerState<MenteeDetailView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (ref.read(mentorshipProvider).mentees.isEmpty) {
        ref.read(mentorshipProvider.notifier).loadMentees();
      }
      if (ref.read(reportingProvider).myReports.isEmpty) {
        ref.read(reportingProvider.notifier).loadMyReports();
      }
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(_menteeDetailProvider(widget.menteeId));
    await Future.wait([
      ref.read(mentorshipProvider.notifier).loadMentees(),
      ref.read(reportingProvider.notifier).loadMyReports(),
    ]);
  }

  Future<void> _edit(MenteeModel mentee) async {
    final saved = await showMenteeFormDrawer(context, mentee: mentee);
    if (saved) ref.invalidate(_menteeDetailProvider(widget.menteeId));
  }

  @override
  Widget build(BuildContext context) {
    final fromList = ref
        .watch(mentorshipProvider)
        .mentees
        .where((m) => m.id == widget.menteeId)
        .firstOrNull;
    final remote = fromList == null
        ? ref.watch(_menteeDetailProvider(widget.menteeId))
        : null;
    final mentee = fromList ?? remote?.valueOrNull;

    if (mentee == null) {
      return NeoPageScaffold(
        eyebrow: context.tr('mentee_detail.eyebrow'),
        title: context.tr('mentee_detail.profile_title'),
        navIndex: 2,
        children: [
          if (remote?.hasError ?? false)
            NeoErrorState(message: '${remote!.error}', onRetry: _refresh)
          else
            NeoLoadingState(label: context.tr('mentee_detail.loading')),
        ],
      );
    }

    final reports = ref.watch(reportingProvider).myReports;
    final attendance = _attendanceFor(mentee.id, reports);
    final phone = (mentee.phone ?? '').replaceAll(RegExp('[^0-9]'), '');
    final atRisk =
        mentee.schoolStatus == SchoolStatus.dropoutRisk ||
        mentee.schoolStatus == SchoolStatus.droppedOut;

    return NeoPageScaffold(
      eyebrow: context.tr('mentee_detail.eyebrow'),
      title: mentee.fullName,
      subtitle: [
        if (mentee.age != null)
          context.tr(
            'mentee_detail.age_years',
            namedArgs: {'age': '${mentee.age}'},
          ),
        mentee.schoolStatus.label,
      ].join(' · '),
      navIndex: 2,
      onRefresh: _refresh,
      actions: [
        NeoIconButton(
          icon: Icons.edit_outlined,
          tooltip: context.tr('common.edit'),
          onTap: () => _edit(mentee),
        ),
      ],
      children: [
        NeoCard(
          child: Row(
            children: [
              NeoInitials(
                mentee.fullName,
                photoUrl: mentee.photoUrl,
                size: 54,
                color: atRisk ? NeoColors.accent : NeoColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(mentee.fullName, style: NeoText.heading),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        NeoStatusPill(
                          label: mentee.schoolStatus.label,
                          tone: _tone(mentee.schoolStatus),
                        ),
                        if (mentee.isOfflineManaged)
                          NeoStatusPill(
                            label: context.tr('admin.users_filter_offline_yes'),
                            tone: NeoTone.info,
                          ),
                        if (!mentee.isOwn &&
                            (mentee.mentorName ?? '').isNotEmpty)
                          NeoStatusPill(
                            label: context.tr(
                              'mentee_detail.mentor_named',
                              namedArgs: {'name': '${mentee.mentorName}'},
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            if (phone.isNotEmpty) ...[
              WhatsAppButton(
                onPressed: () => openWhatsAppDraft(
                  context,
                  phone: phone,
                  name: mentee.fullName,
                  topic: 'mentee',
                ),
              ),
              const SizedBox(width: 8),
              NeoChip(
                label: context.tr('mentee_detail.call'),
                icon: Icons.call_outlined,
                onTap: () => launchUrl(Uri(scheme: 'tel', path: phone)),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: NeoChip(
                label: context.tr('mentee_detail.report_risk'),
                icon: Icons.warning_amber_rounded,
                signal: true,
                onTap: () =>
                    showMaquetteRiskDrawer(context, ref, menteeId: mentee.id),
              ),
            ),
          ],
        ),
        _AttendanceCard(attendance: attendance),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoSectionTitle(
                context.tr('mentee_detail.school_info'),
                icon: Icons.school_outlined,
              ),
              const SizedBox(height: 6),
              NeoInfoLine(
                label: context.tr('mentee_detail.school_status'),
                value: mentee.schoolStatus.label,
              ),
              if (mentee.schoolStatus == SchoolStatus.enrolled) ...[
                NeoInfoLine(
                  label: context.tr('mentee_detail.school_name'),
                  value: mentee.schoolName ?? '',
                ),
                NeoInfoLine(
                  label: context.tr('mentee_detail.grade'),
                  value: mentee.grade ?? '',
                ),
              ],
            ],
          ),
        ),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoSectionTitle(
                context.tr('mentee_detail.contact'),
                icon: Icons.contact_phone_outlined,
              ),
              const SizedBox(height: 6),
              NeoInfoLine(label: 'WhatsApp', value: mentee.phone ?? ''),
              NeoInfoLine(label: 'E-mail', value: mentee.email ?? ''),
            ],
          ),
        ),
        if ((mentee.notes ?? '').trim().isNotEmpty)
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NeoSectionTitle(
                  context.tr('mentee_detail.notes'),
                  icon: Icons.notes_outlined,
                ),
                const SizedBox(height: 6),
                Text(mentee.notes!.trim(), style: NeoText.body),
              ],
            ),
          ),
        if (mentee.isOfflineManaged && (mentee.userId ?? '').isNotEmpty)
          NeoCard(
            child: NeoListRow(
              showDivider: false,
              leading: const MaquetteDrawerIconBadge(
                icon: Icons.cloud_off_outlined,
              ),
              title: context.tr('mentee_detail.offline_training'),
              subtitle: context.tr('mentee_detail.offline_training_hint'),
              onTap: () => context.push(
                RoutePaths.offlineLearnerDetailPath(mentee.userId!),
              ),
            ),
          ),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoSectionTitle(
                context.tr('mentee_detail.history'),
                icon: Icons.event_note_outlined,
              ),
              const SizedBox(height: 6),
              NeoInfoLine(
                label: context.tr('mentee_detail.added_on'),
                value: _date(context, mentee.createdAt),
              ),
              NeoInfoLine(
                label: context.tr('mentee_detail.last_updated'),
                value: _date(context, mentee.updatedAt),
              ),
            ],
          ),
        ),
        LedgeButton(
          expand: true,
          icon: Icons.edit_outlined,
          label: context.tr('mentee_detail.edit_title'),
          color: NeoColors.primary,
          ledge: NeoColors.ledgeBlue,
          onPressed: () => _edit(mentee),
        ),
      ],
    );
  }
}

NeoTone _tone(SchoolStatus status) => switch (status) {
  SchoolStatus.enrolled => NeoTone.success,
  SchoolStatus.dropoutRisk => NeoTone.warning,
  SchoolStatus.droppedOut => NeoTone.danger,
  SchoolStatus.graduated => NeoTone.info,
};

String _date(BuildContext context, DateTime value) =>
    DateFormat('d MMM yyyy', context.locale.toString()).format(value.toLocal());

class _Attendance {
  const _Attendance(this.date, this.present);

  final DateTime date;
  final bool present;
}

List<_Attendance> _attendanceFor(String menteeId, List<ReportModel> reports) {
  final items = <_Attendance>[];
  for (final report in reports) {
    for (final session in report.sessions) {
      if (session.menteeId != menteeId) continue;
      items.add(
        _Attendance(
          report.weekStartDate ?? report.createdAt,
          session.status == 'PRESENT',
        ),
      );
    }
  }
  items.sort((a, b) => b.date.compareTo(a.date));
  return items;
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.attendance});

  final List<_Attendance> attendance;

  @override
  Widget build(BuildContext context) {
    final present = attendance.where((a) => a.present).length;
    final rate = attendance.isEmpty ? 0.0 : present / attendance.length;
    return NeoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NeoSectionTitle(
            context.tr('mentee_detail.attendance_title'),
            icon: Icons.fact_check_outlined,
            trailing: attendance.isEmpty
                ? null
                : Text(
                    '${(rate * 100).round()} %',
                    style: NeoText.heading.copyWith(color: NeoColors.green),
                  ),
          ),
          const SizedBox(height: 8),
          if (attendance.isEmpty)
            Text(
              context.tr('mentee_detail.attendance_empty'),
              style: NeoText.muted,
            )
          else ...[
            NeoBar3DTrack(progress: rate, color: NeoColors.green),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'mentee_detail.attendance_summary',
                namedArgs: {
                  'present': '$present',
                  'total': '${attendance.length}',
                },
              ),
              style: NeoText.muted,
            ),
            const SizedBox(height: 8),
            for (final item in attendance.take(8))
              NeoListRow(
                title: DateFormat(
                  'EEEE d MMMM',
                  context.locale.toString(),
                ).format(item.date.toLocal()),
                leading: Icon(
                  item.present ? Icons.check_circle : Icons.cancel_outlined,
                  size: 20,
                  color: item.present ? NeoColors.green : NeoColors.faint,
                ),
                trailing: NeoStatusPill(
                  label: context.tr(
                    item.present
                        ? 'reporting.session_present'
                        : 'reporting.session_absent',
                  ),
                  tone: item.present ? NeoTone.success : NeoTone.neutral,
                ),
                showDivider: item != attendance.take(8).last,
              ),
          ],
        ],
      ),
    );
  }
}
