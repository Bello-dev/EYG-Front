import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/main_shell_scaffold.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../providers/shop_provider.dart';

/// Events View — lists upcoming events from GET /shop/events/
class EventsView extends ConsumerStatefulWidget {
  const EventsView({super.key});

  @override
  ConsumerState<EventsView> createState() => _EventsViewState();
}

class _EventsViewState extends ConsumerState<EventsView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(shopProvider.notifier).loadEvents();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopProvider);

    return MainShellScaffold(
      appBar: AppBar(
        title: Text(tr('shop.events_title')),
        backgroundColor: AppColors.background,
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.background,
              AppColors.surfaceTint,
              AppColors.backgroundWarm,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: _buildBody(context, state),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ShopState state) {
    if (state.isLoading && state.events.isEmpty) {
      return const EventsListSkeleton();
    }

    if (state.events.isEmpty) {
      return EmptyStateWidget(
        title: tr('shop.events_empty_title'),
        subtitle: tr('shop.events_empty_subtitle'),
        icon: Icons.event_outlined,
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(shopProvider.notifier).loadEvents(),
      child: ListView.builder(
        padding: EdgeInsets.zero,
        itemCount: state.events.length,
        itemBuilder: (context, index) {
          final event = state.events[index];
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 1),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.symmetric(
                horizontal: BorderSide(
                  color: AppColors.empowerment.withValues(alpha: 0.1),
                ),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.pageHorizontalPadding,
                vertical: 16,
              ),
              child: Row(
                children: [
                  // Date badge
                  Container(
                    width: 56,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.empowerment.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 20,
                          color: AppColors.empowerment,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${event.startDate.day}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.empowerment,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Event info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (event.location != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  event.location!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 32,
                          child: event.isRegistered
                              ? OutlinedButton(
                                  onPressed: () => ref
                                      .read(shopProvider.notifier)
                                      .unregisterFromEvent(event.id),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    foregroundColor: AppColors.textSecondary,
                                  ),
                                  child: Text(tr('shop.unregister')),
                                )
                              : FilledButton(
                                  onPressed: () => ref
                                      .read(shopProvider.notifier)
                                      .registerForEvent(event.id),
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    backgroundColor: AppColors.primary,
                                  ),
                                  child: Text(tr('shop.register')),
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
