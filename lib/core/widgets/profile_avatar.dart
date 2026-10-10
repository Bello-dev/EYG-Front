import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../features/auth/model/user_model.dart';
import '../theme/app_colors.dart';
import 'local_cached_image.dart';

/// Circular profile avatar with photo, initials, or loading state.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.size,
    this.photoUrl,
    this.initials,
    this.onTap,
    this.loading = false,
    this.useGradientBackground = true,
  });

  const ProfileAvatar.loading({
    super.key,
    required this.size,
    this.useGradientBackground = true,
  }) : photoUrl = null,
       initials = null,
       onTap = null,
       loading = true;

  final double size;
  final String? photoUrl;
  final String? initials;
  final VoidCallback? onTap;
  final bool loading;
  final bool useGradientBackground;

  @override
  Widget build(BuildContext context) {
    final imageUrl = photoUrl?.trim();
    final child = loading
        ? SizedBox(
            width: size * 0.35,
            height: size * 0.35,
            child: const CircularProgressIndicator(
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
            fallback: _AvatarInitials(
              initials: initials ?? '',
              fontSize: size * 0.28,
              color: useGradientBackground ? Colors.white : AppColors.primary,
            ),
          )
        : _AvatarInitials(
            initials: initials ?? '',
            fontSize: size * 0.28,
            color: useGradientBackground ? Colors.white : AppColors.primary,
          );

    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: useGradientBackground
            ? const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: useGradientBackground ? null : const Color(0xFFE2E8F0),
        shape: BoxShape.circle,
        boxShadow: useGradientBackground
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.24),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: child,
    );

    if (onTap == null) return avatar;

    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: avatar,
    );
  }

  static String initialsForUser(UserModel? user) {
    final displayName = displayNameForUser(user);
    if (displayName == tr('home.header_fallback_name')) {
      return tr('home.header_fallback_initials');
    }

    final fromName = displayName
        .split(RegExp(r'\s+'))
        .map((word) => word.isNotEmpty ? word[0] : '')
        .join()
        .toUpperCase();

    if (fromName.isNotEmpty) {
      return fromName.length > 2 ? fromName.substring(0, 2) : fromName;
    }

    final fallback = displayName.replaceAll(RegExp('[^A-Za-z0-9]'), '');
    if (fallback.isNotEmpty) {
      return fallback.length > 2
          ? fallback.substring(0, 2).toUpperCase()
          : fallback.toUpperCase();
    }

    return tr('home.header_fallback_initials');
  }

  static String displayNameForUser(UserModel? user) {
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

  static String _joinName(String? firstName, String? lastName) {
    final parts = <String>[
      if ((firstName ?? '').trim().isNotEmpty) firstName!.trim(),
      if ((lastName ?? '').trim().isNotEmpty) lastName!.trim(),
    ];
    return parts.join(' ');
  }

  static String _stableAssetToken(String value) => value.codeUnits
      .fold<int>(0x811c9dc5, (hash, codeUnit) {
        final next = hash ^ codeUnit;
        return (next * 0x01000193) & 0x7fffffff;
      })
      .toRadixString(16)
      .padLeft(8, '0');
}

class _AvatarInitials extends StatelessWidget {
  const _AvatarInitials({
    required this.initials,
    required this.fontSize,
    this.color = Colors.white,
  });

  final String initials;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    initials,
    style: TextStyle(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      fontFamily: 'Outfit',
    ),
  );
}
