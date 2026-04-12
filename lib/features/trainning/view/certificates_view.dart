import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('My Certificates'),
        centerTitle: true,
        elevation: 0,
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(TrainingState state) {
    if (state.isLoading && state.certificates.isEmpty) {
      return const CoursesListSkeleton();
    }

    if (state.certificates.isEmpty) {
      return const EmptyStateWidget(
        title: 'No Certificates Yet',
        subtitle: 'Complete courses and pass quizzes to earn certificates.',
        icon: Icons.emoji_events_outlined,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: state.certificates.length,
      itemBuilder: (context, index) {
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
              cert.courseTitle.isNotEmpty ? cert.courseTitle : 'Certificate',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Issued ${_formatDate(cert.createdAt)}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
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
      },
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
