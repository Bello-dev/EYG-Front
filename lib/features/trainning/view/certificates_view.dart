import 'dart:io';

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/training_models.dart';
import '../providers/training_provider.dart';
import '../widgets/secure_pdf_reader.dart';

/// Certificates View — lists user's earned certificates
class CertificatesView extends ConsumerStatefulWidget {
  const CertificatesView({super.key});

  @override
  ConsumerState<CertificatesView> createState() => _CertificatesViewState();
}

class _CertificatesViewState extends ConsumerState<CertificatesView> {
  bool _openingCertificate = false;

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

    return ListView(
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
          ...List.generate(state.certificates.length, (index) {
            final cert = state.certificates[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 1),
              child: Material(
                color: AppColors.surface,
                shape: Border.symmetric(
                  horizontal: BorderSide(
                    color: AppColors.equality.withValues(alpha: 0.22),
                  ),
                ),
                child: ListTile(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: context.pageHorizontalPadding,
                    vertical: 16,
                  ),
                  leading: Container(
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
                  title: Text(
                    cert.courseTitle.isNotEmpty
                        ? cert.courseTitle
                        : tr('training.certificate_fallback'),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                        const SizedBox(height: 4),
                        Text(
                          _certificateAccessUrl(cert).isNotEmpty
                              ? tr('training.pdf_available')
                              : tr('training.pdf_pending'),
                          style: const TextStyle(
                            color: AppColors.impactDark,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: tr('training.pdf_secure_reader_title'),
                    icon: _openingCertificate
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.visibility_rounded,
                            color: AppColors.textSecondary,
                          ),
                    onPressed: _openingCertificate
                        ? null
                        : () => _openCertificate(cert),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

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

  Future<void> _openCertificate(CertificateModel cert) async {
    final accessUrl = _certificateAccessUrl(cert);
    if (accessUrl.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('training.pdf_not_ready'))));
      return;
    }

    setState(() => _openingCertificate = true);
    String? path;
    try {
      final tempDir = await getTemporaryDirectory();
      path =
          '${tempDir.path}/certificate_${cert.id}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await Dio().download(accessUrl, path);
      if (!mounted) return;
      setState(() => _openingCertificate = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('training.pdf_opening', namedArgs: {'course': cert.courseTitle}),
          ),
        ),
      );
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(cert.courseTitle)),
            body: SafeArea(
              child: SecurePdfReader(
                filePath: path,
                title: cert.courseTitle,
                isFullscreen: true,
                onPageChanged:
                    ({
                      required pageNumber,
                      required pagesViewed,
                      required totalPages,
                    }) {},
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _openingCertificate = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('training.pdf_open_failed'))));
    } finally {
      if (mounted && _openingCertificate) {
        setState(() => _openingCertificate = false);
      }
      if (path != null) {
        try {
          final file = File(path);
          if (file.existsSync()) {
            file.deleteSync();
          }
        } catch (_) {}
      }
    }
  }
}
