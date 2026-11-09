import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/services/public_downloads.dart';

/// Enregistre un export CSV dans Téléchargements/Omundu et l’ouvre.
Future<SavedDownload> saveCsvExport({
  required String type,
  required List<int> bytes,
}) {
  final day = DateTime.now().toIso8601String().split('T').first;
  return saveBytesToDownloads(
    bytes: bytes,
    filename: 'omundu_${type}_$day.csv',
    mimeType: DownloadMime.csv,
  );
}

Future<SavedDownload> saveXlsxExport({
  required String type,
  required List<int> bytes,
}) {
  final day = DateTime.now().toIso8601String().split('T').first;
  return saveBytesToDownloads(
    bytes: bytes,
    filename: 'omundu_${type}_$day.xlsx',
    mimeType: DownloadMime.xlsx,
  );
}

/// Enregistre le modèle Excel d’import dans Téléchargements/Omundu et l’ouvre.
Future<SavedDownload> saveOmunduImportTemplateXlsx(ApiClient client) async {
  final response = await client.get<List<int>>(
    '/admin/imports/template/',
    options: Options(responseType: ResponseType.bytes),
  );
  return saveBytesToDownloads(
    bytes: response.data!,
    filename: 'omundu-import-v1.xlsx',
    mimeType: DownloadMime.xlsx,
  );
}
