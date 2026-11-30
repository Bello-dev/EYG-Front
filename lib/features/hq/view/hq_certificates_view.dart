import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/neo/neo.dart';
import '../../../core/services/public_downloads_result.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../../admin/services/certificate_download.dart';
import '../../admin/services/certificate_share.dart';
import '../hq_common.dart';

enum _CertPeriod { all, today, week, month, day, range }

String _filename(AdminIssuedCertificateModel c) =>
    'Omundu_certificate_${c.certificateNumber.trim().isEmpty ? c.id : c.certificateNumber.trim()}.pdf';

/// Certificats émis par le HQ : émission, téléchargement, partage, vérification.
class HqCertificatesView extends ConsumerStatefulWidget {
  const HqCertificatesView({super.key});

  @override
  ConsumerState<HqCertificatesView> createState() => _HqCertificatesViewState();
}

class _HqCertificatesViewState extends ConsumerState<HqCertificatesView> {
  String? _busyId;
  var _search = '';
  var _source = '';
  String? _courseId;
  var _period = _CertPeriod.all;
  DateTime? _day;
  DateTimeRange? _range;
  Timer? _searchTimer;

  @override
  void dispose() {
    _searchTimer?.cancel();
    super.dispose();
  }

  AdminCertificatesQuery get _query {
    final bounds = _bounds();
    return (
      search: _search,
      issuanceSource: _source.isEmpty ? null : _source,
      courseId: _courseId,
      dateFrom: bounds.$1,
      dateTo: bounds.$2,
    );
  }

  (String?, String?) _bounds() {
    String iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
    final today = DateTime.now();
    return switch (_period) {
      _CertPeriod.all => (null, null),
      _CertPeriod.today => (iso(today), iso(today)),
      _CertPeriod.week => (
        iso(today.subtract(const Duration(days: 6))),
        iso(today),
      ),
      _CertPeriod.month => (iso(DateTime(today.year, today.month)), iso(today)),
      _CertPeriod.day => _day == null ? (null, null) : (iso(_day!), iso(_day!)),
      _CertPeriod.range =>
        _range == null ? (null, null) : (iso(_range!.start), iso(_range!.end)),
    };
  }

