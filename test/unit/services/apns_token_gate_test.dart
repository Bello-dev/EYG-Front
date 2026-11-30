import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/services/apns_token_gate.dart';

void main() {
  test('does not wait when APNs is already registered', () async {
    final ready = await waitForApnsToken(
      readToken: () async => 'apple-token',
      wait: (_) async => fail('No delay expected'),
    );
    expect(ready, isTrue);
  });

  test('waits for APNs without invoking FCM prematurely', () async {
    var reads = 0;
    var delays = 0;
    final ready = await waitForApnsToken(
      readToken: () async => ++reads == 3 ? 'apple-token' : null,
      wait: (_) async => delays++,
    );
    expect(ready, isTrue);
    expect(reads, 3);
    expect(delays, 2);
  });

  test('stops retrying when APNs stays unavailable', () async {
    var reads = 0;
    var delays = 0;
    final ready = await waitForApnsToken(
      readToken: () async {
        reads++;
        return '';
      },
      wait: (_) async => delays++,
    );
    expect(ready, isFalse);
    expect(reads, 5);
    expect(delays, 4);
  });
}
