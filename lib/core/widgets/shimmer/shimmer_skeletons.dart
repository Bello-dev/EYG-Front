import 'package:flutter/material.dart';

import 'shimmer_loading.dart';

/// Pre-built shimmer skeleton screens for each feature.
///
/// Each skeleton mirrors the actual screen layout so the transition
/// from loading → content is seamless and professional.

// ─────────────────────────────────────────────
// REUSABLE SKELETON BUILDING BLOCKS
// ─────────────────────────────────────────────

/// A shimmer list-tile skeleton (avatar + two text lines).
class ShimmerListTile extends StatelessWidget {

  const ShimmerListTile({
    super.key,
    this.avatarSize = 48,
    this.hasSubtitle = true,
    this.hasTrailing = false,
  });
  final double avatarSize;
  final bool hasSubtitle;
  final bool hasTrailing;

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          ShimmerCircle(size: avatarSize),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerBox(height: 14, width: 160),
                if (hasSubtitle) ...[
                  const SizedBox(height: 8),
                  const ShimmerBox(height: 12, width: 100),
                ],
              ],
            ),
          ),
          if (hasTrailing) const ShimmerBox(height: 12, width: 48),
        ],
      ),
    );
}

/// A shimmer card skeleton with header + body lines.
class ShimmerCard extends StatelessWidget {

  const ShimmerCard({
    super.key,
    this.bodyLines = 3,
    this.height = 160,
    this.hasImage = false,
  });
  final int bodyLines;
  final double height;
  final bool hasImage;

  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasImage) ...[
            const ShimmerBox(height: 120, borderRadius: 12),
            const SizedBox(height: 12),
          ],
          const ShimmerBox(height: 16, width: 200),
          const SizedBox(height: 10),
          for (int i = 0; i < bodyLines; i++) ...[
            ShimmerBox(
              height: 12,
              width: i == bodyLines - 1 ? 140 : double.infinity,
            ),
            if (i < bodyLines - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
}

/// A small chip / tag shimmer.
class ShimmerChip extends StatelessWidget {

  const ShimmerChip({super.key, this.width = 72});
  final double width;

  @override
  Widget build(BuildContext context) => ShimmerBox(height: 28, width: width, borderRadius: 14);
}

// ─────────────────────────────────────────────
// COMPOSED PAGE SKELETONS
// ─────────────────────────────────────────────

/// Mentees list shimmer skeleton.
class MenteesListSkeleton extends StatelessWidget {
  const MenteesListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShimmerLoading(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search bar
          const Padding(
            padding: EdgeInsets.all(16),
            child: ShimmerBox(height: 48, borderRadius: 24),
          ),
          // List items
          for (int i = 0; i < 6; i++)
            const ShimmerListTile(avatarSize: 52, hasTrailing: true),
        ],
      ),
    );
}

/// Courses grid shimmer skeleton.
class CoursesListSkeleton extends StatelessWidget {
  const CoursesListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShimmerLoading(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          children: [
            const ShimmerBox(height: 190, borderRadius: 0),
            const SizedBox(height: 14),
            // Filter chips
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ShimmerChip(width: 86),
                  SizedBox(width: 8),
                  ShimmerChip(width: 118),
                  SizedBox(width: 8),
                  ShimmerChip(width: 76),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Featured + course cards
            const ShimmerCard(),
            for (int i = 0; i < 3; i++)
              const ShimmerCard(bodyLines: 2, height: 150),
          ],
        ),
      ),
    );
}

/// Course detail shimmer skeleton.
class CourseDetailSkeleton extends StatelessWidget {
  const CourseDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShimmerLoading(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero
            const ShimmerBox(height: 220, borderRadius: 0),
            const SizedBox(height: 18),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: ShimmerBox(height: 18, width: 220, borderRadius: 10),
            ),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: ShimmerBox(height: 12, width: 180),
            ),
            const SizedBox(height: 18),
            for (int i = 0; i < 3; i++) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ShimmerBox(height: 120, borderRadius: 26),
              ),
            ],
          ],
        ),
      ),
    );
}

