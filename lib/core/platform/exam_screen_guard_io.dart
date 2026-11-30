import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../logging/app_logger.dart';

const _examGuardChannel = MethodChannel(
  'org.educateyounggirls.omundu/exam_screen_guard',
);

Future<void> enableExamScreenGuard() => _invokeGuard('enable');

Future<void> disableExamScreenGuard() => _invokeGuard('disable');

Future<void> _invokeGuard(String method) async {
  if (kIsWeb) return;
  final platform = defaultTargetPlatform;
  if (platform != TargetPlatform.android && platform != TargetPlatform.iOS) {
    return;
  }
  try {
    await _examGuardChannel.invokeMethod<void>(method);
  } on MissingPluginException catch (error) {
    if (platform != TargetPlatform.iOS) rethrow;
    AppLogger.w('iOS exam privacy guard unavailable', error);
  } on PlatformException catch (error) {
    if (platform != TargetPlatform.iOS) rethrow;
    AppLogger.w('iOS exam privacy guard failed', error);
  }
}
