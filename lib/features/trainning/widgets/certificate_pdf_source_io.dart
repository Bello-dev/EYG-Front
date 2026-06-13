import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

Future<String> downloadCertificatePdf({
  required String certificateId,
  required String accessUrl,
}) async {
  final tempDir = await getTemporaryDirectory();
  final path =
      '${tempDir.path}/certificate_${certificateId}_${DateTime.now().millisecondsSinceEpoch}.pdf';
  await Dio().download(accessUrl, path);
  return path;
}

Future<void> deleteTemporaryCertificatePdf(String? path) async {
  if (path == null) return;
  final file = File(path);
  if (file.existsSync()) file.deleteSync();
}
