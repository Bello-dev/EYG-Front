class PdfDownloadOpenResult {
  const PdfDownloadOpenResult({required this.savedPath});

  final String savedPath;
}

Future<bool> openLocalPdf(String localPath) async {
  throw UnsupportedError('PDF open is not supported on this platform.');
}
