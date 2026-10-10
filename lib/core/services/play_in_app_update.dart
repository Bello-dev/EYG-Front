import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';

import '../logging/app_logger.dart';

/// What Play should do for the update it just reported.
enum PlayUpdateAction {
  none,
  immediate,
  completeDownloaded,
  flexible,
}

/// Pure decision so tests do not need a Play Store connection.
PlayUpdateAction decidePlayUpdateAction({
  required bool updateAvailable,
  required bool immediateAllowed,
  required bool flexibleAllowed,
  required bool alreadyDownloaded,
}) {
  if (alreadyDownloaded) return PlayUpdateAction.completeDownloaded;
  if (!updateAvailable) return PlayUpdateAction.none;
  if (immediateAllowed) return PlayUpdateAction.immediate;
  if (flexibleAllowed) return PlayUpdateAction.flexible;
  return PlayUpdateAction.none;
}

/// Google Play update sheet. Stays inside the app. Android only.
class PlayInAppUpdate {
  const PlayInAppUpdate._();

  static bool _inFlight = false;

  static Future<bool> promptIfAvailable() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    if (_inFlight) return true;
    _inFlight = true;
    try {
      final info = await InAppUpdate.checkForUpdate();
      final action = decidePlayUpdateAction(
        updateAvailable:
            info.updateAvailability == UpdateAvailability.updateAvailable ||
            info.updateAvailability ==
                UpdateAvailability.developerTriggeredUpdateInProgress,
        immediateAllowed: info.immediateUpdateAllowed,
        flexibleAllowed: info.flexibleUpdateAllowed,
        alreadyDownloaded: info.installStatus == InstallStatus.downloaded,
      );
      switch (action) {
        case PlayUpdateAction.none:
          return false;
        case PlayUpdateAction.completeDownloaded:
          await InAppUpdate.completeFlexibleUpdate();
          return true;
        case PlayUpdateAction.immediate:
          final result = await InAppUpdate.performImmediateUpdate();
          return result != AppUpdateResult.inAppUpdateFailed;
        case PlayUpdateAction.flexible:
          final result = await InAppUpdate.startFlexibleUpdate();
          if (result == AppUpdateResult.success) {
            await InAppUpdate.completeFlexibleUpdate();
          }
          return result != AppUpdateResult.inAppUpdateFailed;
      }
    } catch (error, stack) {
      AppLogger.d('Play in-app update unavailable: $error\n$stack');
      return false;
    } finally {
      _inFlight = false;
    }
  }
}

bool isAppUpdatePush(Map<String, dynamic> data) =>
    data['type']?.toString() == 'app_update';
