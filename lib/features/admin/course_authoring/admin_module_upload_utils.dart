const adminModuleTypes = ['TEXT_ARTICLE', 'VIDEO_MP4', 'PDF_DOC', 'AUDIO_MP3'];

class PendingModuleAsset {
  const PendingModuleAsset({
    required this.filename,
    required this.mimeType,
    required this.fileSize,
    required this.bytes,
  });

  final String filename;
  final String mimeType;
  final int fileSize;
  final List<int> bytes;

  Stream<List<int>> openStream() => Stream<List<int>>.value(bytes);
}

bool moduleTypeNeedsAsset(String type) => type != 'TEXT_ARTICLE';

List<String> allowedExtensionsForModule(String type) {
  switch (type) {
    case 'VIDEO_MP4':
      return ['mp4', 'mov', 'm4v', 'webm'];
    case 'AUDIO_MP3':
      return ['mp3', 'm4a', 'aac', 'wav'];
    case 'PDF_DOC':
      return ['pdf'];
    default:
      return [];
  }
}

String mimeTypeForModuleFile(String type, String filename) {
  final extension = filename.split('.').last.toLowerCase();
  if (type == 'PDF_DOC') return 'application/pdf';
  if (type == 'AUDIO_MP3') {
    return switch (extension) {
      'm4a' => 'audio/mp4',
      'aac' => 'audio/aac',
      'wav' => 'audio/wav',
      _ => 'audio/mpeg',
    };
  }
  if (type == 'VIDEO_MP4') {
    return switch (extension) {
      'webm' => 'video/webm',
      'mov' => 'video/quicktime',
      _ => 'video/mp4',
    };
  }
  return 'application/octet-stream';
}
