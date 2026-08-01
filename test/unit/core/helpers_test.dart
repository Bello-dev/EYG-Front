import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/utils/helpers.dart';

void main() {
  group('Helpers', () {
    // ============================================
    // DATE FORMATTING
    // ============================================
    group('date formatting', () {
      final testDate = DateTime(2024, 3, 15, 14, 30);

      test('formatDateShort returns short format', () {
        final result = Helpers.formatDateShort(testDate);
        expect(result, contains('Mar'));
        expect(result, contains('15'));
      });

      test('formatDateMedium returns medium format', () {
        final result = Helpers.formatDateMedium(testDate);
        expect(result, contains('Mar'));
        expect(result, contains('15'));
        expect(result, contains('2024'));
      });

      test('formatDateLong returns long format', () {
        final result = Helpers.formatDateLong(testDate);
        expect(result, contains('March'));
        expect(result, contains('15'));
        expect(result, contains('2024'));
      });

      test('formatTime returns time string', () {
        final result = Helpers.formatTime(testDate);
        expect(result, contains('2'));
        expect(result, contains('30'));
        expect(result, contains('PM'));
      });

      test('formatDateTime returns date and time', () {
        final result = Helpers.formatDateTime(testDate);
        expect(result, contains('Mar'));
        expect(result, contains('15'));
        expect(result, contains('2024'));
      });
    });

    // ============================================
    // RELATIVE TIME
    // ============================================
    group('getRelativeTime', () {
      test('returns "Just now" for recent time', () {
        final now = DateTime.now().subtract(const Duration(seconds: 30));
        expect(Helpers.getRelativeTime(now), 'Just now');
      });

      test('returns minutes ago', () {
        final time = DateTime.now().subtract(const Duration(minutes: 5));
        expect(Helpers.getRelativeTime(time), contains('minutes ago'));
      });

      test('returns singular minute', () {
        final time = DateTime.now().subtract(const Duration(minutes: 1));
        expect(Helpers.getRelativeTime(time), contains('minute ago'));
      });

      test('returns hours ago', () {
        final time = DateTime.now().subtract(const Duration(hours: 3));
        expect(Helpers.getRelativeTime(time), contains('hours ago'));
      });

      test('returns singular hour', () {
        final time = DateTime.now().subtract(const Duration(hours: 1));
        expect(Helpers.getRelativeTime(time), contains('hour ago'));
      });

      test('returns "Yesterday" for 1 day ago', () {
        final time = DateTime.now().subtract(const Duration(days: 1));
        expect(Helpers.getRelativeTime(time), 'Yesterday');
      });

      test('returns days ago for recent days', () {
        final time = DateTime.now().subtract(const Duration(days: 3));
        expect(Helpers.getRelativeTime(time), contains('days ago'));
      });

      test('returns formatted date for older dates', () {
        final time = DateTime.now().subtract(const Duration(days: 30));
        final result = Helpers.getRelativeTime(time);
        // Should be a formatted date, not relative
        expect(result, isNot(contains('ago')));
      });
    });

    // ============================================
    // STRING HELPERS
    // ============================================
    group('capitalize', () {
      test('capitalizes first letter', () {
        expect(Helpers.capitalize('hello'), 'Hello');
      });

      test('returns empty for empty string', () {
        expect(Helpers.capitalize(''), '');
      });

      test('handles single character', () {
        expect(Helpers.capitalize('a'), 'A');
      });

      test('handles already capitalized', () {
        expect(Helpers.capitalize('Hello'), 'Hello');
      });
    });

    group('capitalizeWords', () {
      test('capitalizes each word', () {
        expect(Helpers.capitalizeWords('hello world'), 'Hello World');
      });

      test('handles single word', () {
        expect(Helpers.capitalizeWords('hello'), 'Hello');
      });

      test('handles empty string', () {
        expect(Helpers.capitalizeWords(''), '');
      });
    });

    group('truncate', () {
      test('truncates long text with ellipsis', () {
        expect(Helpers.truncate('Hello, World!', 5), 'Hello...');
      });

      test('returns original text if within limit', () {
        expect(Helpers.truncate('Hi', 5), 'Hi');
      });

      test('returns original text if exactly at limit', () {
        expect(Helpers.truncate('Hello', 5), 'Hello');
      });
    });

    group('getInitials', () {
      test('returns initials for two words', () {
        expect(Helpers.getInitials('John Doe'), 'JD');
      });

      test('returns single initial for one word', () {
        expect(Helpers.getInitials('John'), 'J');
      });

      test('handles three words with max 2', () {
        expect(Helpers.getInitials('John Michael Doe'), 'JM');
      });

      test('returns empty for empty string', () {
        expect(Helpers.getInitials(''), '');
      });

      test('respects maxInitials parameter', () {
        expect(Helpers.getInitials('John Michael Doe', maxInitials: 3), 'JMD');
      });
    });
  });
}