/// Notifications list shimmer skeleton.
class NotificationsListSkeleton extends StatelessWidget {
  const NotificationsListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShimmerLoading(
      child: Column(
        children: [
          for (int i = 0; i < 8; i++) ...[
            const ShimmerListTile(avatarSize: 44, hasTrailing: true),
            if (i < 7) Divider(height: 1, color: Colors.grey.shade100),
          ],
        ],
      ),
    );
}

/// Reports list shimmer skeleton.
class ReportsListSkeleton extends StatelessWidget {
  const ReportsListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShimmerLoading(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          children: [
            // Summary stats row
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  for (int i = 0; i < 3; i++) ...[
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade100),
                        ),
                        child: const Column(
                          children: [
                            ShimmerBox(height: 28, width: 40),
                            SizedBox(height: 6),
                            ShimmerBox(height: 12, width: 56),
                          ],
                        ),
                      ),
                    ),
                    if (i < 2) const SizedBox(width: 10),
                  ],
                ],
              ),
            ),
            // Report cards
            for (int i = 0; i < 5; i++)
              const ShimmerCard(bodyLines: 2),
          ],
        ),
      ),
    );
}

/// Shop / wallet shimmer skeleton.
class ShopSkeleton extends StatelessWidget {
  const ShopSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShimmerLoading(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wallet card
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(height: 14, width: 100),
                  SizedBox(height: 12),
                  ShimmerBox(height: 36, width: 160),
                  SizedBox(height: 8),
                  ShimmerBox(height: 12, width: 120),
                ],
              ),
            ),
            // Section header
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: ShimmerBox(height: 18, width: 140),
            ),
            const SizedBox(height: 12),
            // Item grid (2 columns)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.85,
                children: List.generate(
                  4,
                  (_) => Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(height: 80, borderRadius: 12),
                        SizedBox(height: 10),
                        ShimmerBox(height: 14, width: 100),
                        SizedBox(height: 6),
                        ShimmerBox(height: 12, width: 60),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Events list shimmer skeleton.
class EventsListSkeleton extends StatelessWidget {
  const EventsListSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShimmerLoading(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          children: [
            for (int i = 0; i < 4; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade100),
                ),
                child: const Row(
                  children: [
                    // Date block
                    Column(
                      children: [
                        ShimmerBox(height: 20, width: 40),
                        SizedBox(height: 4),
                        ShimmerBox(height: 14, width: 28),
                      ],
                    ),
                    SizedBox(width: 16),
                    // Event info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerBox(height: 16, width: 180),
                          SizedBox(height: 8),
                          ShimmerBox(height: 12, width: 120),
                          SizedBox(height: 8),
                          ShimmerBox(height: 12, width: 80),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
}

/// Settings page shimmer skeleton.
class SettingsSkeleton extends StatelessWidget {
  const SettingsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShimmerLoading(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile header
            const Row(
              children: [
                ShimmerCircle(size: 72),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(height: 18, width: 140),
                      SizedBox(height: 8),
                      ShimmerBox(height: 14, width: 180),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            // Setting groups
            for (int g = 0; g < 3; g++) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: ShimmerBox(height: 12, width: 80),
              ),
              const SizedBox(height: 12),
              for (int i = 0; i < 3; i++) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      ShimmerCircle(size: 36),
                      SizedBox(width: 12),
                      Expanded(child: ShimmerBox(height: 14, width: 160)),
                      ShimmerBox(height: 14, width: 14),
                    ],
                  ),
                ),
                if (i < 2) const Divider(height: 1, color: Color(0xFFEEEEEE)),
              ],
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
}

/// Generic error state widget with retry.
class ErrorStateWidget extends StatelessWidget {

  const ErrorStateWidget({
    super.key,
    required this.message,
    required this.onRetry,
    this.icon = Icons.error_outline_rounded,
  });
  final String message;
  final VoidCallback onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
}

/// Generic empty state widget.
class EmptyStateWidget extends StatelessWidget {

  const EmptyStateWidget({
    super.key,
    required this.title,
    this.subtitle = '',
    this.icon = Icons.inbox_rounded,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
}
