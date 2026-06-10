import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../providers/training_provider.dart';

/// Certificates View — lists user's earned certificates
class CertificatesView extends ConsumerStatefulWidget {
  const CertificatesView({super.key});

  @override
  ConsumerState<CertificatesView> createState() => _CertificatesViewState();
}

class _CertificatesViewState extends ConsumerState<CertificatesView> {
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
      padding: context.listPagePadding,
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
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: AppColors.equality.withValues(alpha: 0.22),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.equality.withValues(alpha: 0.1),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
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
                        cert.pdfUrl != null && cert.pdfUrl!.isNotEmpty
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
                  icon: const Icon(
                    Icons.download_rounded,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () => _downloadCertificate(cert.pdfUrl, cert.courseTitle),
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
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isMentor
              ? [AppColors.impactDark, AppColors.impact]
              : [AppColors.primaryDeep, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: (isMentor ? AppColors.impact : AppColors.primary).withValues(
              alpha: 0.16,
            ),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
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

  Future<void> _downloadCertificate(String? pdfUrl, String courseTitle) async {
    if (pdfUrl == null || pdfUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('training.pdf_not_ready'))),
      );
      return;
    }

    final uri = Uri.parse(pdfUrl);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;

    if (launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('training.pdf_opening', namedArgs: {'course': courseTitle}),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('training.pdf_open_failed'))),
      );
    }
  }
}
