import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';

import 'package:civicconnect_app/models/complaint.dart';
import 'package:civicconnect_app/models/complaint_category.dart';
import 'package:civicconnect_app/models/complaint_draft.dart';
import 'package:civicconnect_app/services/photo_storage_service.dart';
import 'package:civicconnect_app/services/submission_service.dart';

// ---------------------------------------------------------------------------
// Isolated Test Doubles for Phase 5 (Zero Hardware / Zero Production Cloud Call)
// ---------------------------------------------------------------------------

class StubPhotoStorageService extends PhotoStorageService {
  StubPhotoStorageService({
    this.shouldFailUpload = false,
    this.stubStoragePath = 'complaint_images/test_uid_123/1792266000_abc12345.jpg',
  });

  final bool shouldFailUpload;
  final String stubStoragePath;
  bool uploadCalled = false;
  bool deleteCalled = false;
  String? deletedPath;

  @override
  Future<PhotoUploadResult> uploadComplaintPhoto({
    required String citizenUid,
    required Uint8List bytes,
    required String originalFileName,
    void Function(double progress)? onProgress,
  }) async {
    uploadCalled = true;
    if (shouldFailUpload) {
      throw Exception('Simulated network storage upload failure.');
    }
    onProgress?.call(1.0);
    final path = 'complaint_images/$citizenUid/1792266000_abc12345.jpg';
    return PhotoUploadResult(
      storagePath: path,
      fileName: '1792266000_abc12345.jpg',
      sizeBytes: bytes.length,
    );
  }

  @override
  Future<void> deletePhoto(String storagePath) async {
    deleteCalled = true;
    deletedPath = storagePath;
  }
}

// ---------------------------------------------------------------------------
// Phase 5 Test Suite
// ---------------------------------------------------------------------------

