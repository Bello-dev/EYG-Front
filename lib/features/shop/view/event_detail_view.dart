import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/shimmer/shimmer_loading.dart';
import '../model/shop_models.dart';
import '../providers/shop_provider.dart';

/// Event Detail View — shows full event info with register/unregister
class EventDetailView extends ConsumerWidget {
  const EventDetailView({super.key, required this.eventId});
  final String eventId;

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
        backgroundColor: AppColors.background,
        appBar: AppBar(),
        body: const ShimmerLoading(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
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
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── Hero Header ──
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primaryDeep,
                      AppColors.primary,
                      AppColors.empowerment,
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
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              title: Text(event.title, style: const TextStyle(fontSize: 16)),
            ),
          ),

          // ── Content ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(0, 20, 0, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Date & Location
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: context.pageHorizontalPadding,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.symmetric(
                      horizontal: BorderSide(
                        color: AppColors.empowerment.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      _InfoRow(
                        icon: Icons.calendar_today_rounded,
                        label: tr('shop.event_date'),
                        value: _formatDateRange(event.startDate, event.endDate),
                      ),
                      if (event.location != null) ...[
                        const SizedBox(height: 14),
                        _InfoRow(
                          icon: Icons.location_on_rounded,
                          label: tr('shop.event_location'),
                          value: event.location!,
                        ),
                      ],
                      if (event.maxParticipants != null) ...[
                        const SizedBox(height: 14),
                        _InfoRow(
                          icon: Icons.people_rounded,
                          label: tr('shop.event_capacity'),
                          value: tr(
                            'shop.event_capacity_value',
                            namedArgs: {
                              'current': '${event.currentParticipants ?? 0}',
                              'max': '${event.maxParticipants}',
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Status chips
                Wrap(
                  spacing: 8,
                  children: [
                    if (event.isUpcoming)
                      Chip(
                        avatar: const Icon(Icons.upcoming, size: 16),
                        label: Text(tr('shop.event_upcoming')),
                        backgroundColor: AppColors.success.withValues(
                          alpha: 0.1,
                        ),
                        side: BorderSide(
                          color: AppColors.success.withValues(alpha: 0.2),
                        ),
                      )
                    else
                      Chip(
                        avatar: const Icon(Icons.history, size: 16),
                        label: Text(tr('shop.event_past')),
                        backgroundColor: AppColors.surfaceVariant,
                      ),
                    if (event.isRegistered)
                      Chip(
                        avatar: const Icon(
                          Icons.check_circle,
                          size: 16,
                          color: AppColors.success,
                        ),
                        label: Text(tr('shop.event_registered')),
                        backgroundColor: AppColors.success.withValues(
                          alpha: 0.1,
                        ),
                        side: BorderSide(
                          color: AppColors.success.withValues(alpha: 0.2),
                        ),
                      ),
                    if (event.isFull && !event.isRegistered)
                      Chip(
                        avatar: const Icon(
                          Icons.block,
                          size: 16,
                          color: AppColors.error,
                        ),
                        label: Text(tr('shop.event_full')),
                        backgroundColor: AppColors.error.withValues(alpha: 0.1),
                        side: BorderSide(
                          color: AppColors.error.withValues(alpha: 0.2),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // Description
                if (event.description != null) ...[
                  Text(
                    tr('shop.event_about'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.description!,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.5,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Register / Unregister button
                if (event.isUpcoming) _buildActionButton(ref, state, event),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(WidgetRef ref, ShopState state, EventModel event) {
    if (event.isRegistered) {
      return OutlinedButton.icon(
        onPressed: state.isLoading
            ? null
            : () =>
                  ref.read(shopProvider.notifier).unregisterFromEvent(event.id),
        icon: const Icon(Icons.cancel_outlined),
        label: Text(tr('shop.unregister')),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      );
    }

    return FilledButton.icon(
      onPressed: state.isLoading || event.isFull
          ? null
          : () => ref.read(shopProvider.notifier).registerForEvent(event.id),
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
      label: Text(
        event.isFull ? tr('shop.event_full_button') : tr('shop.register'),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.empowerment.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(icon, size: 20, color: AppColors.empowerment),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 14,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
