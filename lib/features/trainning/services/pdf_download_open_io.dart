import 'dart:io';

import 'package:flutter/services.dart';

import 'pdf_download_open_stub.dart';

const _pdfChannel = MethodChannel('org.educateyounggirls.mentorher/pdf');

Future<bool> openLocalPdf(String localPath) async {
  final file = File(localPath);
  if (!file.existsSync() || file.lengthSync() == 0) {
    return false;
  }

  if (!Platform.isAndroid) {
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
