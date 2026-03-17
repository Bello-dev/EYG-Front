import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/mentorship/model/mentor_model.dart';
import 'package:mentor_her/features/auth/model/user_model.dart';

void main() {
  final sampleUser = UserModel(
    id: 'user-1',
    phone: '+237612345678',
    displayName: 'Dr. Sarah Mentor',
    role: UserRole.mentor,
    createdAt: DateTime(2024, 1, 1),
    updatedAt: DateTime(2024, 1, 1),
  );

  final sampleJson = {
    'user': {
      'id': 'user-1',
      'phone': '+237612345678',
      'displayName': 'Dr. Sarah Mentor',
      'role': 'MENTOR',
      'createdAt': '2024-01-01T00:00:00.000',
      'updatedAt': '2024-01-01T00:00:00.000',
    },
    'expertise': ['Technology', 'Leadership'],
    'yearsOfExperience': 10,
    'qualifications': ['PhD CS', 'MBA'],
    'hourlyRate': 50.0,
    'isAvailable': true,
    'maxMentees': 5,
    'currentMentees': 3,
    'rating': 4.5,
    'reviewCount': 20,
    'sessionsCompleted': 50,
    'languages': ['English', 'French'],
    'tagline': 'Empowering women in tech',
  };

  group('MentorModel constructor', () {
    test('creates with required fields only', () {
      final mentor = MentorModel(user: sampleUser);
      expect(mentor.user.id, 'user-1');
      expect(mentor.expertise, isEmpty);
      expect(mentor.yearsOfExperience, 0);
      expect(mentor.qualifications, isEmpty);
      expect(mentor.hourlyRate, isNull);
      expect(mentor.isAvailable, isTrue);
      expect(mentor.maxMentees, 5);
      expect(mentor.currentMentees, 0);
      expect(mentor.rating, 0.0);
      expect(mentor.reviewCount, 0);
      expect(mentor.sessionsCompleted, 0);
      expect(mentor.languages, ['English']);
      expect(mentor.tagline, isNull);
    });

    test('creates with all fields', () {
      final mentor = MentorModel(
        user: sampleUser,
        expertise: ['Tech', 'Science'],
        yearsOfExperience: 10,
        qualifications: ['PhD'],
        hourlyRate: 50.0,
        isAvailable: true,
        maxMentees: 10,
        currentMentees: 5,
        rating: 4.8,
        reviewCount: 100,
        sessionsCompleted: 200,
        languages: ['English', 'French'],
        tagline: 'Test tagline',
      );

      expect(mentor.expertise, ['Tech', 'Science']);
      expect(mentor.yearsOfExperience, 10);
      expect(mentor.qualifications, ['PhD']);
      expect(mentor.hourlyRate, 50.0);
      expect(mentor.maxMentees, 10);
      expect(mentor.currentMentees, 5);
      expect(mentor.rating, 4.8);
      expect(mentor.reviewCount, 100);
      expect(mentor.sessionsCompleted, 200);
      expect(mentor.languages, ['English', 'French']);
      expect(mentor.tagline, 'Test tagline');
    });
  });

  group('MentorModel.fromJson', () {
    test('parses complete JSON correctly', () {
      final mentor = MentorModel.fromJson(sampleJson);
      expect(mentor.user.id, 'user-1');
      expect(mentor.expertise, ['Technology', 'Leadership']);
      expect(mentor.yearsOfExperience, 10);
      expect(mentor.qualifications, ['PhD CS', 'MBA']);
      expect(mentor.hourlyRate, 50.0);
      expect(mentor.isAvailable, isTrue);
      expect(mentor.maxMentees, 5);
      expect(mentor.currentMentees, 3);
      expect(mentor.rating, 4.5);
      expect(mentor.reviewCount, 20);
      expect(mentor.sessionsCompleted, 50);
      expect(mentor.languages, ['English', 'French']);
      expect(mentor.tagline, 'Empowering women in tech');
    });

    test('uses defaults for missing optional fields', () {
      final json = {
        'user': {
          'id': 'user-2',
          'phone': '+237699887766',
          'displayName': 'Jane Mentor',
          'role': 'MENTOR',
          'createdAt': '2024-01-01T00:00:00.000',
          'updatedAt': '2024-01-01T00:00:00.000',
        },
      };
      final mentor = MentorModel.fromJson(json);
      expect(mentor.expertise, isEmpty);
      expect(mentor.yearsOfExperience, 0);
      expect(mentor.isAvailable, isTrue);
      expect(mentor.rating, 0.0);
      expect(mentor.languages, ['English']);
    });
  });

  group('MentorModel.toJson', () {
    test('serializes to JSON and back', () {
      final mentor = MentorModel.fromJson(sampleJson);
      final json = mentor.toJson();

      expect(json['expertise'], ['Technology', 'Leadership']);
      expect(json['yearsOfExperience'], 10);
      expect(json['rating'], 4.5);
      expect(json['tagline'], 'Empowering women in tech');
      expect(json['user'], isA<Map<String, dynamic>>());
    });

    test('round-trip serialization preserves data', () {
      final original = MentorModel.fromJson(sampleJson);
      final json = original.toJson();
      final restored = MentorModel.fromJson(json);

      expect(restored.user.id, original.user.id);
      expect(restored.expertise, original.expertise);
      expect(restored.rating, original.rating);
      expect(restored.sessionsCompleted, original.sessionsCompleted);
    });
  });

  group('Computed properties', () {
    test('canAcceptMentees true when available and under max', () {
      final mentor = MentorModel(
        user: sampleUser,
        isAvailable: true,
        maxMentees: 5,
        currentMentees: 3,
      );
      expect(mentor.canAcceptMentees, isTrue);
    });

    test('canAcceptMentees false when not available', () {
      final mentor = MentorModel(
        user: sampleUser,
        isAvailable: false,
        maxMentees: 5,
        currentMentees: 3,
      );
      expect(mentor.canAcceptMentees, isFalse);
    });

    test('canAcceptMentees false when at capacity', () {
      final mentor = MentorModel(
        user: sampleUser,
        isAvailable: true,
        maxMentees: 5,
        currentMentees: 5,
      );
      expect(mentor.canAcceptMentees, isFalse);
    });

    test('availableSlots calculates correctly', () {
      final mentor = MentorModel(
        user: sampleUser,
        maxMentees: 5,
        currentMentees: 3,
      );
      expect(mentor.availableSlots, 2);
    });

    test('availableSlots is zero at capacity', () {
      final mentor = MentorModel(
        user: sampleUser,
        maxMentees: 5,
        currentMentees: 5,
      );
      expect(mentor.availableSlots, 0);
    });
  });

  group('MentorModel.copyWith', () {
    test('copies with overridden fields', () {
      final original = MentorModel(
        user: sampleUser,
        rating: 4.0,
        isAvailable: true,
      );
      final copy = original.copyWith(rating: 4.5, isAvailable: false);

      expect(copy.rating, 4.5);
      expect(copy.isAvailable, isFalse);
      expect(copy.user.id, original.user.id);
    });

    test('copies without changes preserves original', () {
      final original = MentorModel.fromJson(sampleJson);
      final copy = original.copyWith();
      expect(copy.expertise, original.expertise);
      expect(copy.rating, original.rating);
    });
  });

  group('Equality', () {
    test('equals another MentorModel with same user ID', () {
      final m1 = MentorModel(user: sampleUser, rating: 4.0);
      final m2 = MentorModel(user: sampleUser, rating: 5.0);
      expect(m1, equals(m2));
    });

    test('not equal to MentorModel with different user ID', () {
      final otherUser = UserModel(
        id: 'user-other',
        phone: '+237699887766',
        displayName: 'Other',
        role: UserRole.mentor,
        createdAt: DateTime(2024),
        updatedAt: DateTime(2024),
      );
      final m1 = MentorModel(user: sampleUser);
      final m2 = MentorModel(user: otherUser);
      expect(m1, isNot(equals(m2)));
    });
  });

  group('toString', () {
    test('returns readable string', () {
      final mentor = MentorModel(user: sampleUser, rating: 4.5);
      expect(mentor.toString(), contains('Dr. Sarah Mentor'));
      expect(mentor.toString(), contains('4.5'));
    });
  });
}
