import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/constants/app_constants.dart';

void main() {
  test('MentorHer app metadata is configured', () {
    expect(AppConstants.appName, isNotEmpty);
  });
}
