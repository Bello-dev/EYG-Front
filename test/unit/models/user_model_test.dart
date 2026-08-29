import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/auth/model/user_model.dart';

void main() {
  group('UserModel', () {
    final testJson = {
      'id': 'user_123',
      'phone': '+237612345678',
      'email': 'test@example.com',
      'displayName': 'Test User',
      'firstName': 'Test',
      'lastName': 'User',
      'photoUrl': 'https://example.com/photo.jpg',
      'bio': 'A test bio',
      'country_code': 'CH',
      'city': 'Genève',
      'role': 'MENTOR',
      'createdAt': '2024-01-01T00:00:00.000Z',
      'updatedAt': '2024-01-02T00:00:00.000Z',
      'profileComplete': true,
      'isBanned': false,
    };

    test('fromJson creates valid UserModel', () {
      final user = UserModel.fromJson(testJson);

      expect(user.id, 'user_123');
      expect(user.phone, '+237612345678');
      expect(user.email, 'test@example.com');
      expect(user.displayName, 'Test User');
      expect(user.firstName, 'Test');
      expect(user.lastName, 'User');
      expect(user.countryCode, 'CH');
      expect(user.city, 'Genève');
      expect(user.role, UserRole.mentor);
      expect(user.profileComplete, isTrue);
      expect(user.isBanned, isFalse);
    });

    test('toJson produces valid map', () {
      final user = UserModel.fromJson(testJson);
      final json = user.toJson();

      expect(json['id'], 'user_123');
      expect(json['phone'], '+237612345678');
      expect(json['email'], 'test@example.com');
      expect(json['countryCode'], 'CH');
      expect(json['city'], 'Genève');
      expect(json['role'], 'MENTOR');
    });

    test('fromJson -> toJson roundtrip', () {
      final user = UserModel.fromJson(testJson);
      final json = user.toJson();
      final roundtripped = UserModel.fromJson(json);

      expect(roundtripped.id, user.id);
      expect(roundtripped.phone, user.phone);
      expect(roundtripped.email, user.email);
      expect(roundtripped.displayName, user.displayName);
      expect(roundtripped.role, user.role);
    });

    test('empty factory creates default user', () {
      final user = UserModel.empty();

      expect(user.id, '');
      expect(user.phone, '');
      expect(user.role, UserRole.mentee);
    });

    test('copyWith creates new instance with overrides', () {
      final user = UserModel.fromJson(testJson);
      final updated = user.copyWith(
        displayName: 'Updated Name',
        isBanned: true,
      );

      expect(updated.displayName, 'Updated Name');
      expect(updated.isBanned, isTrue);
      expect(updated.id, user.id); // unchanged
      expect(updated.phone, user.phone); // unchanged
    });

    test('fullName returns first + last name', () {
      final user = UserModel.fromJson(testJson);
      expect(user.fullName, 'Test User');
    });

    test('fullName returns displayName when no first/last', () {
      final user = UserModel(
        id: '1',
        phone: '+237600000000',
        displayName: 'Display',
        role: UserRole.mentor,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      expect(user.fullName, 'Display');
    });

    test('isMentor returns true for mentor role', () {
      final mentor = UserModel.fromJson({...testJson, 'role': 'MENTOR'});
      expect(mentor.isMentor, isTrue);
      expect(mentor.isMentee, isFalse);
      expect(mentor.hasMentorWorkspaceAccess, isTrue);
    });

    test('isMentee returns true for mentee role', () {
      final mentee = UserModel.fromJson({...testJson, 'role': 'MENTEE'});
      expect(mentee.isMentee, isTrue);
      expect(mentee.isMentor, isFalse);
      expect(mentee.hasMentorWorkspaceAccess, isFalse);
    });

    test('isSectorChief returns true for sector chief role', () {
      final chief = UserModel.fromJson({...testJson, 'role': 'SECTOR_CHIEF'});
      expect(chief.isSectorChief, isTrue);
      expect(chief.hasSupervisorAccess, isTrue);
    });

    test('isAdmin returns true for admin roles', () {
      final admin = UserModel.fromJson({...testJson, 'role': 'ADMIN_HQ'});
      expect(admin.isAdmin, isTrue);

      final superAdmin = UserModel.fromJson({
        ...testJson,
        'role': 'SUPER_ADMIN',
      });
      expect(superAdmin.isAdmin, isTrue);
    });

    test('equality is based on id', () {
      final user1 = UserModel.fromJson(testJson);
      final user2 = UserModel.fromJson(testJson);
      final user3 = UserModel.fromJson({...testJson, 'id': 'different_id'});

      expect(user1, equals(user2));
      expect(user1, isNot(equals(user3)));
    });

    test('hashCode is based on id', () {
      final user1 = UserModel.fromJson(testJson);
      final user2 = UserModel.fromJson(testJson);

      expect(user1.hashCode, equals(user2.hashCode));
    });

    test('fromJson handles missing optional fields', () {
      final minimalJson = {
        'id': 'user_1',
        'phone': '+237600000000',
        'displayName': 'Test',
        'role': 'MENTOR',
        'createdAt': '2024-01-01T00:00:00.000Z',
        'updatedAt': '2024-01-01T00:00:00.000Z',
      };

      final user = UserModel.fromJson(minimalJson);

      expect(user.firstName, isNull);
      expect(user.lastName, isNull);
      expect(user.photoUrl, isNull);
      expect(user.bio, isNull);
      expect(user.email, isNull);
      expect(user.dateOfBirth, isNull);
      expect(user.profileComplete, isFalse);
      expect(user.isBanned, isFalse);
    });

    test('placeholder em_ phone is not a real phone', () {
      final user = UserModel.fromJson({
        'id': 'email-user',
        'phone_number': 'em_deadbeef1234',
        'email': 'a@test.com',
        'role': 'MENTEE',
        'createdAt': '2024-01-01T00:00:00.000Z',
        'updatedAt': '2024-01-01T00:00:00.000Z',
      });

      expect(user.hasRealPhone, isFalse);
      expect(user.hasRealEmail, isTrue);
      expect(user.displayName, isEmpty);
    });

    test('phone-only user needs an email', () {
      final user = UserModel.fromJson({
        'id': 'phone-user',
        'phone': '+237655000000',
        'role': 'MENTEE',
        'createdAt': '2024-01-01T00:00:00.000Z',
        'updatedAt': '2024-01-01T00:00:00.000Z',
      });

      expect(user.hasRealPhone, isTrue);
      expect(user.hasRealEmail, isFalse);
    });
  });

  group('UserRole', () {
    test('fromString returns correct enum', () {
      expect(UserRole.fromString('MENTOR'), UserRole.mentor);
      expect(UserRole.fromString('SECTOR_CHIEF'), UserRole.sectorChief);
      expect(UserRole.fromString('ADMIN_HQ'), UserRole.adminHq);
      expect(UserRole.fromString('SUPER_ADMIN'), UserRole.superAdmin);
    });

    test('fromString returns mentee for unknown value', () {
      expect(UserRole.fromString('unknown'), UserRole.mentee);
    });

    test('value returns correct string', () {
      expect(UserRole.mentor.value, 'MENTOR');
      expect(UserRole.sectorChief.value, 'SECTOR_CHIEF');
      expect(UserRole.adminHq.value, 'ADMIN_HQ');
      expect(UserRole.superAdmin.value, 'SUPER_ADMIN');
    });

    test('labelKey returns localization keys', () {
      expect(UserRole.mentor.labelKey, 'auth.role_mentor');
      expect(UserRole.sectorChief.labelKey, 'auth.role_sector_chief');
      expect(UserRole.adminHq.labelKey, 'auth.role_admin_hq');
      expect(UserRole.superAdmin.labelKey, 'auth.role_super_admin');
    });
  });
}
