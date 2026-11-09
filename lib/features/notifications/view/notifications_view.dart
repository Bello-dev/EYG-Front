import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:omundu/core/neo/neo_page.dart';

import '../../../core/layout/horizontal_menu.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/neo/neo_dialogs.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/main_shell_scaffold.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../model/notification_model.dart';
import '../providers/notification_provider.dart';

/// Notifications View — lists notifications from GET /notifications/
class NotificationsView extends ConsumerStatefulWidget {
  const NotificationsView({super.key});

  @override
  ConsumerState<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends ConsumerState<NotificationsView> {
  String _category = 'priority';
  bool _clearing = false;

  Future<void> _clearAll() async {
    if (_clearing) return;
    final confirmed = await showNeoConfirm(
      context,
      title: tr('home_updates.clear_notifications'),
      message: tr('home_updates.clear_confirm'),
      confirmLabel: tr('home_updates.clear_notifications'),
      danger: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _clearing = true);
    try {
      await ref.read(notificationProvider.notifier).clearAll();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('common.network_error'))));
      }
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(notificationProvider.notifier)
          .loadNotifications(category: _category);
      ref.read(notificationProvider.notifier).loadUnreadCount();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationProvider);

    return MainShellScaffold(
      appBar: NeoAppBar(
        eyebrow: 'Notifications',
        title: Text(tr('notifications.title')),
        actions: [
          IconButton(
            tooltip: tr('home_updates.clear_notifications'),
            onPressed: _clearing ? null : _clearAll,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          if (state.unreadCount > 0)
            IconButton(
              tooltip: tr('notifications.mark_all_read'),
              onPressed: () =>
                  ref.read(notificationProvider.notifier).markAllAsRead(),
              icon: const Icon(Icons.done_all),
            ),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(color: Color(0xFFF2F5FA)),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: HorizontalMenuBar(
                children: [
                  for (final category in [
                    'priority',
                    'all',
                    'reports',
                    'mentoring',
                    'learning',
                    'unread',
                  ])
                    ChoiceChip(
                      label: Text(tr('home_updates.filter_$category')),
                      selected: _category == category,
                      onSelected: (_) {
                        setState(() => _category = category);
                        ref
                            .read(notificationProvider.notifier)
                            .loadNotifications(category: category);
                      },
                    ),
                ],
              ),
            ),
            Expanded(child: _buildBody(context, state)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, NotificationState state) {
    if (state.errorMessage != null && state.notifications.isEmpty) {
      return ErrorStateWidget(
        message: state.errorMessage!,
        onRetry: () =>
            ref.read(notificationProvider.notifier).loadNotifications(),
      );
    }

    if (state.isLoading && state.notifications.isEmpty) {
      return const NotificationsListSkeleton();
    }

    if (state.notifications.isEmpty) {
      return SingleChildScrollView(
        child: EmptyStateWidget(
          title: tr(
            _category == 'all'
                ? 'notifications.empty_title'
                : 'home_updates.empty_filter',
          ),
          subtitle: tr(
            _category == 'all'
                ? 'notifications.empty_subtitle'
                : 'home_updates.empty_filter_hint',
          ),
          icon: Icons.notifications_none_rounded,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(notificationProvider.notifier).loadNotifications();
        await ref.read(notificationProvider.notifier).loadUnreadCount();
      },
      child: ListView.separated(
        padding: EdgeInsets.zero,
        itemCount: state.notifications.length + (state.hasNextPage ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 1),
        itemBuilder: (context, index) {
          if (index == state.notifications.length) {
            return TextButton(
              onPressed: state.isLoading
                  ? null
                  : ref.read(notificationProvider.notifier).loadMore,
              child: Text(tr('home_updates.load_more')),
            );
          }
          final notif = state.notifications[index];
          final isRead = notif.isRead;

          return Material(
            color: AppColors.surface,
            shape: Border.symmetric(
              horizontal: BorderSide(
                color: isRead
                    ? AppColors.primary.withValues(alpha: 0.06)
                    : AppColors.primary.withValues(alpha: 0.16),
              ),
            ),
            child: ListTile(
              contentPadding: EdgeInsets.symmetric(
                horizontal: context.pageHorizontalPadding,
                vertical: 10,
              ),
              leading: CircleAvatar(
                radius: 22,
                backgroundColor: isRead
                    ? AppColors.surfaceVariant
                    : AppColors.primary.withValues(alpha: 0.12),
                child: Icon(
                  _getIcon(notif.type),
                  size: 20,
                  color: isRead ? AppColors.textSecondary : AppColors.primary,
                ),
              ),
              title: Text(
                notif.listTitle,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: isRead ? FontWeight.w700 : FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              subtitle: notif.hasListSubtitle
                  ? Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        notif.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    )
                  : null,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isRead)
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary.withValues(alpha: 0.5),
                  ),
                ],
              ),
              onTap: () =>
                  context.push(RoutePaths.notificationDetailPath(notif.id)),
            ),
          );
        },
      ),
    );
  }

  IconData _getIcon(NotificationType type) {
    switch (type) {
      case NotificationType.session:
        return Icons.assessment_outlined;
      case NotificationType.goal:
        return Icons.school_outlined;
      case NotificationType.message:
        return Icons.people_outlined;
      case NotificationType.reminder:
        return Icons.event_outlined;
      case NotificationType.system:
        return Icons.settings_outlined;
      case NotificationType.progress:
        return Icons.trending_up_rounded;
      case NotificationType.quote:
        return Icons.format_quote_rounded;
      case NotificationType.alert:
        return Icons.warning_amber_rounded;
      case NotificationType.community:
        return Icons.storefront_outlined;
      case NotificationType.general:
        return Icons.notifications_outlined;
    }
  }
}
