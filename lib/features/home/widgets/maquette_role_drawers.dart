import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo_dialogs.dart';
import '../../../core/neo/neo_form.dart';
import '../../../core/neo/neo_page.dart';
import '../../../core/neo/neo_shapes.dart';
import '../../../core/neo/neo_tokens.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../../../repositories/offline_learners_repository.dart';
import '../../auth/model/user_model.dart';
import '../../mentees/model/mentee_model.dart';
import '../../mentees/widgets/mentee_form_drawer.dart';
import '../../mentorship/providers/mentorship_provider.dart';
import '../../offline_learners/model/offline_learner_model.dart';
import '../../reporting/model/report_model.dart';
import '../../reporting/providers/reporting_provider.dart';
import '../../reporting/widgets/session_proofs.dart';
import 'home_neo_styles.dart';
import 'maquette_drawer.dart';

DateTime maquetteWeekStart(DateTime date) {
  final local = DateTime(date.year, date.month, date.day);
  return local.subtract(Duration(days: local.weekday - DateTime.monday));
}

int maquetteIsoWeekNumber(DateTime date) {
  final thursday = date.add(Duration(days: DateTime.thursday - date.weekday));
  final firstThursday = DateTime(thursday.year, 1, 4);
  return 1 +
      ((thursday.difference(maquetteWeekStart(firstThursday)).inDays) / 7)
          .floor();
}

Future<void> showMaquetteReportDrawer(
  BuildContext context,
  WidgetRef ref, {
  int rewardGerms = 0,
  VoidCallback? onSubmitted,
}) => showMaquetteDrawer<void>(
  context,
  builder: (ctx) =>
      _ReportDrawerBody(rewardGerms: rewardGerms, onSubmitted: onSubmitted),
);

Future<void> showMaquetteRiskDrawer(
  BuildContext context,
  WidgetRef ref, {
  VoidCallback? onSubmitted,
  String? menteeId,
  String? menteeName,
}) => showMaquetteDrawer<void>(
  context,
  builder: (ctx) => _RiskDrawerBody(
    onSubmitted: onSubmitted,
    initialMenteeId: menteeId,
    initialMenteeName: menteeName,
  ),
);

Future<void> showMaquetteAddMenteeDrawer(
  BuildContext context,
  WidgetRef ref, {
  VoidCallback? onAdded,
}) async {
  final added = await showMenteeFormDrawer(context);
  if (added) onAdded?.call();
}

/// Mentorée en formation — signalement difficulté (pas d’API mentee_id dédiée).
Future<void> showMaquetteLearnerHelpDrawer(BuildContext context) =>
    showMaquetteDrawer<void>(
      context,
      builder: (ctx) => const _LearnerHelpDrawerBody(),
    );

class _ReportDrawerBody extends ConsumerStatefulWidget {
  const _ReportDrawerBody({required this.rewardGerms, this.onSubmitted});

  final int rewardGerms;
  final VoidCallback? onSubmitted;

  @override
  ConsumerState<_ReportDrawerBody> createState() => _ReportDrawerBodyState();
}

class _ReportDrawerBodyState extends ConsumerState<_ReportDrawerBody> {
  var _online = false;
  var _duration = '2h';
  final _notes = TextEditingController();
  final _present = <String, bool>{};
  var _submitting = false;
  late var _reward = widget.rewardGerms;
  var _weekMeetings = 0;
  var _sessionAt = DateTime.now();
  var _timeChosen = false;
  var _proofs = <XFile>[];
  final _modulesByUser = <String, Set<String>>{};
  String? _failure;

