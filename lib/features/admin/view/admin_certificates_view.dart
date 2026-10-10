library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/auth/admin_pin_pad.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_colors.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import '../services/certificate_download.dart';
import '../services/certificate_share.dart';
import '../widgets/admin_back_button.dart';

enum _CertIssueMode { guest, existing }

class _CertificateModeTab extends StatelessWidget {
  const _CertificateModeTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.white : AppColors.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: onTap == null ? 0.55 : 1,
        child: Material(
          color: selected ? AppColors.primary : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.inputBorder,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            child: SizedBox(
              height: 72,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 170;
                  final content = <Widget>[
                    Icon(icon, size: 23, color: foreground),
                    SizedBox(width: compact ? 0 : 10, height: compact ? 5 : 0),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: compact ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: compact
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: content,
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: content,
                          ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminCertificatesView extends ConsumerStatefulWidget {
  const AdminCertificatesView({super.key});

  @override
  ConsumerState<AdminCertificatesView> createState() =>
      _AdminCertificatesViewState();
}

class _AdminCertificatesViewState extends ConsumerState<AdminCertificatesView> {
  _CertIssueMode _mode = _CertIssueMode.guest;
  final _nameCtrl = TextEditingController();
  final _scoreCtrl = TextEditingController(text: '80');
  final _userSearchCtrl = TextEditingController();
  DateTime _issuedAt = DateTime.now();
  String? _courseId;
  String? _userId;
  bool _activateMentor = false;
  bool _busy = false;
  String? _actionCertificateId;
  AdminIssuedCertificateModel? _lastIssued;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _scoreCtrl.dispose();
    _userSearchCtrl.dispose();
    super.dispose();
  }

  AdminCertificatesQuery get _listQuery =>
      (search: '', issuanceSource: 'ADMIN_MANUAL');

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _issuedAt,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _issuedAt = picked);
  }

  Future<void> _issue() async {
    final score = int.tryParse(_scoreCtrl.text.trim());
    if (_courseId == null || _courseId!.isEmpty) {
      _snack(tr('admin.certificates_error_course'));
      return;
    }
    if (score == null || score < 0 || score > 100) {
      _snack(tr('admin.certificates_error_score'));
      return;
    }
    if (_mode == _CertIssueMode.guest && _nameCtrl.text.trim().isEmpty) {
      _snack(tr('admin.certificates_error_name'));
      return;
    }
    if (_mode == _CertIssueMode.existing &&
        (_userId == null || _userId!.isEmpty)) {
      _snack(tr('admin.certificates_error_user'));
      return;
    }

    final stepUp = await ensureAdminStepUp(
      context,
      ref.read(adminPinServiceProvider),
    );
    if (stepUp == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final cert = await ref
          .read(adminRepositoryProvider)
          .issueAdminCertificate(
            mode: _mode == _CertIssueMode.guest ? 'guest' : 'existing',
            courseId: _courseId!,
            scorePercent: score,
            recipientName: _nameCtrl.text.trim(),
            userId: _userId,
            issuedAt: _issuedAt,
            activateMentorCertification:
                _mode == _CertIssueMode.existing && _activateMentor,
            stepUpToken: stepUp,
          );
      ref.invalidate(adminCertificatesProvider(_listQuery));
      if (!mounted) return;
      setState(() => _lastIssued = cert);
      _snack(tr('admin.certificates_success'));
    } catch (e) {
      if (mounted) _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _certificateFilename(AdminIssuedCertificateModel certificate) {
    final number = certificate.certificateNumber.trim();
    final suffix = number.isEmpty ? certificate.id : number;
    return 'Omundu_certificate_$suffix.pdf';
  }

  Future<String?> _downloadCertificate(
    AdminIssuedCertificateModel certificate,
  ) async {
    if (certificate.accessUrl.isEmpty) {
      _snack(tr('admin.certificates_unavailable'));
      return null;
    }
    setState(() => _actionCertificateId = certificate.id);
    try {
      final path = await downloadCertificate(
        url: certificate.accessUrl,
        filename: _certificateFilename(certificate),
      );
      if (mounted) _snack(tr('admin.certificates_downloaded'));
      return path;
    } catch (error, stackTrace) {
      AppLogger.e('Certificate download failed', error, stackTrace);
      if (mounted) _snack(tr('admin.certificates_download_failed'));
      return null;
    } finally {
      if (mounted) setState(() => _actionCertificateId = null);
    }
  }

  Future<void> _shareCertificate(
    AdminIssuedCertificateModel certificate,
  ) async {
    if (certificate.accessUrl.isEmpty) {
      _snack(tr('admin.certificates_unavailable'));
      return;
    }
    setState(() => _actionCertificateId = certificate.id);
    var accessUrl = certificate.accessUrl;
    try {
      if (certificate.userId != null && certificate.userId!.isNotEmpty) {
        final stepUp = await ensureAdminStepUp(
          context,
          ref.read(adminPinServiceProvider),
        );
        if (stepUp == null || !mounted) return;
        final result = await ref
            .read(adminRepositoryProvider)
            .shareAdminCertificate(
              certificateId: certificate.id,
              stepUpToken: stepUp,
            );
        if (mounted && result['email_sent'] != true) {
          _snack(tr('admin.certificates_share_email_unavailable'));
        }
        final refreshedUrl = result['access_url']?.toString() ?? '';
        if (refreshedUrl.isNotEmpty) {
          accessUrl = refreshedUrl;
        }
      }

      final path = await downloadCertificate(
        url: accessUrl,
        filename: _certificateFilename(certificate),
        forSharing: true,
      );
      await shareCertificate(
        pathOrUrl: path,
        text: tr(
          'admin.certificates_share_text',
          namedArgs: {'course': certificate.courseTitle},
        ),
      );
    } catch (error, stackTrace) {
      AppLogger.e('Certificate share failed', error, stackTrace);
      if (mounted) _snack(tr('admin.certificates_share_failed'));
    } finally {
      if (mounted) setState(() => _actionCertificateId = null);
    }
  }

  Widget _certificateActions(AdminIssuedCertificateModel certificate) {
    final active = _actionCertificateId == certificate.id;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 430;
        final buttons = [
          FilledButton.tonalIcon(
            onPressed: active ? null : () => _downloadCertificate(certificate),
            icon: const Icon(Icons.download_outlined),
            label: Text(tr('admin.certificates_download')),
          ),
          OutlinedButton.icon(
            onPressed: active ? null : () => _shareCertificate(certificate),
            icon: const Icon(Icons.share_outlined),
            label: Text(tr('admin.certificates_share')),
          ),
          if (certificate.verifyUrl.isNotEmpty)
            OutlinedButton.icon(
              onPressed: active ? null : () => _openUrl(certificate.verifyUrl),
              icon: const Icon(Icons.verified_outlined),
              label: Text(tr('admin.certificates_verify')),
            ),
        ];
        return compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final button in buttons) ...[
                    button,
                    const SizedBox(height: 8),
                  ],
                ],
              )
            : Wrap(spacing: 8, runSpacing: 8, children: buttons);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final coursesAsync = ref.watch(
      adminCoursesProvider((search: '', status: 'published')),
    );
    final usersAsync = ref.watch(
      adminUsersProvider((
        search: _userSearchCtrl.text.trim(),
        role: null,
        status: 'active',
        offlineManaged: null,
        city: null,
      )),
    );
    final listAsync = ref.watch(adminCertificatesProvider(_listQuery));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.certificates_title')),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.background,
              AppColors.surfaceTint,
              AppColors.backgroundWarm,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: ResponsivePageScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('admin.certificates_subtitle'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _CertificateModeTab(
                      icon: Icons.person_outline,
                      label: tr('admin.certificates_mode_guest'),
                      selected: _mode == _CertIssueMode.guest,
                      onTap: _busy
                          ? null
                          : () => setState(() {
                              _mode = _CertIssueMode.guest;
                              _lastIssued = null;
                            }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CertificateModeTab(
                      icon: Icons.badge_outlined,
                      label: tr('admin.certificates_mode_existing'),
                      selected: _mode == _CertIssueMode.existing,
                      onTap: _busy
                          ? null
                          : () => setState(() {
                              _mode = _CertIssueMode.existing;
                              _lastIssued = null;
                            }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (_mode == _CertIssueMode.guest)
                TextField(
                  controller: _nameCtrl,
                  enabled: !_busy,
                  decoration: InputDecoration(
                    labelText: tr('admin.certificates_full_name'),
                    filled: true,
                    fillColor: AppColors.surface,
                  ),
                )
              else ...[
                TextField(
                  controller: _userSearchCtrl,
                  enabled: !_busy,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: tr('admin.certificates_user_search'),
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: AppColors.surface,
                  ),
                ),
                const SizedBox(height: 12),
                usersAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('$e'),
                  data: (users) => DropdownButtonFormField<String>(
                    initialValue: _userId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr('admin.certificates_user'),
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    items: users
                        .take(40)
                        .map(
                          (u) => DropdownMenuItem(
                            value: u.id,
                            child: Text(
                              u.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _userId = value),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameCtrl,
                  enabled: !_busy,
                  decoration: InputDecoration(
                    labelText: tr('admin.certificates_name_override'),
                    filled: true,
                    fillColor: AppColors.surface,
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _activateMentor,
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _activateMentor = v == true),
                  title: Text(tr('admin.certificates_activate_mentor')),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
              const SizedBox(height: 12),
              coursesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('$e'),
                data: (courses) {
                  final published = courses
                      .where((c) => c.isPublished)
                      .toList();
                  return DropdownButtonFormField<String>(
                    initialValue: _courseId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr('admin.certificates_course'),
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    items: published
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              c.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _courseId = value),
                  );
                },
              ),
              const SizedBox(height: 12),
              ResponsiveWrapGrid(
                minItemWidth: 180,
                maxColumns: 2,
                children: [
                  TextField(
                    controller: _scoreCtrl,
                    enabled: !_busy,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr('admin.certificates_score'),
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                  ),
                  InkWell(
                    onTap: _busy ? null : _pickDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: tr('admin.certificates_date'),
                        filled: true,
                        fillColor: AppColors.surface,
                      ),
                      child: Text(
                        '${_issuedAt.day.toString().padLeft(2, '0')}/'
                        '${_issuedAt.month.toString().padLeft(2, '0')}/'
                        '${_issuedAt.year}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _issue,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.workspace_premium_outlined),
                label: Text(
                  _busy
                      ? tr('admin.certificates_generating')
                      : tr('admin.certificates_generate'),
                ),
              ),
              if (_lastIssued != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(color: AppColors.surface),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('admin.certificates_ready'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(_lastIssued!.recipientName),
                      Text(_lastIssued!.certificateNumber),
                      const SizedBox(height: 12),
                      _certificateActions(_lastIssued!),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 28),
              Text(
                tr('admin.certificates_recent'),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              listAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('$e'),
                data: (certs) {
                  if (certs.isEmpty) {
                    return Text(
                      tr('admin.certificates_empty'),
                      style: TextStyle(color: Colors.grey[600]),
                    );
                  }
                  return Column(
                    children: certs
                        .map(
                          (c) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.recipientName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${c.courseTitle} · ${c.scorePercent ?? '-'}%',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (c.accessUrl.isNotEmpty)
                                  Expanded(child: _certificateActions(c)),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
