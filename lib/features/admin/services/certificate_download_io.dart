import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const _downloadsChannel = MethodChannel(
  'org.educateyounggirls.mentorher/downloads',
);

Future<String> downloadCertificate({
  required String url,
  required String filename,
  bool forSharing = false,
}) async {
  final safeName = filename.replaceAll(RegExp('[^a-zA-Z0-9._-]'), '_');

  if (Platform.isAndroid && !forSharing) {
    final result = await _downloadsChannel.invokeMethod<String>(
      'enqueueDownload',
      {'url': url, 'filename': safeName},
    );
    if (result == null || result.isEmpty) {
      throw StateError('Android Download Manager rejected the certificate.');
    }
    return result;
  }

  Directory directory;
  try {
    if (forSharing) {
      directory = await getTemporaryDirectory();
    } else {
      directory =
          await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
    }
  } catch (_) {
    directory = await getApplicationDocumentsDirectory();
  }
  await directory.create(recursive: true);

  final target = File('${directory.path}/$safeName');
  final temporary = File('${target.path}.part');
  // Signed R2 URLs must not receive the API client's Bearer token.
  final downloadClient = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 2),
      headers: const {'Accept': 'application/pdf'},
    ),
  );
  final response = await downloadClient.get<List<int>>(
    url,
    options: Options(responseType: ResponseType.bytes),
  );
  final bytes = response.data;
  if (bytes == null || bytes.isEmpty) {
    throw StateError('The certificate file is empty.');
  }
  if (bytes.length < 5 || String.fromCharCodes(bytes.take(5)) != '%PDF-') {
    throw StateError('The downloaded file is not a PDF certificate.');
  }
  await temporary.writeAsBytes(bytes, flush: true);
  if (target.existsSync()) target.deleteSync();
  temporary.renameSync(target.path);
  return target.path;
}
