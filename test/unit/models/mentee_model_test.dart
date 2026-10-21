import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/mentees/model/mentee_model.dart';

void main() {
  test('MenteeModel preserves profile photo through JSON and copyWith', () {
    final mentee = MenteeModel.fromJson({
      'id': 'mentee-1',
      'full_name': 'Kelly Ndi',
      'school_status': 'ENROLLED',
      'primary_mentor': 'mentor-1',
      'photo_url': 'https://assets.example/kelly.jpg',
      'mentor_name': 'Divine Mentor',
      'is_own': false,
      'created_at': '2026-10-20T08:00:00Z',
      'updated_at': '2026-10-20T08:00:00Z',
    });

    expect(mentee.photoUrl, 'https://assets.example/kelly.jpg');
    expect(mentee.copyWith().photoUrl, mentee.photoUrl);

    final restored = MenteeModel.fromJson(mentee.toJson());
    expect(restored.photoUrl, mentee.photoUrl);
    expect(restored.mentorName, 'Divine Mentor');
    expect(restored.isOwn, isFalse);
  });
}
