import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/auth/access_control.dart';
import 'package:mentor_her/features/auth/model/user_model.dart';

void main() {
  UserModel userWithRole(UserRole role) => UserModel(
    id: role.value,
    phone: '+237600000000',
    displayName: role.value,
    role: role,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    profileComplete: true,
  );

  group('AccessControl', () {
    test('MENTEE cannot access mentor, supervisor, or admin workspaces', () {
      final user = userWithRole(UserRole.mentee);

      expect(AccessControl.hasMentorWorkspace(user), isFalse);
      expect(AccessControl.hasSupervisorWorkspace(user), isFalse);
      expect(AccessControl.hasAdminWorkspace(user), isFalse);
      expect(AccessControl.canAccessPath(user, '/mentees'), isFalse);
      expect(AccessControl.canAccessPath(user, '/reports'), isFalse);
      expect(AccessControl.canAccessPath(user, '/admin/risks'), isFalse);
      expect(AccessControl.canAccessPath(user, '/admin'), isFalse);
      expect(AccessControl.canAccessPath(user, '/admin/courses'), isFalse);
    });

    test('MENTOR can access mentor workspace only', () {
      final user = userWithRole(UserRole.mentor);

      expect(AccessControl.hasMentorWorkspace(user), isTrue);
      expect(AccessControl.hasSupervisorWorkspace(user), isFalse);
      expect(AccessControl.hasAdminWorkspace(user), isFalse);
      expect(AccessControl.canAccessPath(user, '/mentees/abc'), isTrue);
      expect(AccessControl.canAccessPath(user, '/reports'), isTrue);
      expect(AccessControl.canAccessPath(user, '/admin/risks'), isFalse);
      expect(AccessControl.canAccessPath(user, '/admin/courses'), isFalse);
    });

    test(
      'SECTOR_CHIEF can access supervision but not admin-only dashboard',
      () {
        final user = userWithRole(UserRole.sectorChief);

        expect(AccessControl.hasMentorWorkspace(user), isTrue);
        expect(AccessControl.hasSupervisorWorkspace(user), isTrue);
        expect(AccessControl.hasAdminWorkspace(user), isFalse);
        expect(AccessControl.canAccessPath(user, '/admin/risks'), isTrue);
        expect(AccessControl.canAccessPath(user, '/admin'), isFalse);
        expect(AccessControl.canAccessPath(user, '/admin/courses'), isFalse);
      },
    );

    test('ADMIN_HQ and SUPER_ADMIN can access all protected MVP areas', () {
      for (final role in [UserRole.adminHq, UserRole.superAdmin]) {
        final user = userWithRole(role);

        expect(AccessControl.hasMentorWorkspace(user), isTrue);
        expect(AccessControl.hasSupervisorWorkspace(user), isTrue);
        expect(AccessControl.hasAdminWorkspace(user), isTrue);
        expect(AccessControl.canAccessPath(user, '/admin'), isTrue);
        expect(AccessControl.canAccessPath(user, '/admin/courses'), isTrue);
        expect(AccessControl.canAccessPath(user, '/admin/courses/abc'), isTrue);
        expect(AccessControl.canAccessPath(user, '/admin/unlock'), isTrue);
        expect(AccessControl.canAccessPath(user, '/admin/pin-setup'), isTrue);
        expect(AccessControl.canAccessPath(user, '/admin/analytics'), isTrue);
        expect(AccessControl.canAccessPath(user, '/reports/risks'), isTrue);
        expect(AccessControl.requiresAdminDeviceUnlock('/admin'), isTrue);
        expect(
          AccessControl.requiresAdminDeviceUnlock('/admin/unlock'),
          isFalse,
        );
        expect(
          AccessControl.requiresAdminDeviceUnlock('/admin/pin-setup'),
          isTrue,
        );
        expect(
          AccessControl.canAccessPath(user, '/admin/certificates'),
          isTrue,
        );
        expect(AccessControl.canAccessPath(user, '/offline-learners'), isTrue);
      }
    });

    test('SECTOR_CHIEF can open offline learners but not admin unlock', () {
      final user = userWithRole(UserRole.sectorChief);
      expect(AccessControl.canAccessPath(user, '/offline-learners'), isTrue);
      expect(AccessControl.canAccessPath(user, '/admin/unlock'), isFalse);
      expect(AccessControl.canAccessPath(user, '/admin/courses/x'), isFalse);
    });
  });
}