  static const _durations = ['1h', '1h30', '2h', '2h30 et plus'];

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final today = await _loadToday();
      if (mounted && today != null) {
        setState(() {
          _reward = _int(
            today['reportRewardGerms'] ?? today['report_reward_germs'],
          );
          _weekMeetings = _int(today['weekMeetings'] ?? today['week_meetings']);
        });
      }
      await ref.read(mentorshipProvider.notifier).loadMentees();
      if (!mounted) return;
      final mentees = ref
          .read(mentorshipProvider)
          .mentees
          .where((m) => m.isOwn)
          .toList();
      setState(() {
        for (final m in mentees) {
          _present.putIfAbsent(m.id, () => false);
        }
      });
    });
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _loadToday() async {
    try {
      final response = await ref
          .read(apiClientProvider)
          .get(ApiEndpoints.v2Today);
      return Map<String, dynamic>.from(response.data as Map);
    } catch (_) {
      return null;
    }
  }

  int _int(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  int get _durationMinutes => switch (_duration) {
    '1h' => 60,
    '1h30' => 90,
    '2h' => 120,
    _ => 150,
  };

  Future<void> _submit(List<MenteeModel> mentees) async {
    if (_submitting) return;
    if (mentees.isEmpty) {
      showMaquetteToast(
        context,
        context.tr('home.report_add_mentee_first'),
        icon: Symbols.info,
      );
      return;
    }
    if (_notes.text.trim().isEmpty) {
      showMaquetteToast(
        context,
        context.tr('home.report_notes_required'),
        icon: Symbols.info,
      );
      return;
    }
    setState(() {
      _submitting = true;
      _failure = null;
    });
    final sessions = [
      for (final mentee in mentees)
        ReportSessionInputModel(
          menteeId: mentee.id,
          status: _present[mentee.id] == true ? 'PRESENT' : 'ABSENT',
        ),
    ];

    final proofKeys = <String>[];
    try {
      final repo = ref.read(reportRepositoryProvider);
      for (final file in _proofs) {
        proofKeys.add(
          await repo.uploadSessionProof(
            bytes: await file.readAsBytes(),
            filename: file.name,
            mimeType: sessionProofMimeType(file.name),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _failure = context.tr(
            'home.report_photo_upload_failed',
            namedArgs: {'error': '$e'},
          );
        });
      }
      return;
    }

    final offlineLearners =
        ref.read(offlineLearnersProvider).valueOrNull ??
        const <OfflineLearnerModel>[];
    var offlineCount = 0;
    try {
      final offlineRepo = ref.read(offlineLearnersRepositoryProvider);
      for (final mentee in mentees.where(
        (m) =>
            _present[m.id] == true &&
            m.isOfflineManaged &&
            (m.userId ?? '').isNotEmpty,
      )) {
        final moduleIds =
            _modulesByUser[mentee.userId!]?.toList() ?? const <String>[];
        if (moduleIds.isEmpty) continue;
        final learner = offlineLearners
            .where((l) => l.id == mentee.userId)
            .firstOrNull;
        final courseId = learner?.courseId;
        if (!mounted) return;
        if (courseId == null || courseId.isEmpty) {
          throw Exception(
            context.tr(
              'home.report_no_offline_course',
              namedArgs: {'name': mentee.fullName},
            ),
          );
        }
        await offlineRepo.recordProgress(
          userId: mentee.userId!,
          courseId: courseId,
          moduleIds: moduleIds,
        );
        offlineCount++;
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _failure = context.tr(
            'home.report_offline_progress_failed',
            namedArgs: {'error': '$e'},
          );
        });
      }
      return;
    }

    if (!mounted) return;
    final notes = [
      _notes.text.trim(),
      if (_timeChosen)
        context.tr(
          'home.report_time_note',
          namedArgs: {'time': DateFormat('HH:mm').format(_sessionAt)},
        ),
      if (offlineCount > 0)
        context.tr(
          'home.report_offline_progress_note',
          namedArgs: {'count': '$offlineCount'},
        ),
    ].join(' • ');

    final ok = await ref
        .read(reportingProvider.notifier)
        .submitSessionReport(
          weekStartDate: _sessionAt,
          sessions: sessions,
          notes: notes,
          sessionType: _online ? 'REMOTE' : 'ONE_ON_ONE',
          durationMinutes: _durationMinutes,
          proofKeys: proofKeys,
        );

    if (ok) {
      final rewardBefore = _reward;
      var paidNow = false;
      final today = await _loadToday();
      if (today != null) {
        final action = '${today['actionCode'] ?? today['action_code'] ?? ''}';
        if (action == 'report') {
          try {
            await ref
                .read(apiClientProvider)
                .post(
                  ApiEndpoints.v2TodayCredit,
                  data: {'action_code': 'report'},
                );
          } catch (_) {}
        }
        paidNow =
            rewardBefore > 0 &&
            _int(today['reportRewardGerms'] ?? today['report_reward_germs']) ==
                0;
      }
      ref.invalidate(currentUserProvider);
      if (offlineCount > 0) ref.invalidate(offlineLearnersProvider);
      widget.onSubmitted?.call();
      if (mounted) {
        Navigator.pop(context);
        showMaquetteToast(
          context,
          paidNow
              ? context.tr(
                  'home.report_week_sent_reward',
                  namedArgs: {'reward': '$rewardBefore'},
                )
              : (_weekMeetings > 0
                    ? context.tr('home.report_session_added')
                    : context.tr('home.report_sent_short')),
          icon: Symbols.task_alt,
        );
      }
    } else if (mounted) {
      setState(
        () => _failure =
            ref.read(reportingProvider).errorMessage ??
            context.tr('home.report_send_failed'),
      );
    }
    if (mounted) setState(() => _submitting = false);
  }

  List<Widget> _offlineProgressSection(List<MenteeModel> mentees) {
    final present = mentees
        .where(
          (m) =>
              _present[m.id] == true &&
              m.isOfflineManaged &&
              (m.userId ?? '').isNotEmpty,
        )
        .toList();
    if (present.isEmpty) return const [];
    final learnersAsync = ref.watch(offlineLearnersProvider);
    final learners = learnersAsync.valueOrNull ?? const <OfflineLearnerModel>[];
    return [
      const SizedBox(height: 10),
      _FieldLabel(context.tr('home.report_offline_modules')),
      for (final mentee in present)
        Builder(
          builder: (context) {
            final learner = learners
                .where((l) => l.id == mentee.userId)
                .firstOrNull;
            final selected = _modulesByUser[mentee.userId!] ?? const <String>{};
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
              decoration: BoxDecoration(
                color: NeoColors.blueSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: NeoColors.blueEdge, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mentee.fullName, style: NeoText.strong),
                  if (learner != null)
                    Text(
                      '${learner.progressPercent}% · ${learner.completedModules}/${learner.totalModules} modules',
                      style: NeoText.muted,
                    ),
                  const SizedBox(height: 6),
                  if (learnersAsync.isLoading && learner == null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: LinearProgressIndicator(minHeight: 3),
                    )
                  else if (learner == null)
                    Text(
                      context.tr('home.report_progress_unavailable'),
                      style: NeoText.muted,
                    )
                  else if (learner.incompleteModules.isEmpty)
                    Text(
                      context.tr('home.report_all_modules_done'),
                      style: NeoText.muted.copyWith(color: NeoColors.green),
                    )
                  else
                    for (final module in learner.incompleteModules)
                      NeoCheckTile(
                        label: module.title,
                        subtitle: module.sectionTitle,
                        value: selected.contains(module.id),
                        onChanged: (v) => setState(() {
                          final set = _modulesByUser.putIfAbsent(
                            mentee.userId!,
                            () => <String>{},
                          );
                          v ? set.add(module.id) : set.remove(module.id);
                        }),
                      ),
                ],
              ),
            );
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final mentees =
        ref.watch(mentorshipProvider).mentees.where((m) => m.isOwn).toList()
          ..sort((a, b) => a.fullName.compareTo(b.fullName));
    final week = maquetteIsoWeekNumber(_sessionAt);

    return MaquetteDrawerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const MaquetteDrawerHandle(),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('home.report_priority'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: Color(0xFFEC5B27),
                  ),
                ),
              ),
              const MaquetteDrawerIconClose(),
            ],
          ),
          Text(
            context.tr(
              'home.report_session_week',
              namedArgs: {'week': '$week'},
            ),
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w800,
              fontSize: 16,
              height: 1.25,
              color: Color(0xFF0A2540),
            ),
          ),
          Text(
            context.tr('home.report_session_hint'),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.4,
              color: Color(0xFF5B6A70),
            ),
          ),
          if (_weekMeetings > 0) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBFDBFE), width: 2),
              ),
              child: Text(
                _weekMeetings == 1
                    ? context.tr('home.report_one_existing_session')
                    : context.tr(
                        'home.report_existing_sessions',
                        namedArgs: {'count': '$_weekMeetings'},
                      ),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1758A6),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _FieldLabel(context.tr('home.report_session_format')),
          Row(
            children: [
              Expanded(
                child: _RadioTile(
                  label: context.tr('admin.in_person'),
                  selected: !_online,
                  onTap: () => setState(() => _online = false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RadioTile(
                  label: context.tr('home.report_online_whatsapp'),
                  selected: _online,
                  onTap: () => setState(() => _online = true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          NeoDateField(
            label: context.tr('home.report_session_datetime'),
            value: _sessionAt,
            withTime: true,
            firstDate: DateTime.now().subtract(const Duration(days: 60)),
            lastDate: DateTime.now(),
            onChanged: (v) => setState(() {
              _sessionAt = v;
              _timeChosen = true;
            }),
          ),
          if (maquetteWeekStart(_sessionAt) !=
              maquetteWeekStart(DateTime.now()))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.tr(
                  'home.report_other_week',
                  namedArgs: {'week': '${maquetteIsoWeekNumber(_sessionAt)}'},
                ),
                style: NeoText.muted.copyWith(
                  color: NeoColors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 10),
          _FieldLabel(context.tr('home.report_session_duration')),
          _MaquetteSelect<String>(
            value: _duration,
            items: _durations,
            onChanged: (v) => setState(() => _duration = v ?? _duration),
          ),
          const SizedBox(height: 10),
          _FieldLabel(context.tr('home.report_attendance')),
          if (mentees.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                context.tr('home.report_add_mentee_first'),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  color: Color(0xFF5B6A70),
                ),
              ),
            )
          else
            for (final mentee in mentees)
              _PresenceTile(
                label: mentee.fullName,
                value: _present[mentee.id] ?? false,
                onChanged: (v) => setState(() => _present[mentee.id] = v),
              ),
          ..._offlineProgressSection(mentees),
          const SizedBox(height: 10),
          _FieldLabel(context.tr('home.report_daily_notes')),
          _MaquetteTextArea(
            controller: _notes,
            hint: context.tr('home.report_daily_notes_hint'),
          ),
          const SizedBox(height: 10),
          NeoPhotoPicker(
            files: _proofs,
            enabled: !_submitting,
            label: context.tr('home.report_session_photos'),
            onChanged: (files) => setState(() => _proofs = files),
          ),
          if (_failure != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: NeoColors.orangeSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: NeoColors.orangeEdge, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _failure!,
                    style: NeoText.body.copyWith(
                      color: NeoColors.accent,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  NeoChip(
                    label: context.tr('training.my_certificates'),
                    icon: Icons.workspace_premium_outlined,
                    compact: true,
                    onTap: () {
                      final router = GoRouter.of(context);
                      Navigator.pop(context);
                      router.push(RoutePaths.certificates);
                    },
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          LedgeButton(
            expand: true,
            icon: Icons.send,
            label: _submitting
                ? context.tr('home.report_sending')
                : (_reward > 0
                      ? context.tr(
                          'home.report_send_reward',
                          namedArgs: {'reward': '$_reward'},
                        )
                      : (_weekMeetings > 0
                            ? context.tr('home.report_add_session')
                            : context.tr('home.report_send'))),
            onPressed: _submitting ? () {} : () => _submit(mentees),
          ),
        ],
      ),
    );
  }
}

class _RiskDrawerBody extends ConsumerStatefulWidget {
  const _RiskDrawerBody({
    this.onSubmitted,
    this.initialMenteeId,
    this.initialMenteeName,
  });

  final VoidCallback? onSubmitted;
  final String? initialMenteeId;
  final String? initialMenteeName;

  @override
  ConsumerState<_RiskDrawerBody> createState() => _RiskDrawerBodyState();
}

class _RiskDrawerBodyState extends ConsumerState<_RiskDrawerBody> {
  late String? _menteeId = widget.initialMenteeId;
  var _reason = 'DROPOUT';
  var _severity = 'MEDIUM';
  final _details = TextEditingController();
  var _submitting = false;

  static const _reasonKeys = <String, String>{
    'DROPOUT': 'home.risk_reason_dropout',
    'ABSENTEEISM': 'home.risk_reason_absenteeism',
    'FAMILY': 'home.risk_reason_family',
    'GPS_MISMATCH': 'home.risk_reason_gps',
    'OTHER': 'home.risk_reason_other',
  };

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(mentorshipProvider.notifier).loadMentees());
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  String get _apiRiskType => switch (_reason) {
    'FAMILY' || 'OTHER' => 'DROPOUT',
    _ => _reason,
  };

  Future<void> _submit(List<MenteeModel> mentees) async {
    if (_submitting || _menteeId == null) {
      showMaquetteToast(
        context,
        context.tr('home.risk_choose_person'),
        icon: Symbols.info,
      );
      return;
    }
    if (_details.text.trim().length < 10) {
      showMaquetteToast(
        context,
        context.tr('home.risk_details_minimum'),
        icon: Symbols.info,
      );
      return;
    }
    setState(() => _submitting = true);
    final motif = context.tr(_reasonKeys[_reason] ?? 'home.risk_reason_other');
    try {
      await ref
          .read(reportRepositoryProvider)
          .flagRisk(
            menteeId: _menteeId!,
            riskType: _apiRiskType,
            severity: _severity,
            details: '[$motif] ${_details.text.trim()}',
          );
      widget.onSubmitted?.call();
      if (mounted) {
        Navigator.pop(context);
        showMaquetteToast(
          context,
          context.tr('home.risk_alert_sent'),
          icon: Symbols.warning,
        );
      }
    } catch (e) {
      if (mounted) {
        showMaquetteToast(context, '$e', icon: Symbols.error_outline);
      }
    }
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final isMentor =
        ref.watch(currentUserProvider).valueOrNull?.role == UserRole.mentor;
    final mentees =
        ref
            .watch(mentorshipProvider)
            .mentees
            .where((m) => !isMentor || m.isOwn)
            .toList()
          ..sort((a, b) => a.fullName.compareTo(b.fullName));

    return MaquetteDrawerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const MaquetteDrawerHandle(),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('home.risk_safeguarding_watch'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: Color(0xFFEC5B27),
                  ),
                ),
              ),
              const MaquetteDrawerIconClose(),
            ],
          ),
          Text(
            context.tr('home.risk_create_alert'),
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w800,
              fontSize: 16,
              height: 1.25,
              color: Color(0xFF0A2540),
            ),
          ),
          Text(
            context.tr('home.risk_visibility_hint'),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.4,
              color: Color(0xFF5B6A70),
            ),
          ),
          const SizedBox(height: 12),
          _FieldLabel(context.tr('home.risk_person')),
          if (widget.initialMenteeName != null &&
              widget.initialMenteeId != null &&
              !mentees.any((m) => m.id == widget.initialMenteeId))
            NeoStatusPill(label: widget.initialMenteeName!, tone: NeoTone.info)
          else if (mentees.isEmpty)
            Text(
              context.tr('home.risk_no_mentee'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                color: Color(0xFF5B6A70),
              ),
            )
          else
            _MaquetteSelect<String>(
              value: mentees.any((m) => m.id == _menteeId) ? _menteeId : null,
              items: mentees.map((m) => m.id).toList(),
              labelBuilder: (id) =>
                  mentees.firstWhere((m) => m.id == id).fullName,
              hint: context.tr('home.risk_mentee_hint'),
              onChanged: (v) => setState(() => _menteeId = v),
            ),
          const SizedBox(height: 10),
          _FieldLabel(context.tr('home.risk_reason')),
          _MaquetteSelect<String>(
            value: _reason,
            items: _reasonKeys.keys.toList(),
            labelBuilder: (k) => context.tr(_reasonKeys[k]!),
            onChanged: (v) => setState(() => _reason = v ?? _reason),
          ),
          const SizedBox(height: 10),
          _FieldLabel(context.tr('home.risk_severity')),
          Row(
            children: [
              for (final level in ['MEDIUM', 'HIGH', 'CRITICAL'])
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: level != 'CRITICAL' ? 6 : 0,
                    ),
                    child: _RadioTile(
                      label: context.tr(
                        'home.risk_severity_${level.toLowerCase()}',
                      ),
                      selected: _severity == level,
                      compact: true,
                      onTap: () => setState(() => _severity = level),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _FieldLabel(context.tr('home.risk_details')),
          _MaquetteTextArea(
            controller: _details,
            hint: context.tr('home.risk_details_hint'),
          ),
          const SizedBox(height: 14),
          LedgeButton(
            expand: true,
            icon: Icons.warning_amber_rounded,
            label: _submitting
                ? context.tr('home.risk_sending')
                : context.tr('home.risk_send_alert'),
            onPressed: _submitting ? () {} : () => _submit(mentees),
          ),
        ],
      ),
    );
  }
}

