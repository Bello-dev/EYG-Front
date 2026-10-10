import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/platform/ios_webkit.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/local_cached_image.dart';
import '../../auth/model/user_model.dart';
import '../../notifications/providers/notification_provider.dart';

/// App Header Widget
///
/// Displays the Omundu logo, quick links, and profile avatar.
/// The unread notifications badge reads [notificationProvider] directly,
/// so it stays in sync across all tabs and after reading notifications.
class AppHeader extends ConsumerWidget {
  const AppHeader({super.key});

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
    final unreadNotificationsCount = ref
        .watch(notificationProvider)
        .unreadCount;
    final width = MediaQuery.sizeOf(context).width;
    final veryCompact = width < 360;
    final compact = width < 430;
    final iconSize = veryCompact
        ? 36.0
        : compact
        ? 38.0
        : 44.0;
    final logoWidth = veryCompact
        ? 112.0
        : compact
        ? 138.0
        : 176.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        veryCompact ? 12 : context.pageHorizontalPadding,
        14,
        veryCompact ? 12 : context.pageHorizontalPadding,
        10,
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: iconSize + 4,
              constraints: BoxConstraints(maxWidth: logoWidth),
              alignment: Alignment.centerLeft,
              child: SvgPicture.asset(
                'assets/images/omundu_logo_horizontal.svg',
                alignment: Alignment.centerLeft,
              ),
            ),
          ),
          SizedBox(width: veryCompact ? 2 : 6),
          _HeaderIconButton(
            tooltip: tr('home.header_shop'),
            icon: Icons.storefront_outlined,
            onPressed: () => context.push(RoutePaths.shop),
            size: iconSize,
          ),
          _HeaderIconButton(
            tooltip: tr('home.header_events'),
            icon: Icons.event_outlined,
            onPressed: () => context.push(RoutePaths.events),
            size: iconSize,
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              _HeaderIconButton(
                tooltip: tr('home.header_notifications'),
                onPressed: () => context.push(RoutePaths.notifications),
                icon: Icons.notifications_outlined,
                size: iconSize,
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
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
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
          SizedBox(width: veryCompact ? 2 : 6),
          userAsyncValue.when(
            data: (user) => _ProfileAvatarButton(
              size: iconSize,
              initials: _getInitials(user),
              photoUrl: user?.photoUrl,
              onTap: () => context.push(RoutePaths.editProfile),
            ),
            loading: () => _ProfileAvatarButton.loading(size: iconSize),
            error: (error, stackTrace) => _ProfileAvatarButton(
              size: iconSize,
              initials: tr('home.header_fallback_initials'),
              onTap: () => context.push(RoutePaths.editProfile),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatarButton extends StatelessWidget {
  const _ProfileAvatarButton({
    required this.size,
    required this.initials,
    required this.onTap,
    this.photoUrl,
  }) : loading = false;

  const _ProfileAvatarButton.loading({required this.size})
    : initials = '',
      onTap = null,
      photoUrl = null,
      loading = true;

  final double size;
  final String initials;
  final String? photoUrl;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final imageUrl = photoUrl?.trim();
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
          boxShadow: isIosWebKitBrowser
              ? null
              : [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.24),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        child: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : imageUrl != null && imageUrl.isNotEmpty
            ? LocalCachedImage(
                url: imageUrl,
                cacheKey: 'profile-avatar-${_stableAssetToken(imageUrl)}',
                width: size,
                height: size,
                fit: BoxFit.cover,
                fallback: _AvatarInitials(initials: initials),
              )
            : _AvatarInitials(initials: initials),
      ),
    );
  }

  String _stableAssetToken(String value) => value.codeUnits
      .fold<int>(0x811c9dc5, (hash, codeUnit) {
        final next = hash ^ codeUnit;
        return (next * 0x01000193) & 0x7fffffff;
      })
      .toRadixString(16)
      .padLeft(8, '0');
}

class _AvatarInitials extends StatelessWidget {
  const _AvatarInitials({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) => Text(
    initials,
    style: const TextStyle(
      color: Colors.white,
      fontSize: 15,
      fontWeight: FontWeight.bold,
    ),
  );
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    required this.size,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: IconButton(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tight(Size.square(size)),
      onPressed: onPressed,
      icon: Icon(icon, color: AppColors.primary, size: size <= 38 ? 20 : 22),
    ),
  );
}
