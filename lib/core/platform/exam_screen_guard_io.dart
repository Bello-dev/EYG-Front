import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _examGuardChannel = MethodChannel(
  'org.educateyounggirls.mentorher/exam_screen_guard',
);

Future<void> enableExamScreenGuard() async {
  if (kIsWeb) return;
  if (!Platform.isAndroid && !Platform.isIOS) return;
  await _examGuardChannel.invokeMethod<void>('enable');
}

Future<void> disableExamScreenGuard() async {
  if (kIsWeb) return;
  if (!Platform.isAndroid && !Platform.isIOS) return;
  await _examGuardChannel.invokeMethod<void>('disable');
}
