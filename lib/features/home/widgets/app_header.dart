import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/model/user_model.dart';

/// App Header Widget
///
/// Displays the MentorHer logo, quick links, and user summary with avatar.
class AppHeader extends ConsumerWidget {
  const AppHeader({super.key, this.unreadNotificationsCount = 0});

  final int unreadNotificationsCount;

  String _joinName(String? firstName, String? lastName) {
    final parts = <String>[
      if ((firstName ?? '').trim().isNotEmpty) firstName!.trim(),
      if ((lastName ?? '').trim().isNotEmpty) lastName!.trim(),
    ];

    return parts.join(' ');
  }

  String _getDisplayName(UserModel? user) {
    final candidates = [
      user?.displayName,
      user?.fullName,
      _joinName(user?.firstName, user?.lastName),
      user?.email?.split('@').first,
      user?.phone,
    ];

    for (final candidate in candidates) {
      final value = candidate?.trim() ?? '';
      if (value.isNotEmpty) return value;
    }

    return tr('home.header_fallback_name');
  }

  String _getInitials(UserModel? user) {
    final displayName = _getDisplayName(user);

    if (displayName == tr('home.header_fallback_name')) {
      return tr('home.header_fallback_initials');
    }

    final initials = displayName
        .split(RegExp(r'\s+'))
        .map((word) => word.isNotEmpty ? word[0] : '')
        .join()
        .toUpperCase();

    if (initials.isNotEmpty) {
      return initials.length > 2 ? initials.substring(0, 2) : initials;
    }

    final fallback = displayName.replaceAll(RegExp('[^A-Za-z0-9]'), '');
    if (fallback.isNotEmpty) {
      return fallback.length > 2
          ? fallback.substring(0, 2).toUpperCase()
          : fallback.toUpperCase();
    }

    return tr('home.header_fallback_initials');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsyncValue = ref.watch(currentUserProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.pageHorizontalPadding,
        14,
        context.pageHorizontalPadding,
        10,
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 150,
            alignment: Alignment.centerLeft,
            child: SvgPicture.asset(
              'assets/images/mentor_her_logo_horizontal.svg',
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: tr('home.header_shop'),
            onPressed: () => context.push(RoutePaths.shop),
            icon: const Icon(Icons.storefront_outlined, color: AppColors.primary),
          ),
          IconButton(
            tooltip: tr('home.header_events'),
            onPressed: () => context.push(RoutePaths.events),
            icon: const Icon(Icons.event_outlined, color: AppColors.primary),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                tooltip: tr('home.header_notifications'),
                onPressed: () => context.push(RoutePaths.notifications),
                icon: const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.primary,
                ),
              ),
              if (unreadNotificationsCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      unreadNotificationsCount > 9
                          ? '9+'
                          : '$unreadNotificationsCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Flexible(
            child: userAsyncValue.when(
              data: (user) {
                final displayName = _getDisplayName(user);
                final roleLabel =
                    user?.role.label ?? tr('home.header_profile_fallback');
                final initials = _getInitials(user);

                return GestureDetector(
                  onTap: () => context.push(RoutePaths.editProfile),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              displayName,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              roleLabel,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.24),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
              loading: () => Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
              error: (error, stackTrace) => GestureDetector(
                onTap: () => context.push(RoutePaths.editProfile),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tr('home.header_fallback_initials'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
