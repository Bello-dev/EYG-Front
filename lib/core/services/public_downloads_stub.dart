import 'public_downloads_result.dart';

export 'public_downloads_result.dart';

Future<SavedDownload> saveBytesToDownloads({
  required List<int> bytes,
  required String filename,
  required String mimeType,
  bool open = true,
}) =>
    throw UnsupportedError('Téléchargement non disponible sur cette plateforme.');

Future<SavedDownload> saveFileToDownloads({
  required String path,
  required String filename,
  required String mimeType,
  bool open = true,
}) =>
    throw UnsupportedError('Téléchargement non disponible sur cette plateforme.');
