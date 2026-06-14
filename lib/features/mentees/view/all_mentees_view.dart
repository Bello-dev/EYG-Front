import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mentor_her/core/layout/responsive.dart';
import 'package:mentor_her/core/router/app_router.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:mentor_her/features/mentees/model/mentee_model.dart';
import 'package:mentor_her/features/mentees/widgets/new_mentee_modal.dart';
import 'package:mentor_her/features/mentorship/providers/mentorship_provider.dart';

class AllMenteesView extends ConsumerStatefulWidget {
  const AllMenteesView({super.key});

  @override
  ConsumerState<AllMenteesView> createState() => _AllMenteesViewState();
}

class _AllMenteesViewState extends ConsumerState<AllMenteesView> {
  String _selectedFilter = 'all';
  final List<String> _filters = ['all', 'enrolled', 'dropout_risk'];

  String _filterLabel(String filter) {
    switch (filter) {
      case 'enrolled':
        return tr('all_mentees.filter_enrolled');
      case 'dropout_risk':
        return tr('all_mentees.filter_dropout_risk');
      default:
        return tr('all_mentees.filter_all');
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(mentorshipProvider.notifier).loadMentees();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorshipProvider);
    final allMentees = state.mentees;
    final compact = context.screenWidth < 380;

    final filteredMentees = _selectedFilter == 'enrolled'
        ? allMentees
              .where((m) => m.schoolStatus == SchoolStatus.enrolled)
              .toList()
        : _selectedFilter == 'dropout_risk'
        ? allMentees
              .where((m) => m.schoolStatus == SchoolStatus.dropoutRisk)
              .toList()
        : allMentees;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          tr('all_mentees.title'),
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.black),
            onPressed: () {}, // Future filter expansion
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final created = await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => const NewMenteeModal(),
          );
          if (created == true && mounted) {
            await ref.read(mentorshipProvider.notifier).loadMentees();
          }
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // Filter Tabs
          Container(
            constraints: BoxConstraints(minHeight: compact ? 44 : 40),
            margin: EdgeInsets.symmetric(
              horizontal: context.pageHorizontalPadding,
              vertical: 8,
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _filters.map((filter) {
                final isSelected = _selectedFilter == filter;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedFilter = filter;
                    });
                  },
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: compact
                          ? (context.screenWidth -
                                    context.pageHorizontalPadding * 2 -
                                    8) /
                                2
                          : 0,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : const Color(0xFFF5F7FA),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _filterLabel(filter),
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey[600],
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 8),

          // Mentee List
          Expanded(
            child: Builder(
              builder: (context) {
                if (state.isLoading && state.mentees.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state.errorMessage != null && state.mentees.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.errorMessage!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => ref
                                .read(mentorshipProvider.notifier)
                                .loadMentees(),
                            child: Text(tr('all_mentees.retry')),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (filteredMentees.isEmpty) {
                  return Center(
                    child: Text(
                      tr('all_mentees.empty_filter'),
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(mentorshipProvider.notifier).loadMentees(),
                  child: ListView.builder(
                    padding: context.listPagePadding,
                    itemCount: filteredMentees.length,
                    itemBuilder: (context, index) {
                      final mentee = filteredMentees[index];
                      return _buildListCard(context, mentee);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListCard(BuildContext context, MenteeModel mentee) {
    final initials = mentee.fullName.isEmpty
        ? '?'
        : mentee.fullName
              .split(' ')
              .where((w) => w.isNotEmpty)
              .take(2)
              .map((w) => w[0])
              .join()
              .toUpperCase();

    final statusColor = switch (mentee.schoolStatus) {
      SchoolStatus.enrolled => const Color(0xFF2E7D32),
      SchoolStatus.dropoutRisk => const Color(0xFFEF6C00),
      SchoolStatus.droppedOut => const Color(0xFFC62828),
      SchoolStatus.graduated => const Color(0xFF1565C0),
    };

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.push(RoutePaths.menteeDetailPath(mentee.id)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              child: Text(
                initials,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mentee.fullName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    mentee.schoolName ?? tr('all_mentees.no_school'),
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: context.screenWidth < 380 ? 96 : 140,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  mentee.schoolStatus.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