  void _onSearch(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _search = value.trim());
    });
  }

  Future<void> _pickPeriod(_CertPeriod period) async {
    final now = DateTime.now();
    if (period == _CertPeriod.day) {
      final picked = await showDatePicker(
        context: context,
        initialDate: _day ?? now,
        firstDate: DateTime(2020),
        lastDate: now,
      );
      if (picked == null) return;
      setState(() {
        _day = picked;
        _period = _CertPeriod.day;
      });
      return;
    }
    if (period == _CertPeriod.range) {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: now,
        initialDateRange:
            _range ??
            DateTimeRange(
              start: now.subtract(const Duration(days: 30)),
              end: now,
            ),
      );
      if (picked == null) return;
      setState(() {
        _range = picked;
        _period = _CertPeriod.range;
      });
      return;
    }
    setState(() => _period = period);
  }

  String _sourceLabel(String source) => switch (source) {
    'ADMIN_MANUAL' => context.tr('admin.certificates_source_manual'),
    'OFFLINE_EXAM' => context.tr('admin.certificates_source_offline_exam'),
    'QUIZ' => context.tr('admin.certificates_source_exam'),
    _ => source,
  };

  Future<void> _issue() async {
    final issued = await showMaquetteDrawer<bool>(
      context,
      builder: (ctx) => const _IssueBody(),
    );
    if (issued == true) ref.invalidate(adminCertificatesProvider(_query));
  }

  Future<void> _download(AdminIssuedCertificateModel c) async {
    if (c.accessUrl.isEmpty) {
      showMaquetteToast(
        context,
        tr('admin.certificates_unavailable'),
        icon: Icons.info_outline,
      );
      return;
    }
    setState(() => _busyId = c.id);
    try {
      final location = await downloadCertificate(
        url: c.accessUrl,
        filename: _filename(c),
      );
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr('admin.export_saved', namedArgs: {'path': location}),
          icon: Icons.download_done,
        );
      }
    } catch (e, s) {
      if (e is DownloadCancelledException) return;
      AppLogger.e('Certificate download failed', e, s);
      if (mounted) {
        showMaquetteToast(
          context,
          tr('admin.certificates_download_failed'),
          icon: Icons.error_outline,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _share(AdminIssuedCertificateModel c) async {
    if (c.accessUrl.isEmpty) {
      showMaquetteToast(
        context,
        tr('admin.certificates_unavailable'),
        icon: Icons.info_outline,
      );
      return;
    }
    var accessUrl = c.accessUrl;
    setState(() => _busyId = c.id);
    try {
      if ((c.userId ?? '').isNotEmpty) {
        final token = await hqStepUp(
          context,
          ref,
          title: context.tr('admin.certificates_share'),
        );
        if (token == null || !mounted) return;
        final result = await ref
            .read(adminRepositoryProvider)
            .shareAdminCertificate(certificateId: c.id, stepUpToken: token);
        if (mounted && result['email_sent'] != true) {
          showMaquetteToast(
            context,
            tr('admin.certificates_share_email_unavailable'),
            icon: Icons.info_outline,
          );
        }
        final refreshed = result['access_url']?.toString() ?? '';
        if (refreshed.isNotEmpty) accessUrl = refreshed;
      }
      final path = await downloadCertificate(
        url: accessUrl,
        filename: _filename(c),
        forSharing: true,
      );
      await shareCertificate(
        pathOrUrl: path,
        text: tr(
          'admin.certificates_share_text',
          namedArgs: {'course': c.courseTitle},
        ),
      );
    } catch (e, s) {
      AppLogger.e('Certificate share failed', e, s);
      if (mounted) showMaquetteToast(context, '$e', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _query;
    final async = ref.watch(adminCertificatesProvider(query));
    final courses =
        ref
            .watch(adminCoursesProvider((search: '', status: 'published')))
            .valueOrNull ??
        const <AdminCourseModel>[];
    final shown = async.valueOrNull ?? const <AdminIssuedCertificateModel>[];
    final periodLabels = <_CertPeriod, String>{
      _CertPeriod.all: context.tr('admin.certificates_period_all'),
      _CertPeriod.today: context.tr('common.today'),
      _CertPeriod.week: context.tr('admin.certificates_period_week'),
      _CertPeriod.month: context.tr('admin.certificates_period_month'),
      _CertPeriod.day: _period == _CertPeriod.day && _day != null
          ? DateFormat('d MMM yyyy', context.locale.toString()).format(_day!)
          : context.tr('admin.certificates_period_day'),
      _CertPeriod.range: _period == _CertPeriod.range && _range != null
          ? '${DateFormat('d MMM', context.locale.toString()).format(_range!.start)} → ${DateFormat('d MMM', context.locale.toString()).format(_range!.end)}'
          : context.tr('admin.certificates_period_range'),
    };
    return NeoPageScaffold(
      eyebrow: context.tr('admin.users_network'),
      title: context.tr('admin.certificates_title'),
      subtitle: async.hasValue
          ? context.tr(
              'admin.certificates_count',
              namedArgs: {'count': '${shown.length}'},
            )
          : null,
      navIndex: 2,
      onRefresh: () async {
        ref.invalidate(adminCertificatesProvider(query));
        await ref.read(adminCertificatesProvider(query).future);
      },
      actions: [
        NeoIconButton(
          icon: Icons.workspace_premium_outlined,
          tooltip: context.tr('admin.certificates_generate'),
          onTap: _issue,
        ),
      ],
      children: [
        LedgeButton(
          expand: true,
          icon: Icons.workspace_premium_outlined,
          label: context.tr('admin.certificates_generate'),
          color: NeoColors.green,
          ledge: NeoColors.ledgeGreen,
          onPressed: _issue,
        ),
        NeoSearchField(
          hint: context.tr('admin.certificates_search'),
          onChanged: _onSearch,
        ),
        NeoCard(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoFieldLabel(context.tr('admin.certificates_source_type')),
              NeoFilterChips<String>(
                value: _source,
                options: {
                  '': context.tr('admin.users_filter_all_statuses'),
                  'ADMIN_MANUAL': context.tr(
                    'admin.certificates_source_manual',
                  ),
                  'EXAM': context.tr('admin.certificates_source_exam'),
                },
                onChanged: (v) => setState(() => _source = v),
              ),
              const SizedBox(height: 8),
              NeoFieldLabel(context.tr('admin.certificates_period')),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final entry in periodLabels.entries)
                    NeoChip(
                      label: entry.value,
                      icon:
                          entry.key == _CertPeriod.day ||
                              entry.key == _CertPeriod.range
                          ? Icons.event
                          : null,
                      primary: entry.key == _period,
                      compact: true,
                      onTap: () => _pickPeriod(entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              NeoDropdown<String?>(
                value: _courseId,
                items: [null, ...courses.map((c) => c.id)],
                labelBuilder: (id) => id == null
                    ? context.tr('admin.certificates_all_courses')
                    : courses
                          .firstWhere(
                            (c) => c.id == id,
                            orElse: () => courses.first,
                          )
                          .title,
                onChanged: (v) => setState(() => _courseId = v),
              ),
            ],
          ),
        ),
        if (async.isLoading && shown.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && shown.isEmpty)
          NeoErrorState(
            message: '${async.error}',
            onRetry: () => ref.invalidate(adminCertificatesProvider(query)),
          )
        else if (shown.isEmpty)
          NeoEmptyState(
            icon: Icons.workspace_premium_outlined,
            title: context.tr('admin.certificates_empty'),
            message: context.tr('admin.certificates_empty_filtered'),
          )
        else
          for (final c in shown)
            NeoCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      NeoInitials(
                        c.recipientName,
                        photoUrl: c.recipientPhotoUrl,
                        color: NeoColors.green,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.recipientName, style: NeoText.strong),
                            Text(
                              [
                                c.courseTitle,
                                if (c.scorePercent != null)
                                  '${c.scorePercent}%',
                                if (c.issuedAt.isNotEmpty)
                                  c.issuedAt.split('T').first,
                                if (c.recipientCity.isNotEmpty) c.recipientCity,
                              ].join(' · '),
                              style: NeoText.muted,
                            ),
                            if (c.mentorName.isNotEmpty)
                              Text(
                                context.tr(
                                  'reporting.mentor_named',
                                  namedArgs: {'name': c.mentorName},
                                ),
                                style: NeoText.muted.copyWith(fontSize: 11),
                              ),
                            if (c.certificateNumber.isNotEmpty)
                              Text(
                                'N° ${c.certificateNumber}',
                                style: NeoText.muted.copyWith(fontSize: 10),
                              ),
                          ],
                        ),
                      ),
                      NeoStatusPill(
                        label: _sourceLabel(c.issuanceSource),
                        tone: c.issuanceSource == 'ADMIN_MANUAL'
                            ? NeoTone.info
                            : NeoTone.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_busyId == c.id)
                    const LinearProgressIndicator(minHeight: 3)
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        NeoChip(
                          label: tr('admin.certificates_download'),
                          icon: Icons.download_outlined,
                          compact: true,
                          onTap: () => _download(c),
                        ),
                        NeoChip(
                          label: tr('admin.certificates_share'),
                          icon: Icons.share_outlined,
                          compact: true,
                          onTap: () => _share(c),
                        ),
                        if (c.verifyUrl.isNotEmpty)
                          NeoChip(
                            label: context.tr('admin.certificates_verify'),
                            icon: Icons.verified_outlined,
                            compact: true,
                            onTap: () {
                              final uri = Uri.tryParse(c.verifyUrl);
                              if (uri != null) {
                                launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            },
                          ),
                      ],
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

class _IssueBody extends ConsumerStatefulWidget {
  const _IssueBody();

  @override
  ConsumerState<_IssueBody> createState() => _IssueBodyState();
}

class _IssueBodyState extends ConsumerState<_IssueBody> {
  var _guest = true;
  final _name = TextEditingController();
  final _score = TextEditingController(text: '80');
  var _userSearch = '';
  String? _userId;
  String? _courseId;
  var _issuedAt = DateTime.now();
  var _activateMentor = false;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _score.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final score = int.tryParse(_score.text.trim());
    final error = _courseId == null
        ? tr('admin.certificates_error_course')
        : (score == null || score < 0 || score > 100)
        ? tr('admin.certificates_error_score')
        : (_guest && _name.text.trim().isEmpty)
        ? tr('admin.certificates_error_name')
        : (!_guest && _userId == null)
        ? tr('admin.certificates_error_user')
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final token = await hqStepUp(
      context,
      ref,
      title: context.tr('admin.certificates_generate'),
    );
    if (token == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(adminRepositoryProvider)
          .issueAdminCertificate(
            mode: _guest ? 'guest' : 'existing',
            courseId: _courseId!,
            scorePercent: score!,
            recipientName: _name.text.trim(),
            userId: _guest ? null : _userId,
            issuedAt: _issuedAt,
            activateMentorCertification: !_guest && _activateMentor,
            stepUpToken: token,
          );
      if (mounted) {
        Navigator.pop(context, true);
        showMaquetteToast(
          context,
          tr('admin.certificates_success'),
          icon: Icons.workspace_premium,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses =
        ref
            .watch(adminCoursesProvider((search: '', status: 'published')))
            .valueOrNull ??
        const <AdminCourseModel>[];
    final users = _guest
        ? const <AdminUserModel>[]
        : (ref
                      .watch(
                        adminUsersProvider((
                          search: _userSearch,
                          role: null,
                          status: 'active',
                          offlineManaged: null,
                          city: null,
                        )),
                      )
                      .valueOrNull ??
                  const <AdminUserModel>[])
              .take(40)
              .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: MaquetteDrawerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            NeoDrawerHeader(
              eyebrow: context.tr('admin.certificates_title'),
              eyebrowColor: NeoColors.green,
              title: context.tr('admin.certificates_generate'),
            ),
            NeoSegmented<bool>(
              value: _guest,
              options: {
                true: context.tr('admin.certificates_mode_guest'),
                false: context.tr('admin.certificates_mode_existing'),
              },
              onChanged: (v) => setState(() {
                _guest = v;
                _userId = null;
              }),
            ),
            const SizedBox(height: 10),
            if (!_guest) ...[
              NeoSearchField(
                hint: context.tr('admin.certificates_user_search'),
                onChanged: (v) => setState(() => _userSearch = v.trim()),
              ),
              const SizedBox(height: 6),
              NeoDropdown<String>(
                hint: users.isEmpty
                    ? context.tr('admin.certificates_no_user')
                    : context.tr('admin.certificates_choose_user'),
                value: _userId,
                items: [for (final u in users) u.id],
                labelBuilder: (id) {
                  final u = users.firstWhere((u) => u.id == id);
                  return '${u.title} · ${u.phoneNumber}';
                },
                onChanged: (v) => setState(() => _userId = v),
              ),
              const SizedBox(height: 10),
            ],
            NeoTextField(
              controller: _name,
              label: context.tr(
                _guest
                    ? 'admin.certificates_full_name'
                    : 'admin.certificates_name_override',
              ),
            ),
            const SizedBox(height: 10),
            NeoDropdown<String>(
              label: context.tr('admin.certificates_course'),
              hint: context.tr('admin.certificates_choose_course'),
              value: _courseId,
              items: [for (final c in courses) c.id],
              labelBuilder: (id) => courses.firstWhere((c) => c.id == id).title,
              onChanged: (v) => setState(() => _courseId = v),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: NeoTextField(
                    controller: _score,
                    label: context.tr('admin.certificates_score'),
                    keyboard: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: NeoDateField(
                    label: context.tr('admin.certificates_date'),
                    value: _issuedAt,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                    onChanged: (v) => setState(() => _issuedAt = v),
                  ),
                ),
              ],
            ),
            if (!_guest)
              NeoSwitchRow(
                label: context.tr('admin.certificates_activate_mentor'),
                subtitle: context.tr('admin.certificates_activate_mentor_hint'),
                value: _activateMentor,
                onChanged: (v) => setState(() => _activateMentor = v),
              ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              NeoStatusPill(label: _error!, tone: NeoTone.danger),
            ],
            const SizedBox(height: 14),
            LedgeButton(
              expand: true,
              icon: Icons.workspace_premium,
              label: _busy ? '…' : context.tr('admin.certificates_generate'),
              color: NeoColors.green,
              ledge: NeoColors.ledgeGreen,
              onPressed: _busy ? () {} : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
