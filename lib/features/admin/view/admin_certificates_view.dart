library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/auth/admin_pin_pad.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';

enum _CertIssueMode { guest, existing }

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
              SegmentedButton<_CertIssueMode>(
                segments: [
                  ButtonSegment(
                    value: _CertIssueMode.guest,
                    label: Text(tr('admin.certificates_mode_guest')),
                    icon: const Icon(Icons.person_outline),
                  ),
                  ButtonSegment(
                    value: _CertIssueMode.existing,
                    label: Text(tr('admin.certificates_mode_existing')),
                    icon: const Icon(Icons.badge_outlined),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: _busy
                    ? null
                    : (value) => setState(() {
                        _mode = value.first;
                        _lastIssued = null;
                      }),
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
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _scoreCtrl,
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: tr('admin.certificates_score'),
                        filled: true,
                        fillColor: AppColors.surface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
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
                        ),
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
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.3),
                    ),
                  ),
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
                      Wrap(
                        spacing: 8,
                        children: [
                          if (_lastIssued!.accessUrl.isNotEmpty)
                            FilledButton.tonalIcon(
                              onPressed: () => _openUrl(_lastIssued!.accessUrl),
                              icon: const Icon(Icons.download_outlined),
                              label: Text(tr('admin.certificates_open_pdf')),
                            ),
                          if (_lastIssued!.verifyUrl.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: () => _openUrl(_lastIssued!.verifyUrl),
                              icon: const Icon(Icons.verified_outlined),
                              label: Text(tr('admin.certificates_verify')),
                            ),
                        ],
                      ),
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
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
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
                                  IconButton(
                                    onPressed: () => _openUrl(c.accessUrl),
                                    icon: const Icon(Icons.open_in_new),
                                  ),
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