class _LearnerHelpDrawerBody extends StatefulWidget {
  const _LearnerHelpDrawerBody();

  @override
  State<_LearnerHelpDrawerBody> createState() => _LearnerHelpDrawerBodyState();
}

class _LearnerHelpDrawerBodyState extends State<_LearnerHelpDrawerBody> {
  var _topic = 'TRAINING';
  final _details = TextEditingController();
  var _sending = false;

  static const _topics = ['TRAINING', 'CONNECTION', 'HARASSMENT', 'OTHER'];

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final body = _details.text.trim();
    if (body.length < 12) {
      showMaquetteToast(
        context,
        context.tr('home.help_details_required'),
        icon: Symbols.info,
      );
      return;
    }
    setState(() => _sending = true);
    final uri = Uri(
      scheme: 'mailto',
      path: 'contact@educateyounggirls.org',
      query: _encodeQuery({
        'subject': context.tr(
          'home.help_email_subject',
          namedArgs: {'topic': _topicLabel(_topic)},
        ),
        'body': body,
      }),
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    setState(() => _sending = false);
    if (launched) {
      Navigator.pop(context);
      showMaquetteToast(
        context,
        context.tr('home.help_mail_opened'),
        icon: Symbols.send,
      );
    } else {
      showMaquetteToast(
        context,
        context.tr('home.help_mail_unavailable'),
        icon: Symbols.error_outline,
      );
    }
  }

