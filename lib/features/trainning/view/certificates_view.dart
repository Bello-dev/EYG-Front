import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/current_user_provider.dart';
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
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('My Certificates'),
        centerTitle: true,
        elevation: 0,
      ),
      body: _buildBody(state, currentUser),
    );
  }

  Widget _buildBody(TrainingState state, AsyncValue<dynamic> currentUser) {
    if (state.isLoading && state.certificates.isEmpty) {
      return const CoursesListSkeleton();
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        currentUser.when(
          data: (user) => _buildRoleBanner(user?.role.value ?? 'MENTOR'),
          loading: () => _buildRoleBanner(null),
          error: (_, __) => const SizedBox.shrink(),
        ),
        if (state.certificates.isEmpty)
          const EmptyStateWidget(
            title: 'No Certificates Yet',
            subtitle: 'Complete courses and pass quizzes to earn certificates.',
            icon: Icons.emoji_events_outlined,
          )
        else
          ...List.generate(state.certificates.length, (index) {
            final cert = state.certificates[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.amber.shade200),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.workspace_premium_rounded,
                    color: Colors.amber.shade700,
                    size: 28,
                  ),
                ),
                title: Text(
                  cert.courseTitle.isNotEmpty
                      ? cert.courseTitle
                      : 'Certificate',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Certificate ${cert.certificateNumber.isNotEmpty ? cert.certificateNumber : cert.id}',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Issued ${_formatDate(cert.createdAt)}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        cert.pdfUrl != null && cert.pdfUrl!.isNotEmpty
                            ? 'PDF available'
                            : 'PDF generation pending',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.download_rounded, color: Colors.grey),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          cert.pdfUrl != null && cert.pdfUrl!.isNotEmpty
                              ? 'Opening certificate PDF for ${cert.courseTitle}. '
                              : 'Certificate PDF is not ready yet.',
                        ),
                      ),
                    );
                  },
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
              ? [Colors.green.shade600, Colors.green.shade400]
              : [Colors.blueGrey.shade700, Colors.blueGrey.shade500],
        ),
        borderRadius: BorderRadius.circular(16),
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
                  ? 'Mentor role is active.'
                  : 'Finish the course to unlock your Mentor role.',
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

  String _formatDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }
}
