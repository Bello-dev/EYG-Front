import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/auth/access_control.dart';
import 'package:omundu/features/auth/model/user_model.dart';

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
    test('field imports are restricted to HQ administrators', () {
      for (final role in UserRole.values) {
        expect(
          AccessControl.canAccessPath(userWithRole(role), '/hq/imports'),
          role == UserRole.adminHq || role == UserRole.superAdmin,
        );
      }
    });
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

    test('staff roles can follow the learner LMS without admin authoring', () {
      const trainingPaths = [
        '/formation',
        '/courses',
        '/courses/abc',
        '/courses/abc/modules/mod',
        '/courses/abc/quiz',
        '/courses/abc/final-quiz',
        '/certificates',
      ];
      for (final role in [
        UserRole.mentee,
        UserRole.mentor,
        UserRole.sectorChief,
        UserRole.regionalDirector,
        UserRole.adminHq,
        UserRole.superAdmin,
      ]) {
        final user = userWithRole(role);
        expect(AccessControl.canFollowTraining(user), isTrue);
        for (final path in trainingPaths) {
          expect(
            AccessControl.canAccessPath(user, path),
            isTrue,
            reason: '$role $path',
          );
        }
      }

      final chief = userWithRole(UserRole.sectorChief);
      final director = userWithRole(UserRole.regionalDirector);
      final admin = userWithRole(UserRole.adminHq);
      expect(AccessControl.showsOwnTrainingEntry(chief), isTrue);
      expect(AccessControl.showsOwnTrainingEntry(director), isTrue);
      expect(AccessControl.showsOwnTrainingEntry(admin), isTrue);
      expect(
        AccessControl.showsOwnTrainingEntry(userWithRole(UserRole.mentor)),
        isFalse,
      );
      expect(
        AccessControl.showsOwnTrainingEntry(userWithRole(UserRole.mentee)),
        isFalse,
      );
      expect(AccessControl.canAccessPath(chief, '/admin/courses'), isFalse);
      expect(
        AccessControl.canAccessPath(director, '/hq/certificates'),
        isFalse,
      );
      expect(AccessControl.requiresAdminDeviceUnlock('/courses'), isFalse);
    });

    test('SECTOR_CHIEF can open offline learners but not admin unlock', () {
      final user = userWithRole(UserRole.sectorChief);
      expect(AccessControl.canAccessPath(user, '/offline-learners'), isTrue);
      expect(AccessControl.canAccessPath(user, '/admin/unlock'), isFalse);
      expect(AccessControl.canAccessPath(user, '/admin/courses/x'), isFalse);
    });
  });
}
