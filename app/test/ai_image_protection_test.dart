import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:civicconnect_app/services/photo_service.dart';
import 'package:civicconnect_app/services/photo_storage_service.dart';

void main() {
  group('AI-Generated Image Protection (PhotoService)', () {
    test('detects C2PA / SynthID / AI generator markers in image metadata bytes', () async {
      final aiSamples = [
        'JPEG header ... trainedAlgorithmicMedia ... Made with Google AI',
        'PNG tEXt ... parameters ... ComfyUI workflow',
        'XMP ... Software: Midjourney v6 ...',
        'IPTC ... SynthID watermark metadata ...',
      ];

      for (final sample in aiSamples) {
        final bytes = Uint8List.fromList(latin1.encode(sample));
        await expectLater(
          PhotoService.verifyNotAiGenerated(bytes),
          throwsA(isA<AiGeneratedImageException>()),
        );
      }
    });

    test('allows clean image bytes when requireCameraExif is false', () async {
      final cleanBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46]);
      await expectLater(
        PhotoService.verifyNotAiGenerated(cleanBytes, requireCameraExif: false),
        completes,
      );
    });

    test('rejects stripped/synthetic image bytes without camera hardware EXIF when requireCameraExif is true', () async {
      final strippedBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46]);
      await expectLater(
        PhotoService.verifyNotAiGenerated(strippedBytes, requireCameraExif: true),
        throwsA(isA<AiGeneratedImageException>()),
      );
    });

    test('PhotoStorageService blocks AI-marked image bytes before uploading', () async {
      final storageService = PhotoStorageService();
      final aiBytes = Uint8List.fromList(latin1.encode('... trainedAlgorithmicMedia ...'));

      await expectLater(
        storageService.uploadComplaintPhoto(
          citizenUid: 'user_123',
          bytes: aiBytes,
          originalFileName: 'pothole.jpg',
        ),
        throwsA(isA<AiGeneratedImageException>()),
      );
    });
  });
}
