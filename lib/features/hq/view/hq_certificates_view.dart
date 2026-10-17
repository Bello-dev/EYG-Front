import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/neo/neo.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../../admin/services/certificate_download.dart';
import '../../admin/services/certificate_share.dart';
import '../hq_common.dart';

const _listQuery = (search: '', issuanceSource: 'ADMIN_MANUAL');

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
  var _query = '';

  Future<void> _issue() async {
    final issued = await showMaquetteDrawer<bool>(context, builder: (ctx) => const _IssueBody());
    if (issued == true) ref.invalidate(adminCertificatesProvider(_listQuery));
  }

  Future<void> _download(AdminIssuedCertificateModel c) async {
    if (c.accessUrl.isEmpty) {
      showMaquetteToast(context, tr('admin.certificates_unavailable'), icon: Icons.info_outline);
      return;
    }
    setState(() => _busyId = c.id);
    try {
      final location = await downloadCertificate(url: c.accessUrl, filename: _filename(c));
      if (mounted) showMaquetteToast(context, 'Enregistré dans $location', icon: Icons.download_done);
    } catch (e, s) {
      AppLogger.e('Certificate download failed', e, s);
      if (mounted) showMaquetteToast(context, tr('admin.certificates_download_failed'), icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _share(AdminIssuedCertificateModel c) async {
    if (c.accessUrl.isEmpty) {
      showMaquetteToast(context, tr('admin.certificates_unavailable'), icon: Icons.info_outline);
      return;
    }
    var accessUrl = c.accessUrl;
    setState(() => _busyId = c.id);
    try {
      if ((c.userId ?? '').isNotEmpty) {
        final token = await hqStepUp(context, ref, title: 'Partager le certificat');
        if (token == null || !mounted) return;
        final result = await ref.read(adminRepositoryProvider).shareAdminCertificate(certificateId: c.id, stepUpToken: token);
        if (mounted && result['email_sent'] != true) {
          showMaquetteToast(context, tr('admin.certificates_share_email_unavailable'), icon: Icons.info_outline);
        }
        final refreshed = result['access_url']?.toString() ?? '';
        if (refreshed.isNotEmpty) accessUrl = refreshed;
      }
      final path = await downloadCertificate(url: accessUrl, filename: _filename(c), forSharing: true);
      await shareCertificate(pathOrUrl: path, text: tr('admin.certificates_share_text', namedArgs: {'course': c.courseTitle}));
    } catch (e, s) {
      AppLogger.e('Certificate share failed', e, s);
      if (mounted) showMaquetteToast(context, '$e', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminCertificatesProvider(_listQuery));
    final all = async.valueOrNull ?? const <AdminIssuedCertificateModel>[];
    final shown = all
        .where((c) => _query.isEmpty || '${c.recipientName} ${c.courseTitle} ${c.certificateNumber}'.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return NeoPageScaffold(
      eyebrow: 'Réseau',
      title: 'Certificats',
      subtitle: async.hasValue ? '${all.length} émis par le HQ' : null,
      navIndex: 2,
      onRefresh: () async {
        ref.invalidate(adminCertificatesProvider(_listQuery));
        await ref.read(adminCertificatesProvider(_listQuery).future);
      },
      actions: [NeoIconButton(icon: Icons.workspace_premium_outlined, tooltip: 'Émettre', onTap: _issue)],
      children: [
        LedgeButton(
          expand: true,
          icon: Icons.workspace_premium_outlined,
          label: 'Émettre un certificat',
          color: NeoColors.green,
          ledge: NeoColors.ledgeGreen,
          onPressed: _issue,
        ),
        if (async.isLoading && all.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && all.isEmpty)
          NeoErrorState(message: '${async.error}', onRetry: () => ref.invalidate(adminCertificatesProvider(_listQuery)))
        else if (all.isEmpty)
          const NeoEmptyState(icon: Icons.workspace_premium_outlined, title: 'Aucun certificat émis', message: 'Les certificats émis à la main apparaîtront ici.')
        else ...[
          NeoSearchField(hint: 'Nom, cours ou numéro…', onChanged: (v) => setState(() => _query = v.trim())),
          for (final c in shown)
            NeoCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const MaquetteDrawerIconBadge(icon: Icons.workspace_premium, iconColor: NeoColors.green, background: NeoColors.greenSoft),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.recipientName, style: NeoText.strong),
                            Text([c.courseTitle, if (c.scorePercent != null) '${c.scorePercent}%', c.issuedAt.split('T').first].join(' · '), style: NeoText.muted),
                            if (c.certificateNumber.isNotEmpty) Text('N° ${c.certificateNumber}', style: NeoText.muted.copyWith(fontSize: 10)),
                          ],
                        ),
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
                        NeoChip(label: tr('admin.certificates_download'), icon: Icons.download_outlined, compact: true, onTap: () => _download(c)),
                        NeoChip(label: tr('admin.certificates_share'), icon: Icons.share_outlined, compact: true, onTap: () => _share(c)),
                        if (c.verifyUrl.isNotEmpty)
                          NeoChip(
                            label: 'Vérifier',
                            icon: Icons.verified_outlined,
                            compact: true,
                            onTap: () {
                              final uri = Uri.tryParse(c.verifyUrl);
                              if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
                            },
                          ),
                      ],
                    ),
                ],
              ),
            ),
        ],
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
    final token = await hqStepUp(context, ref, title: 'Émettre le certificat');
    if (token == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(adminRepositoryProvider).issueAdminCertificate(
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
        showMaquetteToast(context, tr('admin.certificates_success'), icon: Icons.workspace_premium);
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(adminCoursesProvider((search: '', status: 'published'))).valueOrNull ?? const <AdminCourseModel>[];
    final users = _guest
        ? const <AdminUserModel>[]
        : (ref.watch(adminUsersProvider((search: _userSearch, role: null, status: 'active', offlineManaged: null, city: null))).valueOrNull ?? const <AdminUserModel>[])
            .take(40)
            .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: MaquetteDrawerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const NeoDrawerHeader(eyebrow: 'Certificats', eyebrowColor: NeoColors.green, title: 'Émettre un certificat'),
            NeoSegmented<bool>(
              value: _guest,
              options: const {true: 'Personne sans compte', false: 'Compte existant'},
              onChanged: (v) => setState(() {
                _guest = v;
                _userId = null;
              }),
            ),
            const SizedBox(height: 10),
            if (!_guest) ...[
              NeoSearchField(hint: 'Chercher le compte…', onChanged: (v) => setState(() => _userSearch = v.trim())),
              const SizedBox(height: 6),
              NeoDropdown<String>(
                hint: users.isEmpty ? 'Aucun compte trouvé' : 'Choisir le compte…',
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
            NeoTextField(controller: _name, label: _guest ? 'Nom complet :' : 'Nom sur le certificat (facultatif) :'),
            const SizedBox(height: 10),
            NeoDropdown<String>(
              label: 'Cours :',
              hint: 'Choisir le cours…',
              value: _courseId,
              items: [for (final c in courses) c.id],
              labelBuilder: (id) => courses.firstWhere((c) => c.id == id).title,
              onChanged: (v) => setState(() => _courseId = v),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: NeoTextField(controller: _score, label: 'Score (%) :', keyboard: TextInputType.number)),
                const SizedBox(width: 8),
                Expanded(
                  child: NeoDateField(
                    label: 'Date :',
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
                label: 'Activer la certification mentore',
                subtitle: 'Le compte devient mentore certifiée',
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
              label: _busy ? '…' : 'Émettre le certificat',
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
