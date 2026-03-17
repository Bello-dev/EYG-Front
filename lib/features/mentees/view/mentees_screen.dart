import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../../mentorship/providers/mentorship_provider.dart';

/// Mentees Screen — lists all mentees fetched from GET /mentors/mentees/
///
/// Shows shimmer skeleton while loading, error state with retry,
/// and empty state with add-mentee CTA.
class MenteesScreen extends ConsumerStatefulWidget {
  const MenteesScreen({super.key});

  @override
  ConsumerState<MenteesScreen> createState() => _MenteesScreenState();
}

class _MenteesScreenState extends ConsumerState<MenteesScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(mentorshipProvider.notifier).loadMentees();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorshipProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('My Mentees'),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_rounded),
            onPressed: () => context.push(RoutePaths.addMentee),
          ),
        ],
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(MentorshipState state) {
    // Error state
    if (state.errorMessage != null && state.mentees.isEmpty) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () => ref.read(mentorshipProvider.notifier).loadMentees(),
      );
    }

    // Loading state
    if (state.isLoading && state.mentees.isEmpty) {
      return const MenteesListSkeleton();
    }

    // Empty state
    if (state.mentees.isEmpty) {
      return EmptyStateWidget(
        title: 'No Mentees Yet',
        subtitle: 'Start by adding your first mentee to track their progress.',
        icon: Icons.people_outline_rounded,
        actionLabel: 'Add Mentee',
        onAction: () => context.push(RoutePaths.addMentee),
      );
    }

    // Data state
    return RefreshIndicator(
      onRefresh: () => ref.read(mentorshipProvider.notifier).loadMentees(),
      child: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (q) =>
                  ref.read(mentorshipProvider.notifier).setSearchQuery(q),
              decoration: InputDecoration(
                hintText: 'Search mentees...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          ref
                              .read(mentorshipProvider.notifier)
                              .clearSearch();
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              ),
            ),
          ),
          // Mentee list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: state.filteredMentees.length,
              itemBuilder: (context, index) {
                final mentee = state.filteredMentees[index];
                return _MenteeCard(
                  name: mentee.fullName,
                  school: mentee.schoolName ?? 'No school',
                  grade: mentee.grade,
                  age: mentee.age,
                  onTap: () => context.push(
                    RoutePaths.menteeDetailPath(mentee.id),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MenteeCard extends StatelessWidget {
  final String name;
  final String school;
  final String? grade;
  final int? age;
  final VoidCallback onTap;

  const _MenteeCard({
    required this.name,
    required this.school,
    this.grade,
    this.age,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final initials = name.isNotEmpty
        ? name.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join()
        : '?';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 26,
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          child: Text(
            initials.toUpperCase(),
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        subtitle: Text(
          [school, if (grade != null) 'Grade $grade', if (age != null) '$age yrs']
              .join(' · '),
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
