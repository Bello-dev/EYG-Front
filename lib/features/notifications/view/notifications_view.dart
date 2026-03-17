import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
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
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(notificationProvider.notifier).loadNotifications();
      ref.read(notificationProvider.notifier).loadUnreadCount();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: true,
        elevation: 0,
        actions: [
          if (state.unreadCount > 0)
            TextButton(
              onPressed: () =>
                  ref.read(notificationProvider.notifier).markAllAsRead(),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(NotificationState state) {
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
      return const EmptyStateWidget(
        title: 'No Notifications',
        subtitle: "You're all caught up!",
        icon: Icons.notifications_none_rounded,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(notificationProvider.notifier).loadNotifications();
        await ref.read(notificationProvider.notifier).loadUnreadCount();
      },
      child: ListView.separated(
        itemCount: state.notifications.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, color: Colors.grey.shade200),
        itemBuilder: (context, index) {
          final notif = state.notifications[index];
          final isRead = notif.isRead;

          return ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            tileColor: isRead ? null : AppColors.primary.withValues(alpha: 0.03),
            leading: CircleAvatar(
              radius: 22,
              backgroundColor: isRead
                  ? Colors.grey.shade200
                  : AppColors.primary.withValues(alpha: 0.12),
              child: Icon(
                _getIcon(notif.type),
                size: 20,
                color: isRead ? Colors.grey : AppColors.primary,
              ),
            ),
            title: Text(
              notif.title,
              style: TextStyle(
                fontWeight: isRead ? FontWeight.w400 : FontWeight.w600,
                fontSize: 15,
              ),
            ),
            subtitle: notif.body.isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      notif.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  )
                : null,
            trailing: !isRead
                ? Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  )
                : null,
            onTap: () {
              if (!isRead) {
                ref.read(notificationProvider.notifier).markAsRead(notif.id);
              }
            },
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
      case NotificationType.general:
        return Icons.notifications_outlined;
    }
  }
}
