import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/responsive.dart';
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('notifications.title')),
        backgroundColor: AppColors.background,
        actions: [
          if (state.unreadCount > 0)
            TextButton(
              onPressed: () =>
                  ref.read(notificationProvider.notifier).markAllAsRead(),
              child: Text(tr('notifications.mark_all_read')),
            ),
        ],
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
      return EmptyStateWidget(
        title: tr('notifications.empty_title'),
        subtitle: tr('notifications.empty_subtitle'),
        icon: Icons.notifications_none_rounded,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(notificationProvider.notifier).loadNotifications();
        await ref.read(notificationProvider.notifier).loadUnreadCount();
      },
      child: ListView.separated(
        padding: context.listPagePadding,
        itemCount: state.notifications.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final notif = state.notifications[index];
          final isRead = notif.isRead;

          return DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isRead
                    ? AppColors.primary.withValues(alpha: 0.06)
                    : AppColors.primary.withValues(alpha: 0.16),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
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
                notif.title,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: isRead ? FontWeight.w700 : FontWeight.w900,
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
                        style: const TextStyle(
                          color: AppColors.textSecondary,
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
      case NotificationType.general:
        return Icons.notifications_outlined;
    }
  }
}
