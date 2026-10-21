import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/services/public_downloads.dart';

/// Télécharge un certificat PDF. Sans [forSharing], il est enregistré dans
/// Téléchargements/Omundu et ouvert ; avec [forSharing], il reste en cache pour le partage.
/// Renvoie l’emplacement lisible (ou le chemin du fichier temporaire à partager).
Future<String> downloadCertificate({
  required String url,
  required String filename,
  bool forSharing = false,
}) async {
  final safeName = filename.replaceAll(RegExp('[^a-zA-Z0-9._-]'), '_');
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

  if (!forSharing) {
    final saved = await saveBytesToDownloads(
      bytes: bytes,
      filename: safeName,
      mimeType: DownloadMime.pdf,
    );
    return saved.location;
  }

  final directory = await getTemporaryDirectory();
  await directory.create(recursive: true);
  final target = File('${directory.path}/$safeName');
  await target.writeAsBytes(bytes, flush: true);
  return target.path;
}
