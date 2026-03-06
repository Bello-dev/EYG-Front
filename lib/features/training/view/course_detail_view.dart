import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../providers/training_provider.dart';

/// Course Detail View — shows course modules & quiz info
class CourseDetailView extends ConsumerStatefulWidget {
  final String courseId;
  const CourseDetailView({super.key, required this.courseId});

  @override
  ConsumerState<CourseDetailView> createState() => _CourseDetailViewState();
}

class _CourseDetailViewState extends ConsumerState<CourseDetailView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(trainingProvider.notifier).loadCourseDetail(widget.courseId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingProvider);
    final course = state.selectedCourse;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(course?.title ?? 'Course'),
        centerTitle: true,
        elevation: 0,
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(TrainingState state) {
    if (state.errorMessage != null && state.selectedCourse == null) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(trainingProvider.notifier)
            .loadCourseDetail(widget.courseId),
      );
    }

    if (state.isLoading && state.selectedCourse == null) {
      return const CourseDetailSkeleton();
    }

    final course = state.selectedCourse;
    if (course == null) {
      return const EmptyStateWidget(
        title: 'Course Not Found',
        icon: Icons.search_off_rounded,
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Course header card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.integrity, AppColors.integrityDark],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (course.description != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    course.description!,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    _StatChip(
                      icon: Icons.book_outlined,
                      label: '${course.modules.length} modules',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Modules section
          const Text(
            'Modules',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          if (course.modules.isNotEmpty)
            ...course.modules.asMap().entries.map((entry) {
              final i = entry.key;
              final module = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        AppColors.primary.withValues(alpha: 0.1),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  title: Text(
                    module.title,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  trailing:
                      const Icon(Icons.play_circle_outline_rounded, size: 28),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }
}
