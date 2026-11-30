import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  await Directory('test-results/screenshots').create(recursive: true);
  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      final safeName = name.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '_');
      await File('test-results/screenshots/$safeName.png').writeAsBytes(bytes);
      return bytes.isNotEmpty;
    },
    responseDataCallback: (data) async {
      await File('test-results/ios-smoke.json').writeAsString(jsonEncode(data));
    },
  );
}
