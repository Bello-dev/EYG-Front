import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/main_shell_scaffold.dart';
import '../../../core/widgets/shimmer/shimmer_skeletons.dart';
import '../../auth/model/user_model.dart';
import '../model/notification_model.dart';
import '../providers/notification_provider.dart';
import '../utils/notification_navigation.dart';

/// Full notification detail with body text and contextual action button.
class NotificationDetailView extends ConsumerStatefulWidget {
  const NotificationDetailView({super.key, required this.notificationId});

  final String notificationId;

  @override
  ConsumerState<NotificationDetailView> createState() =>
      _NotificationDetailViewState();
}

class _NotificationDetailViewState
    extends ConsumerState<NotificationDetailView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_ensureLoaded);
  }

  Future<void> _ensureLoaded() async {
    final notifier = ref.read(notificationProvider.notifier);
    final existing = notifier.findById(widget.notificationId);
    if (existing == null) {
      await notifier.loadNotifications();
    }
    if (!mounted) return;
    final notif = ref
        .read(notificationProvider.notifier)
        .findById(widget.notificationId);
    if (notif != null && !notif.isRead) {
      await notifier.markAsRead(notif.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationProvider);
    final notification = state.notifications
        .cast<NotificationModel?>()
        .firstWhere((n) => n?.id == widget.notificationId, orElse: () => null);
    final user = ref.watch(currentUserProvider).value;

    return MainShellScaffold(
      appBar: AppBar(
        title: Text(tr('notifications.detail_title')),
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
        child: _buildBody(context, state, notification, user),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    NotificationState state,
    NotificationModel? notification,
    UserModel? user,
  ) {
    if (state.isLoading && notification == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: NotificationsListSkeleton(),
      );
    }

    if (notification == null) {
      return EmptyStateWidget(
        title: tr('notifications.not_found_title'),
        subtitle: tr('notifications.not_found_subtitle'),
        icon: Icons.notifications_off_outlined,
      );
    }

    final action = NotificationNavigation.resolve(notification, user: user);
    final formattedDate = DateFormat.yMMMd(
      context.locale.languageCode,
    ).add_jm().format(notification.createdAt.toLocal());

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        context.pageHorizontalPadding,
        20,
        context.pageHorizontalPadding,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DetailHeader(notification: notification),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (notification.hasTitle) ...[
                  Text(
                    notification.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  notification.body.isNotEmpty
                      ? notification.body
                      : tr('notifications.no_body'),
                  style: TextStyle(
                    fontSize: notification.hasTitle ? 15 : 20,
                    fontWeight: notification.hasTitle
                        ? FontWeight.w400
                        : FontWeight.w900,
                    height: 1.55,
                    color: notification.hasTitle
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 16,
                      color: AppColors.textSecondary.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formattedDate,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (!notification.isRead) ...[
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tr('notifications.unread_badge'),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.push(action.route),
              icon: Icon(_actionIcon(action.icon)),
              label: Text(tr(action.labelKey)),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _actionIcon(NotificationActionIcon icon) {
    switch (icon) {
      case NotificationActionIcon.course:
        return Icons.school_rounded;
      case NotificationActionIcon.mentee:
        return Icons.person_rounded;
      case NotificationActionIcon.event:
        return Icons.event_rounded;
      case NotificationActionIcon.shop:
        return Icons.storefront_rounded;
      case NotificationActionIcon.report:
        return Icons.assessment_rounded;
      case NotificationActionIcon.risk:
        return Icons.warning_amber_rounded;
      case NotificationActionIcon.admin:
        return Icons.admin_panel_settings_rounded;
      case NotificationActionIcon.home:
        return Icons.home_rounded;
    }
  }
}

class _DetailHeader extends StatelessWidget {
  const _DetailHeader({required this.notification});

  final NotificationModel notification;

  @override
  Widget build(BuildContext context) {
    final typeLabel = _typeLabel(notification.backendType);

    return Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.primary.withValues(alpha: 0.14),
          child: Icon(
            _typeIcon(notification.type),
            color: AppColors.primary,
            size: 28,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                typeLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr('notifications.detail_subtitle'),
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _typeLabel(String backendType) {
    final key = 'notifications.type_${backendType.toLowerCase()}';
    final translated = tr(key);
    if (translated != key) return translated.toUpperCase();
    return backendType.replaceAll('_', ' ');
  }

  IconData _typeIcon(NotificationType type) {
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
