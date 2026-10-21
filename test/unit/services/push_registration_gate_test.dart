import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/services/push_notification_service.dart';

void main() {
  test('skips backend register for the same token inside the cooldown', () {
    final gate = PushRegistrationGate();
    final now = DateTime(2026, 8, 29, 8);

    expect(gate.shouldSendToBackend('tok', now, force: true), isTrue);
    gate.markRegistered('tok', now);
    expect(
      gate.shouldSendToBackend(
        'tok',
        now.add(const Duration(hours: 1)),
        force: false,
      ),
      isFalse,
    );
    expect(
      gate.shouldSendToBackend(
        'tok',
        now.add(const Duration(hours: 6)),
        force: false,
      ),
      isTrue,
    );
  });

  test('force register bypasses cooldown but not an unregistering session', () {
    final gate = PushRegistrationGate();
    final now = DateTime(2026, 8, 29, 8);
    gate.markRegistered('tok', now);
    expect(gate.shouldSendToBackend('tok', now, force: true), isTrue);

    gate.beginUnregister();
    expect(gate.shouldSendToBackend('tok', now, force: true), isFalse);
    expect(gate.closed, isTrue);
  });

  test('a new session can register again after unregister', () {
    final gate = PushRegistrationGate()..beginUnregister();
    final now = DateTime(2026, 8, 29, 8);

    expect(gate.shouldSendToBackend('tok', now, force: true), isFalse);
    gate
      ..openSession()
      ..forgetRegistration();
    expect(gate.shouldSendToBackend('tok', now, force: true), isTrue);
  });
}
