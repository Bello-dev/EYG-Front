import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:omundu/core/layout/responsive.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../../admin/services/certificate_download.dart';
import '../../admin/services/certificate_share.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';
import '../services/pdf_download_open.dart';

/// Certificates View — lists user's earned certificates
class CertificatesView extends ConsumerStatefulWidget {
  const CertificatesView({super.key});

  @override
  ConsumerState<CertificatesView> createState() => _CertificatesViewState();
}

class _CertificatesViewState extends ConsumerState<CertificatesView> {
  String? _activeCertificateId;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(trainingProvider.notifier).loadCertificates();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final currentUser = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('training.certificates_title')),
        backgroundColor: AppColors.background,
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
        child: _buildBody(state, currentUser),
      ),
    );
  }

  Widget _buildBody(TrainingState state, AsyncValue<dynamic> currentUser) {
    if (state.isLoading && state.certificates.isEmpty) {
      return const CoursesListSkeleton();
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(trainingProvider.notifier).loadCertificates(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          currentUser.when(
            data: (user) => _buildRoleBanner(user?.role.value ?? 'MENTOR'),
            loading: () => _buildRoleBanner(null),
            error: (_, _) => const SizedBox.shrink(),
          ),
          if (state.certificates.isEmpty)
            EmptyStateWidget(
              title: tr('training.certificates_empty_title'),
              subtitle: tr('training.certificates_empty_subtitle'),
              icon: Icons.emoji_events_outlined,
            )
          else
            ...state.certificates.map(_buildCertificate),
        ],
      ),
    );
  }

  Widget _buildCertificate(CertificateModel cert) => Padding(
    padding: const EdgeInsets.only(bottom: 1),
    child: Material(
      color: AppColors.surface,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.pageHorizontalPadding,
          vertical: 16,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.equality.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.equalityDark,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cert.courseTitle.isNotEmpty
                        ? cert.courseTitle
                        : tr('training.certificate_fallback'),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(
                      'training.certificate_number',
                      namedArgs: {
                        'number': cert.certificateNumber.isNotEmpty
                            ? cert.certificateNumber
                            : cert.id,
                      },
                    ),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr(
                      'training.certificate_issued',
                      namedArgs: {'date': _formatDate(cert.createdAt)},
                    ),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _certificateAccessUrl(cert).isNotEmpty
                        ? tr('training.pdf_available')
                        : tr('training.pdf_pending'),
                    style: const TextStyle(
                      color: AppColors.impactDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_certificateAccessUrl(cert).isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _certificateActions(cert),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildRoleBanner(String? roleValue) {
    final isMentor = roleValue == 'MENTOR';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 1),
      padding: EdgeInsets.symmetric(
        horizontal: context.pageHorizontalPadding,
        vertical: 18,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isMentor
              ? [AppColors.impactDark, AppColors.impact]
              : [AppColors.primaryDeep, AppColors.primaryDark],
        ),
      ),
      child: Row(
        children: [
          Icon(
            isMentor ? Icons.verified_rounded : Icons.badge_outlined,
            color: Colors.white,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isMentor
                  ? tr('training.role_active')
                  : tr('training.role_unlock'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) => DateFormat('MMM d, yyyy').format(dt);

  String _certificateAccessUrl(CertificateModel cert) {
    final accessUrl = cert.accessUrl?.trim() ?? '';
    return accessUrl;
  }

  bool _isActionActive(CertificateModel cert) =>
      _activeCertificateId == cert.id;

  String _certificateFilename(CertificateModel cert) {
    final suffix = cert.certificateNumber.trim().isEmpty
        ? cert.id
        : cert.certificateNumber.trim();
    return 'Omundu_certificate_$suffix.pdf';
  }

  Widget _certificateActions(CertificateModel cert) {
    final active = _isActionActive(cert);
    final buttons = <Widget>[
      FilledButton.tonalIcon(
        onPressed: active ? null : () => _openCertificate(cert),
        icon: active
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.visibility_outlined),
        label: Text(tr('training.certificate_open')),
      ),
      FilledButton.icon(
        onPressed: active ? null : () => _downloadCertificate(cert),
        icon: const Icon(Icons.download_outlined),
        label: Text(tr('training.certificate_download')),
      ),
      OutlinedButton.icon(
        onPressed: active ? null : () => _shareCertificate(cert),
        icon: const Icon(Icons.share_outlined),
        label: Text(tr('training.certificate_share')),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final button in buttons) ...[
                button,
                if (button != buttons.last) const SizedBox(height: 8),
              ],
            ],
          );
        }
        return Wrap(spacing: 8, runSpacing: 8, children: buttons);
      },
    );
  }

  Future<void> _openCertificate(CertificateModel cert) async {
    final accessUrl = _certificateAccessUrl(cert);
    if (accessUrl.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('training.pdf_not_ready'))));
      return;
    }

    setState(() => _activeCertificateId = cert.id);
    try {
      final mediaCache = ref.read(mediaCacheServiceProvider);
      final cacheKey = 'certificate:${cert.id}';
      var localPath = await mediaCache.getCachedNetworkAssetPath(
        cacheKey: cacheKey,
      );
      localPath ??= await mediaCache.getOrDownloadNetworkAsset(
        cacheKey: cacheKey,
        remoteUrl: accessUrl,
        contentType: 'PDF_DOC',
        mimeType: 'application/pdf',
      );
      if (!mounted) return;
      final opened = await openLocalPdf(localPath);
      if (!mounted) return;
      if (!opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('training.pdf_open_chooser_hint'))),
        );
      }
    } catch (error, stackTrace) {
      AppLogger.e('Certificate open failed', error, stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('training.pdf_open_failed'))));
    } finally {
      if (mounted) {
        setState(() => _activeCertificateId = null);
      }
    }
  }

  Future<void> _downloadCertificate(CertificateModel cert) async {
    final accessUrl = _certificateAccessUrl(cert);
    if (accessUrl.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('training.pdf_not_ready'))));
      return;
    }

    setState(() => _activeCertificateId = cert.id);
    try {
      await downloadCertificate(
        url: accessUrl,
        filename: _certificateFilename(cert),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('training.certificate_download_started'))),
      );
    } catch (error, stackTrace) {
      AppLogger.e('Certificate download failed', error, stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('training.certificate_download_failed'))),
      );
    } finally {
      if (mounted) {
        setState(() => _activeCertificateId = null);
      }
    }
  }

  Future<void> _shareCertificate(CertificateModel cert) async {
    final accessUrl = _certificateAccessUrl(cert);
    if (accessUrl.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('training.pdf_not_ready'))));
      return;
    }

    setState(() => _activeCertificateId = cert.id);
    try {
      final path = await downloadCertificate(
        url: accessUrl,
        filename: _certificateFilename(cert),
        forSharing: true,
      );
      await shareCertificate(
        pathOrUrl: path,
        text: tr(
          'training.certificate_share_text',
          namedArgs: {
            'course': cert.courseTitle.isNotEmpty
                ? cert.courseTitle
                : tr('training.certificate_fallback'),
          },
        ),
      );
    } catch (error, stackTrace) {
      AppLogger.e('Certificate share failed', error, stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('training.certificate_share_failed'))),
      );
    } finally {
      if (mounted) {
        setState(() => _activeCertificateId = null);
      }
    }
  }
}
