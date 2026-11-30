import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _pdfChannel = MethodChannel('org.educateyounggirls.omundu/pdf');

Future<bool> openLocalPdf(String localPath) async {
  final file = File(localPath);
  if (!file.existsSync() || file.lengthSync() == 0) {
    return false;
  }

  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS) {
    return false;
  }

  try {
    final opened = await _pdfChannel.invokeMethod<bool>(
      'openFile',
      <String, String>{'path': localPath},
    );
    return opened ?? false;
  } on PlatformException {
    return false;
  }
}
