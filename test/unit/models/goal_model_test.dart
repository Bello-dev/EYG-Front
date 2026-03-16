import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/goals/model/goal_model.dart';

void main() {
  group('GoalModel', () {
    final testJson = {
      'id': 'goal_1',
      'userId': 'user_1',
      'title': 'Learn Flutter',
      'description': 'Master Flutter development',
      'category': 'academic',
      'targetDate': '2025-12-31T00:00:00.000Z',
      'status': 'active',
      'progress': 45,
      'priority': 'high',
      'milestones': [
        {
          'id': 'm1',
          'title': 'Complete basics',
          'isCompleted': true,
          'completedAt': '2024-06-01T00:00:00.000Z',
        },
        {
          'id': 'm2',
          'title': 'Build first app',
          'isCompleted': false,
        },
      ],
      'createdAt': '2024-01-01T00:00:00.000Z',
      'updatedAt': '2024-06-01T00:00:00.000Z',
    };

    test('fromJson creates valid GoalModel', () {
      final goal = GoalModel.fromJson(testJson);

      expect(goal.id, 'goal_1');
      expect(goal.userId, 'user_1');
      expect(goal.title, 'Learn Flutter');
      expect(goal.category, GoalCategory.academic);
      expect(goal.status, GoalStatus.active);
      expect(goal.progress, 45);
      expect(goal.priority, GoalPriority.high);
      expect(goal.milestones, hasLength(2));
    });

    test('toJson produces valid map', () {
      final goal = GoalModel.fromJson(testJson);
      final json = goal.toJson();

      expect(json['id'], 'goal_1');
      expect(json['category'], 'academic');
      expect(json['status'], 'active');
      expect(json['progress'], 45);
    });

    test('isCompleted returns true for completed goals', () {
      final goal = GoalModel.fromJson({
        ...testJson,
        'status': 'completed',
      });
      expect(goal.isCompleted, isTrue);
    });

    test('isCompleted returns false for active goals', () {
      final goal = GoalModel.fromJson(testJson);
      expect(goal.isCompleted, isFalse);
    });

    test('isOverdue returns true for past target date', () {
      final goal = GoalModel.fromJson({
        ...testJson,
        'targetDate': '2020-01-01T00:00:00.000Z',
        'status': 'active',
      });
      expect(goal.isOverdue, isTrue);
    });

    test('isOverdue returns false for completed goal', () {
      final goal = GoalModel.fromJson({
        ...testJson,
        'targetDate': '2020-01-01T00:00:00.000Z',
        'status': 'completed',
      });
      expect(goal.isOverdue, isFalse);
    });

    test('isOverdue returns false when no target date', () {
      final json = Map<String, dynamic>.from(testJson);
      json.remove('targetDate');
      final goal = GoalModel.fromJson(json);
      expect(goal.isOverdue, isFalse);
    });

    test('copyWith creates updated copy', () {
      final goal = GoalModel.fromJson(testJson);
      final updated = goal.copyWith(
        progress: 75,
        status: GoalStatus.completed,
      );

      expect(updated.progress, 75);
      expect(updated.status, GoalStatus.completed);
      expect(updated.id, goal.id);
      expect(updated.title, goal.title);
    });

    test('fromJson handles missing optional fields', () {
      final minimalJson = {
        'id': 'goal_2',
        'userId': 'user_1',
        'title': 'Test Goal',
        'createdAt': '2024-01-01T00:00:00.000Z',
        'updatedAt': '2024-01-01T00:00:00.000Z',
      };

      final goal = GoalModel.fromJson(minimalJson);

      expect(goal.description, isNull);
      expect(goal.targetDate, isNull);
      expect(goal.completedAt, isNull);
      expect(goal.category, GoalCategory.personal);
      expect(goal.status, GoalStatus.active);
      expect(goal.priority, GoalPriority.medium);
      expect(goal.milestones, isEmpty);
    });
  });

  group('MilestoneModel', () {
    test('fromJson creates valid milestone', () {
      final json = {
        'id': 'm1',
        'title': 'Test Milestone',
        'isCompleted': true,
        'completedAt': '2024-06-01T00:00:00.000Z',
      };

      final milestone = MilestoneModel.fromJson(json);

      expect(milestone.id, 'm1');
      expect(milestone.title, 'Test Milestone');
      expect(milestone.isCompleted, isTrue);
      expect(milestone.completedAt, isNotNull);
    });

    test('toJson produces valid map', () {
      final milestone = MilestoneModel.fromJson({
        'id': 'm1',
        'title': 'Test',
        'isCompleted': false,
      });

      final json = milestone.toJson();

      expect(json['id'], 'm1');
      expect(json['isCompleted'], isFalse);
      expect(json['completedAt'], isNull);
    });
  });

  group('GoalCategory', () {
    test('fromString returns correct category', () {
      expect(GoalCategory.fromString('academic'), GoalCategory.academic);
      expect(GoalCategory.fromString('leadership'), GoalCategory.leadership);
      expect(GoalCategory.fromString('personal'), GoalCategory.personal);
      expect(GoalCategory.fromString('career'), GoalCategory.career);
      expect(GoalCategory.fromString('health'), GoalCategory.health);
    });

    test('fromString returns personal for unknown', () {
      expect(GoalCategory.fromString('unknown'), GoalCategory.personal);
    });
  });

  group('GoalStatus', () {
    test('fromString returns correct status', () {
      expect(GoalStatus.fromString('active'), GoalStatus.active);
      expect(GoalStatus.fromString('completed'), GoalStatus.completed);
      expect(GoalStatus.fromString('paused'), GoalStatus.paused);
      expect(GoalStatus.fromString('cancelled'), GoalStatus.cancelled);
    });

    test('fromString returns active for unknown', () {
      expect(GoalStatus.fromString('unknown'), GoalStatus.active);
    });
  });
}