  String _encodeQuery(Map<String, String> params) => params.entries
      .map(
        (e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}',
      )
      .join('&');

  String _topicLabel(String topic) =>
      context.tr('home.help_topic_${topic.toLowerCase()}');

  @override
  Widget build(BuildContext context) => MaquetteDrawerCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const MaquetteDrawerHandle(),
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('home.help_safeguarding'),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: Color(0xFFEC5B27),
                ),
              ),
            ),
            const MaquetteDrawerIconClose(),
          ],
        ),
        Text(
          context.tr('home.help_title'),
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.w800,
            fontSize: 16,
            height: 1.25,
            color: Color(0xFF0A2540),
          ),
        ),
        Text(
          context.tr('home.help_subtitle'),
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            height: 1.4,
            color: Color(0xFF5B6A70),
          ),
        ),
        const SizedBox(height: 12),
        _FieldLabel(context.tr('home.help_topic')),
        _MaquetteSelect<String>(
          value: _topic,
          items: _topics,
          labelBuilder: _topicLabel,
          onChanged: (v) => setState(() => _topic = v ?? _topic),
        ),
        const SizedBox(height: 10),
        _FieldLabel(context.tr('home.help_details')),
        _MaquetteTextArea(
          controller: _details,
          hint: context.tr('home.help_details_hint'),
        ),
        const SizedBox(height: 14),
        LedgeButton(
          expand: true,
          icon: Icons.send,
          label: _sending
              ? context.tr('home.help_preparing')
              : context.tr('home.help_contact_support'),
          onPressed: _sending ? () {} : _send,
        ),
      ],
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      text,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: Color(0xFF0A2540),
      ),
    ),
  );
}

