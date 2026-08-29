import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/services/push_notification_service.dart';

void main() {
  test('defers push data until both auth and router are ready', () {
    final buffer = PushNavigationBuffer();
    const data = {
      'notification_id': '11111111-1111-1111-1111-111111111111',
      'type': 'COURSE_REMINDER',
    };

    expect(buffer.accept(data, authenticated: false), isNull);
    expect(buffer.takePending(authenticated: true), isNull);

    buffer.markRouterReady();
    expect(buffer.takePending(authenticated: false), isNull);
    expect(buffer.takePending(authenticated: true), data);
    expect(buffer.takePending(authenticated: true), isNull);
  });

  test('returns push data immediately when navigation is ready', () {
    final buffer = PushNavigationBuffer()..markRouterReady();
    const data = {'notification_id': 'ready'};

    expect(buffer.accept(data, authenticated: true), data);
  });
}
