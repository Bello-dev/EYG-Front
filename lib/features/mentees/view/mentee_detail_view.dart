import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_loading.dart';
import '../../mentees/model/mentee_model.dart';
import '../../mentorship/providers/mentorship_provider.dart';

/// Mentee Detail View — shows full info about a single mentee
class MenteeDetailView extends ConsumerWidget {
  final String menteeId;

  const MenteeDetailView({super.key, required this.menteeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mentorshipProvider);

    // Find mentee from already-loaded list
    final mentee = state.mentees.isEmpty
        ? null
        : state.mentees.cast<MenteeModel?>().firstWhere(
              (m) => m!.id == menteeId,
              orElse: () => null,
            );

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: mentee == null
          ? _buildLoading()
          : _buildContent(context, mentee),
    );
  }

  Widget _buildLoading() {
    return ShimmerLoading(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(color: Colors.grey.shade200),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const ShimmerBox(height: 24, width: 200),
                const SizedBox(height: 16),
                const ShimmerBox(height: 80),
                const SizedBox(height: 16),
                const ShimmerBox(height: 80),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, MenteeModel mentee) {
    final initials = mentee.fullName
        .split(' ')
        .map((w) => w.isNotEmpty ? w[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    return CustomScrollView(
      slivers: [
        // ── Hero Header ──
        SliverAppBar(
          expandedHeight: 220,
          pinned: true,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary,
                    AppColors.primary.withValues(alpha: 0.7),
                  ],
                ),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 32),
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      child: Text(
                        initials,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      mentee.fullName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor(mentee.schoolStatus)
                            .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        mentee.schoolStatus.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            title: Text(
              mentee.fullName,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),

        // ── Detail Cards ──
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Personal Info
              _InfoCard(
                title: 'Personal Information',
                icon: Icons.person_outline_rounded,
                children: [
                  _InfoRow('Full Name', mentee.fullName),
                  if (mentee.age != null)
                    _InfoRow('Age', '${mentee.age} years'),
                  _InfoRow('Status', mentee.schoolStatus.label),
                ],
              ),
              const SizedBox(height: 12),

              // School Info
              if (mentee.schoolStatus == SchoolStatus.enrolled)
                _InfoCard(
                  title: 'School Information',
                  icon: Icons.school_outlined,
                  children: [
                    if (mentee.schoolName != null)
                      _InfoRow('School', mentee.schoolName!),
                    if (mentee.grade != null)
                      _InfoRow('Grade', mentee.grade!),
                  ],
                ),
              const SizedBox(height: 12),

              // Notes
              if (mentee.notes != null && mentee.notes!.isNotEmpty)
                _InfoCard(
                  title: 'Notes',
                  icon: Icons.notes_outlined,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Text(
                        mentee.notes!,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 12),

              // Dates
              _InfoCard(
                title: 'Dates',
                icon: Icons.calendar_today_outlined,
                children: [
                  _InfoRow(
                    'Added On',
                    _formatDate(mentee.createdAt),
                  ),
                  _InfoRow(
                    'Last Updated',
                    _formatDate(mentee.updatedAt),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Color _statusColor(SchoolStatus status) {
    switch (status) {
      case SchoolStatus.enrolled:
        return Colors.green;
      case SchoolStatus.droppedOut:
        return Colors.orange;
      case SchoolStatus.neverEnrolled:
        return Colors.red;
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _InfoCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade800,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
