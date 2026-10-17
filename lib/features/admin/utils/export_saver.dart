import 'package:excel/excel.dart';

import '../../../core/services/public_downloads.dart';

/// Enregistre un export CSV dans Téléchargements/Omundu et l’ouvre.
Future<SavedDownload> saveCsvExport({
  required String type,
  required List<int> bytes,
}) {
  final day = DateTime.now().toIso8601String().split('T').first;
  return saveBytesToDownloads(bytes: bytes, filename: 'omundu_${type}_$day.csv', mimeType: DownloadMime.csv);
}

/// Enregistre le modèle Excel d’import dans Téléchargements/Omundu et l’ouvre.
Future<SavedDownload> saveOmunduImportTemplateXlsx() {
  final excel = Excel.createExcel();
  final sheet = excel[excel.getDefaultSheet()!];
  const headers = [
    'nom',
    'prenom',
    'telephone_whatsapp',
    'role',
    'etablissement',
    'situation_scolaire',
    'notes',
  ];
  for (var col = 0; col < headers.length; col++) {
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0)).value = TextCellValue(headers[col]);
  }
  return saveBytesToDownloads(bytes: excel.encode()!, filename: 'template-import-omundu.xlsx', mimeType: DownloadMime.xlsx);
}
