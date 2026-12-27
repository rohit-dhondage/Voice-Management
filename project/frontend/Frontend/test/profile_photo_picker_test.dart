import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sadhna_tracker/features/profile/presentation/profile_photo_picker_sheet.dart';
import 'package:sadhna_tracker/features/registration/data/dio_registration_repository.dart';

void main() {
  group('Profile photo picker helpers & validation', () {
    test('infers allowed MIME types and rejects unsupported extensions', () {
      expect(inferProfilePhotoMimeType('avatar.jpg'), 'image/jpeg');
      expect(inferProfilePhotoMimeType('avatar.JPEG'), 'image/jpeg');
      expect(inferProfilePhotoMimeType('avatar.png'), 'image/png');
      expect(inferProfilePhotoMimeType('avatar.webp'), 'image/webp');
      expect(inferProfilePhotoMimeType('avatar.gif'), isNull);
      expect(inferProfilePhotoMimeType('resume.pdf'), isNull);
    });

    test('enforces existing JPEG/PNG/WebP <= 5 MB validation', () {
      final okBytes = Uint8List.fromList(<int>[1, 2, 3]);
      expect(
        validateProfilePhotoUpload(bytes: okBytes, contentType: 'image/jpeg'),
        isNull,
      );
      expect(
        validateProfilePhotoUpload(bytes: okBytes, contentType: 'image/png'),
        isNull,
      );
      expect(
        validateProfilePhotoUpload(bytes: okBytes, contentType: 'image/webp'),
        isNull,
      );
      expect(
        validateProfilePhotoUpload(bytes: okBytes, contentType: 'image/gif'),
        isNotNull,
      );
      expect(
        validateProfilePhotoUpload(bytes: Uint8List(0), contentType: 'image/png'),
        isNotNull,
      );
      expect(
        validateProfilePhotoUpload(
          bytes: Uint8List(kMaxProfilePhotoBytes + 1),
          contentType: 'image/jpeg',
        ),
        isNotNull,
      );
    });
  });
}
