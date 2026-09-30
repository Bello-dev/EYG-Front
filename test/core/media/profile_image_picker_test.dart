import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/media/profile_image_picker.dart';

void main() {
  group('detectSupportedProfileImageMimeType', () {
    test('detects JPEG bytes when the browser omits MIME and extension', () {
      final result = detectSupportedProfileImageMimeType(
        bytes: Uint8List.fromList([0xff, 0xd8, 0xff, 0x00]),
        filename: 'image',
      );

      expect(result, 'image/jpeg');
    });

    test('accepts supported filename extensions case-insensitively', () {
      final result = detectSupportedProfileImageMimeType(
        bytes: Uint8List.fromList([0x00]),
        filename: 'PROFILE.PNG',
      );

      expect(result, 'image/png');
    });

    test('rejects HEIC photos instead of uploading an unreadable image', () {
      final result = detectSupportedProfileImageMimeType(
        bytes: Uint8List.fromList([0x00, 0x00, 0x00, 0x18]),
        filename: 'IMG_0001.HEIC',
        declaredMimeType: 'image/heic',
      );

      expect(result, isNull);
    });
  });
}
