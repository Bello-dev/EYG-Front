import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/mentorship/model/session_model.dart';

void main() {
  group('SessionModel', () {
    final testJson = {
      'id': 'session_1',
      'mentorId': 'mentor_1',
      'menteeId': 'mentee_1',
      'title': 'Leadership Workshop',
      'description': 'A session on leadership skills',
      'scheduledAt': '2025-06-15T14:00:00.000Z',
      'durationMinutes': 60,
      'status': 'scheduled',
      'type': 'virtual',
      'meetingLink': 'https://meet.example.com/abc',
      'createdAt': '2024-01-01T00:00:00.000Z',
      'updatedAt': '2024-01-02T00:00:00.000Z',
    };

    test('fromJson creates valid SessionModel', () {
      final session = SessionModel.fromJson(testJson);

      expect(session.id, 'session_1');
      expect(session.mentorId, 'mentor_1');
      expect(session.menteeId, 'mentee_1');
      expect(session.title, 'Leadership Workshop');
      expect(session.durationMinutes, 60);
      expect(session.status, SessionStatus.scheduled);
      expect(session.type, SessionType.virtual);
    });

    test('toJson produces valid map', () {
      final session = SessionModel.fromJson(testJson);
      final json = session.toJson();

      expect(json['id'], 'session_1');
      expect(json['status'], 'scheduled');
      expect(json['type'], 'virtual');
    });

    test('endTime is calculated correctly', () {
      final session = SessionModel.fromJson(testJson);
      final expected = session.scheduledAt.add(
        Duration(minutes: session.durationMinutes),
      );

      expect(session.endTime, expected);
    });

    test('isUpcoming returns true for future scheduled session', () {
      final futureSession = SessionModel.fromJson({
        ...testJson,
        'scheduledAt': DateTime.now()
            .add(const Duration(days: 7))
            .toIso8601String(),
      });

      expect(futureSession.isUpcoming, isTrue);
    });

    test('isUpcoming returns false for past session', () {
      final pastSession = SessionModel.fromJson({
        ...testJson,
        'scheduledAt': DateTime.now()
            .subtract(const Duration(days: 7))
            .toIso8601String(),
      });

      expect(pastSession.isUpcoming, isFalse);
    });

    test('copyWith creates new instance with overrides', () {
      final session = SessionModel.fromJson(testJson);
      final updated = session.copyWith(
        title: 'Updated Title',
        status: SessionStatus.completed,
      );

      expect(updated.title, 'Updated Title');
      expect(updated.status, SessionStatus.completed);
      expect(updated.id, session.id);
    });

    test('equality is based on id', () {
      final s1 = SessionModel.fromJson(testJson);
      final s2 = SessionModel.fromJson(testJson);
      final s3 = SessionModel.fromJson({...testJson, 'id': 'different'});

      expect(s1, equals(s2));
      expect(s1, isNot(equals(s3)));
    });

    test('fromJson handles optional fields', () {
      final minimalJson = {
        'id': 'session_2',
        'mentorId': 'mentor_1',
        'menteeId': 'mentee_1',
        'title': 'Test',
        'scheduledAt': '2024-06-15T14:00:00.000Z',
        'status': 'scheduled',
        'type': 'virtual',
        'createdAt': '2024-01-01T00:00:00.000Z',
        'updatedAt': '2024-01-01T00:00:00.000Z',
      };

      final session = SessionModel.fromJson(minimalJson);

      expect(session.description, isNull);
      expect(session.meetingLink, isNull);
      expect(session.location, isNull);
      expect(session.notes, isNull);
      expect(session.rating, isNull);
      expect(session.feedback, isNull);
    });
  });

  group('SessionStatus', () {
    test('fromString returns correct status', () {
      expect(SessionStatus.fromString('scheduled'), SessionStatus.scheduled);
      expect(SessionStatus.fromString('in_progress'), SessionStatus.inProgress);
      expect(SessionStatus.fromString('completed'), SessionStatus.completed);
      expect(SessionStatus.fromString('cancelled'), SessionStatus.cancelled);
    });

    test('fromString returns scheduled for unknown', () {
      expect(SessionStatus.fromString('unknown'), SessionStatus.scheduled);
    });

    test('value returns correct string', () {
      expect(SessionStatus.scheduled.value, 'scheduled');
      expect(SessionStatus.inProgress.value, 'in_progress');
      expect(SessionStatus.completed.value, 'completed');
      expect(SessionStatus.cancelled.value, 'cancelled');
    });
  });
}
