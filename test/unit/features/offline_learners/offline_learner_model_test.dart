import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/offline_learners/model/offline_learner_model.dart';

void main() {
  test('parses camelCase API payload for fullName', () {
    final learner = OfflineLearnerModel.fromJson({
      'id': '70259214-e9b8-44bd-adf2-0fe44c396ad9',
      'firstName': 'Amina',
      'lastName': 'E2E',
      'displayName': 'Amina E2E',
      'role': 'MENTEE',
      'progressPercent': 0,
      'completedModules': 0,
      'totalModules': 0,
      'hasCertificate': false,
      'incompleteModules': [],
    });

    expect(learner.fullName, 'Amina E2E');
    expect(learner.firstName, 'Amina');
    expect(learner.displayName, 'Amina E2E');
  });

  test('parses snake_case payload for fullName', () {
    final learner = OfflineLearnerModel.fromJson({
      'id': 'abc',
      'first_name': 'Fatou',
      'last_name': 'Diallo',
      'display_name': 'Fatou Diallo',
      'role': 'MENTEE',
    });

    expect(learner.fullName, 'Fatou Diallo');
  });
}
