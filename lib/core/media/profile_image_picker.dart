import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class ProfileImageSelection {
  const ProfileImageSelection({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String filename;
  final String mimeType;
}

class UnsupportedProfileImageException implements Exception {}

Future<ProfileImageSelection?> pickProfileImage(ImagePicker imagePicker) async {
  if (kIsWeb) {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (result == null) return null;

    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      throw UnsupportedProfileImageException();
    }
    return _validatedSelection(bytes: bytes, filename: file.name);
  }

  final image = await imagePicker.pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 88,
    requestFullMetadata: false,
  );
  if (image == null) return null;

  return _validatedSelection(
    bytes: await image.readAsBytes(),
    filename: image.name,
    declaredMimeType: image.mimeType,
  );
}

ProfileImageSelection _validatedSelection({
  required Uint8List bytes,
  required String filename,
  String? declaredMimeType,
}) {
  final mimeType = detectSupportedProfileImageMimeType(
    bytes: bytes,
    filename: filename,
    declaredMimeType: declaredMimeType,
  );
  if (mimeType == null) throw UnsupportedProfileImageException();

  return ProfileImageSelection(
    bytes: bytes,
    filename: filename,
    mimeType: mimeType,
  );
}

@visibleForTesting
String? detectSupportedProfileImageMimeType({
  required Uint8List bytes,
  required String filename,
  String? declaredMimeType,
}) {
  final normalizedMime = declaredMimeType?.trim().toLowerCase();
  if (const {
    'image/jpeg',
    'image/png',
    'image/webp',
  }.contains(normalizedMime)) {
    return normalizedMime;
  }

  final normalizedName = filename.toLowerCase();
  if (normalizedName.endsWith('.jpg') || normalizedName.endsWith('.jpeg')) {
    return 'image/jpeg';
  }
  if (normalizedName.endsWith('.png')) return 'image/png';
  if (normalizedName.endsWith('.webp')) return 'image/webp';

  if (bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff) {
    return 'image/jpeg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4e &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
    return 'image/webp';
  }
  return null;
}
