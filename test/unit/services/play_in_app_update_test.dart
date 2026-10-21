import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/services/play_in_app_update.dart';

void main() {
  group('decidePlayUpdateAction', () {
    test('installs immediately when Play allows it', () {
      expect(
        decidePlayUpdateAction(
          updateAvailable: true,
          immediateAllowed: true,
          flexibleAllowed: true,
          alreadyDownloaded: false,
        ),
        PlayUpdateAction.immediate,
      );
    });

    test('finishes a download that is already on the device', () {
      expect(
        decidePlayUpdateAction(
          updateAvailable: false,
          immediateAllowed: false,
          flexibleAllowed: false,
          alreadyDownloaded: true,
        ),
        PlayUpdateAction.completeDownloaded,
      );
    });

    test('uses the in-app flexible flow when immediate is blocked', () {
      expect(
        decidePlayUpdateAction(
          updateAvailable: true,
          immediateAllowed: false,
          flexibleAllowed: true,
          alreadyDownloaded: false,
        ),
        PlayUpdateAction.flexible,
      );
    });

    test('does nothing when Play has no newer build', () {
      expect(
        decidePlayUpdateAction(
          updateAvailable: false,
          immediateAllowed: false,
          flexibleAllowed: false,
          alreadyDownloaded: false,
        ),
        PlayUpdateAction.none,
      );
    });
  });

  test('recognizes the app update push payload', () {
    expect(
      isAppUpdatePush({'type': 'app_update', 'version': '1.0.10'}),
      isTrue,
    );
    expect(isAppUpdatePush({'type': 'report'}), isFalse);
  });
}