class _MaquetteTextArea extends StatelessWidget {
  const _MaquetteTextArea({required this.controller, required this.hint});

  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: 3,
    maxLines: 5,
    style: const TextStyle(fontFamily: 'Inter', fontSize: 12),
    decoration: InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.all(10),
      border: const NeoInputBorder(),
      enabledBorder: const NeoInputBorder(),
      focusedBorder: const NeoInputBorder(
        borderSide: BorderSide(color: Color(0xFF1758A6), width: 2),
        ledgeColor: Color(0xFFBFDBFE),
      ),
    ),
  );
}

class _MaquetteSelect<T> extends StatelessWidget {
  const _MaquetteSelect({
    required this.value,
    required this.items,
    required this.onChanged,
    this.labelBuilder,
    this.hint,
  });

  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String Function(T value)? labelBuilder;
  final String? hint;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 11),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
      boxShadow: const [
        BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 3)),
      ],
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
        isExpanded: true,
        hint: hint == null
            ? null
            : Text(
                hint!,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: Color(0xFF94A3B8),
                ),
              ),
        items: [
          for (final item in items)
            DropdownMenuItem(
              value: item,
              child: Text(
                labelBuilder?.call(item) ?? '$item',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
        onChanged: onChanged,
      ),
    ),
  );
}

class _RadioTile extends StatelessWidget {
  const _RadioTile({
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFF5F9FF) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? const Color(0xFFBFDBFE) : const Color(0xFFE5EAF2),
        ),
      ),
      child: Row(
        mainAxisAlignment: compact
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 16,
            color: const Color(0xFF1758A6),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0A2540),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PresenceTile extends StatelessWidget {
  const _PresenceTile({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => onChanged(!value),
    child: Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EAF2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: Color(0xFF0A2540),
              ),
            ),
          ),
          Checkbox(
            value: value,
            onChanged: (v) => onChanged(v ?? false),
            activeColor: const Color(0xFF1758A6),
          ),
        ],
      ),
    ),
  );
}
