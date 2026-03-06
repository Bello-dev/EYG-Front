import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_loading.dart';
import '../model/shop_models.dart';
import '../providers/shop_provider.dart';

/// Event Detail View — shows full event info with register/unregister
class EventDetailView extends ConsumerWidget {
  final String eventId;

  const EventDetailView({super.key, required this.eventId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopProvider);
    final event = state.events.isEmpty
        ? null
        : state.events.cast<EventModel?>().firstWhere(
              (e) => e!.id == eventId,
              orElse: () => null,
            );

    if (event == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ShimmerLoading(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: const [
                ShimmerBox(height: 200),
                SizedBox(height: 16),
                ShimmerBox(height: 24, width: 250),
                SizedBox(height: 12),
                ShimmerBox(height: 80),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: CustomScrollView(
        slivers: [
          // ── Hero Header ──
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.primary,
                      AppColors.primary.withValues(alpha: 0.6),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      Icon(
                        Icons.event_rounded,
                        size: 56,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          event.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              title: Text(
                event.title,
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),

          // ── Content ──
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Date & Location
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.calendar_today_rounded,
                          label: 'Date',
                          value: _formatDateRange(
                            event.startDate,
                            event.endDate,
                          ),
                        ),
                        if (event.location != null) ...[
                          const SizedBox(height: 12),
                          _InfoRow(
                            icon: Icons.location_on_rounded,
                            label: 'Location',
                            value: event.location!,
                          ),
                        ],
                        if (event.maxParticipants != null) ...[
                          const SizedBox(height: 12),
                          _InfoRow(
                            icon: Icons.people_rounded,
                            label: 'Capacity',
                            value:
                                '${event.currentParticipants ?? 0} / ${event.maxParticipants}',
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Status chips
                Wrap(
                  spacing: 8,
                  children: [
                    if (event.isUpcoming)
                      Chip(
                        avatar: const Icon(Icons.upcoming, size: 16),
                        label: const Text('Upcoming'),
                        backgroundColor: Colors.green.shade50,
                        side: BorderSide(color: Colors.green.shade200),
                      )
                    else
                      Chip(
                        avatar: const Icon(Icons.history, size: 16),
                        label: const Text('Past'),
                        backgroundColor: Colors.grey.shade100,
                      ),
                    if (event.isRegistered)
                      Chip(
                        avatar: const Icon(
                          Icons.check_circle,
                          size: 16,
                          color: Colors.green,
                        ),
                        label: const Text('Registered'),
                        backgroundColor: Colors.green.shade50,
                        side: BorderSide(color: Colors.green.shade200),
                      ),
                    if (event.isFull && !event.isRegistered)
                      Chip(
                        avatar: const Icon(
                          Icons.block,
                          size: 16,
                          color: Colors.red,
                        ),
                        label: const Text('Full'),
                        backgroundColor: Colors.red.shade50,
                        side: BorderSide(color: Colors.red.shade200),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // Description
                if (event.description != null) ...[
                  Text(
                    'About this event',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.description!,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      height: 1.5,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Register / Unregister button
                if (event.isUpcoming)
                  _buildActionButton(ref, state, event),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    WidgetRef ref,
    ShopState state,
    EventModel event,
  ) {
    if (event.isRegistered) {
      return OutlinedButton.icon(
        onPressed: state.isLoading
            ? null
            : () => ref
                .read(shopProvider.notifier)
                .unregisterFromEvent(event.id),
        icon: const Icon(Icons.cancel_outlined),
        label: const Text('Unregister'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    }

    return FilledButton.icon(
      onPressed: state.isLoading || event.isFull
          ? null
          : () =>
              ref.read(shopProvider.notifier).registerForEvent(event.id),
      icon: state.isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.event_available_rounded),
      label: Text(event.isFull ? 'Event Full' : 'Register'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  String _formatDateRange(DateTime start, DateTime? end) {
    final s = '${start.day}/${start.month}/${start.year}';
    if (end == null) return s;
    final e = '${end.day}/${end.month}/${end.year}';
    return '$s  –  $e';
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
