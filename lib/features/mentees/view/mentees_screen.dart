import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/responsive.dart';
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
        title: Text(tr('mentees_screen.title')),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: tr('offline_learners.entry_from_mentees'),
            icon: const Icon(Icons.school_outlined),
            onPressed: () => context.push(RoutePaths.offlineLearners),
          ),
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
        title: tr('mentees_screen.empty_title'),
        subtitle: tr('mentees_screen.empty_subtitle'),
        icon: Icons.people_outline_rounded,
        actionLabel: tr('mentees_screen.add_mentee'),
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
            padding: EdgeInsets.fromLTRB(
              context.pageHorizontalPadding,
              16,
              context.pageHorizontalPadding,
              0,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (q) =>
                  ref.read(mentorshipProvider.notifier).setSearchQuery(q),
              decoration: InputDecoration(
                hintText: tr('mentees_screen.search_hint'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(mentorshipProvider.notifier).clearSearch();
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: context.pageHorizontalPadding,
                ),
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
                  school: mentee.schoolName ?? tr('mentees_screen.no_school'),
                  grade: mentee.grade,
                  age: mentee.age,
                  mentorName: mentee.isOwn ? null : mentee.mentorName,
                  onTap: () =>
                      context.push(RoutePaths.menteeDetailPath(mentee.id)),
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
  const _MenteeCard({
    required this.name,
    required this.school,
    this.grade,
    this.age,
    this.mentorName,
    required this.onTap,
  });
  final String name;
  final String school;
  final String? grade;
  final int? age;
  final String? mentorName;
  final VoidCallback onTap;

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
          [
            if ((mentorName ?? '').isNotEmpty)
              tr('mentees.followed_by', namedArgs: {'name': mentorName!}),
            school,
            if (grade != null)
              tr('mentees_screen.grade', namedArgs: {'grade': grade!}),
            if (age != null)
              tr('mentees_screen.age_yrs', namedArgs: {'age': '$age'}),
          ].join(' · '),
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
