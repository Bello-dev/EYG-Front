import '../../features/auth/model/user_model.dart';

/// Centralized frontend access rules mirroring backend role guards.
abstract final class AccessControl {
  static bool hasMentorWorkspace(UserModel user) =>
      user.role == UserRole.mentor ||
      user.role == UserRole.sectorChief ||
      user.role == UserRole.adminHq ||
      user.role == UserRole.superAdmin;

  static bool hasSupervisorWorkspace(UserModel user) =>
      user.role == UserRole.sectorChief ||
      user.role == UserRole.regionalDirector ||
      user.role == UserRole.adminHq ||
      user.role == UserRole.superAdmin;

  static bool hasAdminWorkspace(UserModel user) =>
      user.role == UserRole.adminHq || user.role == UserRole.superAdmin;

  static bool canAccessPath(UserModel user, String matchedLocation) {
    if (_isAdminOnlyRoute(matchedLocation)) {
      return hasAdminWorkspace(user);
    }
    if (_isSupervisorRoute(matchedLocation)) {
      return hasSupervisorWorkspace(user);
    }
    if (_isMentorRoute(matchedLocation)) {
      return hasMentorWorkspace(user);
    }
    return true;
  }

  /// Admin-HQ-only paths under `/admin` (not shared supervisor screens).
  static bool _isAdminOnlyRoute(String path) {
    if (path == '/admin' || path == '/admin/') return true;
    if (path.startsWith('/admin/unlock')) return true;
    if (path.startsWith('/admin/pin-setup')) return true;
    if (path.startsWith('/admin/users')) return true;
    if (path.startsWith('/admin/certificates')) return true;
    if (path.startsWith('/admin/courses')) return true;
    if (path.startsWith('/hq/users')) return true;
    if (path.startsWith('/hq/quotes')) return true;
    if (path.startsWith('/hq/certificates')) return true;
    return false;
  }

  /// Whether an ADMIN_HQ+ user must pass the device unlock gate for [path].
  static bool requiresAdminDeviceUnlock(String path) {
    if (path.startsWith('/hq')) return true;
    if (!path.startsWith('/admin')) return false;
    if (path.startsWith('/admin/unlock')) return false;
    // PIN setup requires unlock first, then is allowed even when pin_set is false.
    return true;
  }

  static bool _isSupervisorRoute(String path) {
    if (path == '/reports/risks' || path.startsWith('/reports/risks/')) {
      return true;
    }
    const prefixes = [
      '/team',
      '/review',
      '/hq',
      '/admin/risks',
      '/admin/mentors',
      '/admin/mentees',
      '/admin/reports',
      '/admin/sessions',
      '/admin/analytics',
      '/admin/proxy-report',
    ];
    return prefixes.any((prefix) => path == prefix || path.startsWith('$prefix/'));
  }

  static bool _isMentorRoute(String path) {
    if (path == '/mentees' || path.startsWith('/mentees/')) {
      return true;
    }
    if (path == '/offline-learners' || path.startsWith('/offline-learners/')) {
      return true;
    }
    if (path == '/reports' || path == '/reports/submit') return true;
    return path.startsWith('/reports/') && !path.startsWith('/reports/risks');
  }
}
