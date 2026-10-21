export 'public_downloads_stub.dart'
    if (dart.library.io) 'public_downloads_io.dart'
    if (dart.library.js_interop) 'public_downloads_web.dart';

/// Types MIME des fichiers téléchargés par l’app.
abstract final class DownloadMime {
  static const pdf = 'application/pdf';
  static const csv = 'text/csv';
  static const xlsx =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
}
