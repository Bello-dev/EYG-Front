import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/core/services/push_notification_service.dart';

void main() {
  test('initializes once on restored authenticated session', () {
    final lifecycle = PushAuthLifecycle();

    expect(
      lifecycle.transition(AppAuthState.authenticated),
      PushAuthCommand.initialize,
    );
    expect(lifecycle.transition(AppAuthState.authenticated), isNull);
  });

  test('does not re-register across eligible rebuild-like repeats', () {
    final lifecycle = PushAuthLifecycle();

    expect(
      lifecycle.transition(AppAuthState.needsProfileSetup),
      PushAuthCommand.initialize,
    );
    expect(lifecycle.transition(AppAuthState.needsProfileSetup), isNull);
    expect(lifecycle.transition(AppAuthState.authenticated), isNull);
  });

  test('loading then authenticated registers once', () {
    final lifecycle = PushAuthLifecycle();

    expect(lifecycle.transition(AppAuthState.loading), isNull);
    expect(
      lifecycle.transition(AppAuthState.authenticated),
      PushAuthCommand.initialize,
    );
    expect(lifecycle.transition(AppAuthState.authenticated), isNull);
  });

  test('explicit logout suspends instead of unregistering again', () {
    final lifecycle = PushAuthLifecycle();
    expect(
      lifecycle.transition(AppAuthState.authenticated),
      PushAuthCommand.initialize,
    );

    expect(
      lifecycle.transition(AppAuthState.unauthenticated),
      PushAuthCommand.suspend,
    );
  });

  test('banned session unregisters while still authenticated', () {
    final lifecycle = PushAuthLifecycle();
    expect(
      lifecycle.transition(AppAuthState.authenticated),
      PushAuthCommand.initialize,
    );

    expect(
      lifecycle.transition(AppAuthState.banned),
      PushAuthCommand.unregister,
    );
  });

  test('login after logout opens a new registration session', () {
    final lifecycle = PushAuthLifecycle();
    expect(
      lifecycle.transition(AppAuthState.authenticated),
      PushAuthCommand.initialize,
    );
    expect(
      lifecycle.transition(AppAuthState.unauthenticated),
      PushAuthCommand.suspend,
    );

    expect(
      lifecycle.transition(AppAuthState.authenticated),
      PushAuthCommand.initialize,
    );
  });
}