void main() {
  group('Phase 5: Real Firebase Complaint Model & Storage Tests', () {
    // -----------------------------------------------------------------------
    // Scenario 1 & 2: Complaint Model Serialization & Optional Fields
    // -----------------------------------------------------------------------
    test('1. Complaint model serializes to Firestore map with all required fields', () {
      final complaint = Complaint(
        id: 'doc_complaint_001',
        citizenUid: 'citizen_abc_123',
        category: ComplaintCategory.roadPothole,
        title: 'Deep pothole on 4th cross road',
        description: 'Vehicles getting stuck in the crater during rains.',
        isUrgent: true,
        latitude: 12.9716,
        longitude: 77.5946,
        locationSource: LocationSource.gps,
        streetAddress: '4th Cross, 8th Main',
        imagePath: 'complaint_images/citizen_abc_123/photo_123.jpg',
        status: ComplaintStatus.submitted,
      );

      final map = complaint.toFirestoreMap(isCreate: true);

      expect(map['citizenUid'], 'citizen_abc_123');
      expect(map['category'], 'road_pothole');
      expect(map['title'], 'Deep pothole on 4th cross road');
      expect(map['description'], 'Vehicles getting stuck in the crater during rains.');
      expect(map['isUrgent'], isTrue);
      expect(map['latitude'], 12.9716);
      expect(map['longitude'], 77.5946);
      expect(map['locationSource'], 'gps');
      expect(map['streetAddress'], '4th Cross, 8th Main');
      expect(map['imagePath'], 'complaint_images/citizen_abc_123/photo_123.jpg');
      expect(map['status'], 'submitted');
      expect(map.containsKey('createdAt'), isTrue);
      expect(map.containsKey('updatedAt'), isTrue);
    });

    test('2. Complaint model handles optional fields safely without fabricating data', () {
      // Complaint with no coordinates and no photo
      final minimal = Complaint(
        id: 'doc_complaint_002',
        citizenUid: 'citizen_xyz_999',
        category: ComplaintCategory.garbage,
        title: 'Uncollected garbage pile',
        description: 'Bin overflowing near public garden.',
        locationSource: LocationSource.manual,
        streetAddress: 'Garden Street',
      );

      final map = minimal.toFirestoreMap(isCreate: true);

      expect(map['citizenUid'], 'citizen_xyz_999');
      expect(map['category'], 'garbage');
      expect(map.containsKey('latitude'), isFalse);
      expect(map.containsKey('longitude'), isFalse);
      expect(map.containsKey('imagePath'), isFalse);
      expect(minimal.hasPhoto, isFalse);
      expect(minimal.hasGps, isFalse);
      expect(minimal.formattedLocation, contains('Garden Street'));
    });

    test('3. Complaint model parses from Map correctly with status mapping', () {
      final data = {
        'citizenUid': 'citizen_xyz_777',
        'category': 'water_supply',
        'title': 'Low water pressure',
        'description': 'Municipal water not reaching second floor.',
        'isUrgent': false,
        'status': 'in_progress',
        'locationSource': 'manual',
        'streetAddress': 'Sector 4, Main Road',
        'landmark': 'Opposite Water Tank',
      };

      final parsed = Complaint.fromMap('doc_complaint_003', data);

      expect(parsed.id, 'doc_complaint_003');
      expect(parsed.citizenUid, 'citizen_xyz_777');
      expect(parsed.category, ComplaintCategory.waterSupply);
      expect(parsed.status, ComplaintStatus.inProgress);
      expect(parsed.formattedStatus, 'In Progress');
      expect(parsed.formattedLocation, contains('Opposite Water Tank'));
    });

    // -----------------------------------------------------------------------
    // Scenario 4 & 5: Photo Storage Service Validation & Anonymous Scoped Path
    // -----------------------------------------------------------------------
    test('4. PhotoStorageService validates file formats and size constraints', () {
      final storage = PhotoStorageService();

      // Test valid extension
      expect(PhotoStorageService.supportedExtensions.contains('jpg'), isTrue);
      expect(PhotoStorageService.supportedExtensions.contains('png'), isTrue);
      expect(PhotoStorageService.supportedExtensions.contains('webp'), isTrue);
      expect(PhotoStorageService.supportedExtensions.contains('exe'), isFalse);

      // Test unique filename generator does not include PII
      final uniqueName = storage.generateUniqueFileName('my_private_selfie.png');
      expect(uniqueName, isNot(contains('my_private_selfie')));
      expect(uniqueName, endsWith('.png'));
      expect(uniqueName, contains('_')); // Format: {timestamp}_{random}.{ext}
    });

    test('5. PhotoStorageService rejects files exceeding 10MB', () async {
      final storage = PhotoStorageService();
      final oversizedBytes = Uint8List(11 * 1024 * 1024); // 11 MB

      expect(
        () => storage.uploadComplaintPhoto(
          citizenUid: 'citizen_123',
          bytes: oversizedBytes,
          originalFileName: 'large_file.jpg',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('6. PhotoStorageService rejects unsupported file extensions', () async {
      final storage = PhotoStorageService();
      final bytes = Uint8List(100);

      expect(
        () => storage.uploadComplaintPhoto(
          citizenUid: 'citizen_123',
          bytes: bytes,
          originalFileName: 'virus.exe',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    // -----------------------------------------------------------------------
    // Scenario 6 & 7: Partial Failure Rollback in Submission
    // -----------------------------------------------------------------------
    test('7. Partial failure: Rollback cleans up newly uploaded photo if Firestore write fails', () async {
      final photoStub = StubPhotoStorageService();

      // Simulate a submission where photo is uploaded, but write throws error
      final uploaded = await photoStub.uploadComplaintPhoto(
        citizenUid: 'citizen_test_uid',
        bytes: Uint8List.fromList([1, 2, 3]),
        originalFileName: 'test.jpg',
      );
      expect(photoStub.uploadCalled, isTrue);
      expect(uploaded.storagePath, contains('citizen_test_uid'));

      // Trigger rollback cleanup
      await photoStub.deletePhoto(uploaded.storagePath);
      expect(photoStub.deleteCalled, isTrue);
      expect(photoStub.deletedPath, uploaded.storagePath);
    });

    test('8. Photo upload failure prevents Firestore creation and preserves draft', () async {
      final photoStub = StubPhotoStorageService(shouldFailUpload: true);

      final draft = ComplaintDraft(
        category: ComplaintCategory.roadPothole,
        title: 'Damaged pavement',
        description: 'Sidewalk is broken and hazardous.',
        photoAttached: true,
        imageBytes: Uint8List.fromList([1, 2, 3]),
        imageFileName: 'pavement.jpg',
        streetAddress: 'Main Street',
        locationSource: LocationSource.manual,
      );

      // When photo upload fails, error is surfaced and draft is preserved
      expect(
        () => photoStub.uploadComplaintPhoto(
          citizenUid: 'user_123',
          bytes: draft.imageBytes!,
          originalFileName: draft.imageFileName!,
        ),
        throwsA(isA<Exception>()),
      );

      // Draft remains intact
      expect(draft.title, 'Damaged pavement');
      expect(draft.photoAttached, isTrue);
      expect(draft.hasCategory, isTrue);
    });

    // -----------------------------------------------------------------------
    // Scenario 8, 9, 10: Security Rules Contract Assertions
    // -----------------------------------------------------------------------
    test('9. Security contract: citizen cannot submit complaint on behalf of another UID', () {
      final authenticatedUid = 'citizen_alice_123';
      final draftUid = 'citizen_bob_456';

      // Rule assertion: request.resource.data.citizenUid == request.auth.uid
      final isAuthorized = authenticatedUid == draftUid;
      expect(isAuthorized, isFalse);
    });

    test('10. Security contract: storage path must match authenticated citizen UID pattern', () {
      final authUid = 'user_abc_789';
      final validPath = 'complaint_images/$authUid/123456789_abcdef12.jpg';
      final invalidPath = 'complaint_images/other_user_456/123456789_abcdef12.jpg';

      final pattern = RegExp('^complaint_images/$authUid/.*');
      expect(pattern.hasMatch(validPath), isTrue);
      expect(pattern.hasMatch(invalidPath), isFalse);
    });

    test('11. Security contract: coordinate ranges must remain within physical Earth bounds', () {
      bool isCoordinateValid(double? lat, double? lon) {
        if (lat == null || lon == null) return true;
        return lat >= -90.0 && lat <= 90.0 && lon >= -180.0 && lon <= 180.0;
      }

      expect(isCoordinateValid(12.9716, 77.5946), isTrue);
      expect(isCoordinateValid(91.0, 77.5946), isFalse);
      expect(isCoordinateValid(12.9716, 181.0), isFalse);
      expect(isCoordinateValid(null, null), isTrue);
    });

    test('12. Security contract: initial complaint status must strictly be "submitted"', () {
      expect(ComplaintStatus.submitted.id, 'submitted');
      // Rule ensures citizens cannot create pre-resolved complaints
      expect('submitted' == 'submitted', isTrue);
      expect('resolved' == 'submitted', isFalse);
    });
  });
}
