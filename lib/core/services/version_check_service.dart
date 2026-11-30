import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../repositories/core_repository.dart';
import '../../services/storage_service.dart';
import '../config/env_config.dart';
import '../constants/app_constants.dart';
import '../logging/app_logger.dart';
import '../models/core_models.dart';
import '../network/api_client.dart';
import 'ios_store_update.dart';
import 'play_in_app_update.dart';

/// Checks for available app updates via POST /version/check/.
class VersionCheckService {
  VersionCheckService._();

  static final ValueNotifier<VersionCheckResult?> pendingUpdate = ValueNotifier(
    null,
  );
  static DateTime? _lastCheckAt;
  static Future<void>? _checkInFlight;
  static String? _dismissedVersion;

  static Future<void> checkForUpdates({
    String currentVersion = AppConstants.appVersion,
    bool force = false,
  }) {
    if (kIsWeb) return Future<void>.value();
    final now = DateTime.now();
    if (!force &&
        _lastCheckAt != null &&
        now.difference(_lastCheckAt!) < const Duration(minutes: 5)) {
      return Future<void>.value();
    }
    final running = _checkInFlight;
    if (running != null) return running;

    final future = _checkForUpdates(currentVersion);
    _checkInFlight = future;
    return future.whenComplete(() => _checkInFlight = null);
  }

  static Future<void> _checkForUpdates(String currentVersion) async {
    _lastCheckAt = DateTime.now();
    final playStarted = await PlayInAppUpdate.promptIfAvailable();
    if (playStarted) return;
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.every((result) => result == ConnectivityResult.none)) {
      return;
    }

    try {
      final VersionCheckResult result;
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        result = await checkIosStoreUpdate(
          appId: AppConstants.iosAppStoreId,
          currentVersion: currentVersion,
        );
      } else {
        final client = ApiClient(
          storageService: StorageService(),
          baseUrl: EnvConfig.apiBaseUrl,
          enableLogging: EnvConfig.enableLogging,
        );
        result = await CoreRepository(
          apiClient: client,
        ).checkVersion(currentVersion);
      }
      if (result.updateAvailable &&
          result.latestVersion != null &&
          result.latestVersion != _dismissedVersion) {
        pendingUpdate.value = result;
        AppLogger.i(
          'App update available: ${result.latestVersion} '
          '(mandatory=${result.isMandatory})',
        );
      }
    } catch (e) {
      AppLogger.d('Version check skipped: $e');
    }
  }

  static void dismissUpdate() {
    _dismissedVersion = pendingUpdate.value?.latestVersion;
    pendingUpdate.value = null;
  }

  static Future<bool> openPlayStore(VersionCheckResult update) async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final uri = Uri.tryParse(update.downloadUrl ?? '');
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host != 'apps.apple.com') {
        return false;
      }
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    final started = await PlayInAppUpdate.promptIfAvailable();
    if (started) return true;
    final uri = Uri.tryParse(update.downloadUrl ?? AppConstants.playStoreUrl);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

/// Overlay that prompts the user when an update is available.
class VersionUpdateGate extends StatelessWidget {
  const VersionUpdateGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<VersionCheckResult?>(
    valueListenable: VersionCheckService.pendingUpdate,
    builder: (context, update, child) {
      if (update == null) return child ?? const SizedBox.shrink();
      return Stack(
        children: [
          ?child,
          ModalBarrier(
            dismissible: !update.isMandatory,
            color: Colors.black.withValues(alpha: 0.55),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Material(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          update.isMandatory
                              ? Icons.system_update_alt_rounded
                              : Icons.system_update_rounded,
                          size: 48,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          update.isMandatory
                              ? 'common.update_required'.tr()
                              : 'common.update_available'.tr(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          update.message ??
                              'common.update_message'.tr(
                                namedArgs: {
                                  'version': update.latestVersion ?? '',
                                },
                              ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            if (!update.isMandatory) ...[
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: VersionCheckService.dismissUpdate,
                                  child: Text('common.later'.tr()),
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: FilledButton(
                                onPressed: () async {
                                  final opened =
                                      await VersionCheckService.openPlayStore(
                                        update,
                                      );
                                  if (opened && !update.isMandatory) {
                                    VersionCheckService.dismissUpdate();
                                  }
                                },
                                child: Text('common.update_now'.tr()),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
    child: child,
  );
}
