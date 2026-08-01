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

  static bool _isAdminOnlyRoute(String path) =>
      path == '/admin' ||
      path == '/admin/users' ||
      path == '/admin/certificates' ||
      path == '/admin/courses';

  static bool _isSupervisorRoute(String path) {
    if (path == '/reports/risks' || path.startsWith('/reports/risks/')) {
      return true;
    }
    return path == '/admin/risks' ||
        path == '/admin/mentors' ||
        path == '/admin/mentees' ||
        path == '/admin/sessions' ||
        path == '/admin/analytics' ||
        path == '/admin/proxy-report';
  }

  static bool _isMentorRoute(String path) {
    if (path == '/mentees' || path.startsWith('/mentees/')) {
      return true;
    }
    if (path == '/offline-learners' || path.startsWith('/offline-learners/')) {
      return true;
    }
    return path == '/reports' || path == '/reports/submit';
  }
}
