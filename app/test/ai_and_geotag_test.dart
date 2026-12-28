import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:civicconnect_app/models/civic_facility.dart';
import 'package:civicconnect_app/models/complaint.dart';
import 'package:civicconnect_app/models/complaint_category.dart';
import 'package:civicconnect_app/services/civic_ai.dart';
import 'package:civicconnect_app/services/facility_service.dart';
import 'package:civicconnect_app/services/photo_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Unified CivicAI Engine (v5.0)', () {
    test('1. Auto-categorizes road potholes and flags collision urgency', () async {
      final result = await CivicAI.instance.analyze(
        description: 'Massive deep pothole on main road causing near accidents and traffic jam',
      );
      expect(result.suggestedCategory, equals(ComplaintCategory.roadPothole));
      expect(result.isUrgent, isTrue);
      expect(result.assignedDepartment, contains('Road'));
      expect(result.enhancedTitle, isNotEmpty);
      expect(result.enhancedDescription, isNotEmpty);
    });

    test('2. Auto-categorizes garbage heaps with sanitation SLA', () async {
      final result = await CivicAI.instance.analyze(
        description: 'Big pile of uncollected garbage rotting with foul smell on corner',
      );
      expect(result.suggestedCategory, equals(ComplaintCategory.garbage));
      expect(result.assignedDepartment, contains('Solid Waste'));
      expect(result.resolutionSla, contains('hrs'));
    });

    test('3. Auto-categorizes water pipeline leaks and floods', () async {
      final result = await CivicAI.instance.analyze(
        description: 'Municipal water pipeline burst causing clean drinking water flooding on street',
      );
      expect(result.suggestedCategory, equals(ComplaintCategory.waterSupply));
      expect(result.isUrgent, isTrue);
      expect(result.assignedDepartment, contains('Water Supply'));
    });

    test('4. Auto-categorizes street lights and dark spots', () async {
      final result = await CivicAI.instance.analyze(
        description: 'Street lights not working near park, area is completely dark',
      );
      expect(result.suggestedCategory, equals(ComplaintCategory.streetLight));
      expect(result.assignedDepartment, contains('Electrical'));
    });

    test('5. Unified CivicAI chat provides helplines, tracking help, and live diagnosis', () async {
      final answerHelpline = await CivicAI.instance.chat('Emergency helpline number');
      expect(answerHelpline.isUser, isFalse);
      expect(answerHelpline.text, contains('112'));

      final answerTrack = await CivicAI.instance.chat('How do I track my ticket?');
      expect(answerTrack.isUser, isFalse);
      expect(answerTrack.text, contains('Tracking ID'));

      final diagnosis = await CivicAI.instance.chat('Drinking water pipe burst on main road');
      expect(diagnosis.analysis, isNotNull);
      expect(diagnosis.analysis!.category, equals(ComplaintCategory.waterSupply));
    });

    test('6. CivicAI Duplicate Detection flags nearby active same-category complaints', () {
      final existing = [
        Complaint(
          id: 'CC-2026-00142',
          citizenUid: 'u1',
          category: ComplaintCategory.roadPothole,
          title: 'Deep pothole near main junction',
          description: 'Large pothole causing traffic jam near main junction',
          latitude: 16.5065,
          longitude: 80.6485,
          status: ComplaintStatus.submitted,
        ),
      ];
      final dup = CivicAI.instance.detectDuplicate(
        description: 'Deep pothole near main junction blocking vehicles',
        category: ComplaintCategory.roadPothole,
        existing: existing,
        latitude: 16.5066,
        longitude: 80.6486,
      );
      expect(dup, isNotNull);
      expect(dup!.complaintId, equals('CC-2026-00142'));
      expect(dup.score, greaterThan(0.5));
    });
  });

  group('Municipal Facilities Service', () {
    final facilityService = FacilityService();

    test('1. Returns default municipal facilities with categories and services', () async {
      final facilities = await facilityService.getFacilities();
      expect(facilities.length, greaterThanOrEqualTo(5));

      final wardOffice = facilities.firstWhere((f) => f.category == FacilityCategory.wardOffice);
      expect(wardOffice.name, contains('Ward'));
      expect(wardOffice.phoneNumber, isNotEmpty);
      expect(wardOffice.servicesOffered.isNotEmpty, isTrue);
    });

    test('2. Filters facilities by category and search keyword', () async {
      final healthFacilities = await facilityService.getFacilities(categoryFilter: FacilityCategory.healthCentre);
      expect(healthFacilities.every((f) => f.category == FacilityCategory.healthCentre), isTrue);

      final searchResults = await facilityService.getFacilities(searchQuery: 'disaster');
      expect(searchResults.any((f) => f.name.toLowerCase().contains('disaster')), isTrue);
    });

    test('3. Computes Euclidean distances and formats correctly', () {
      const facility = CivicFacility(
        id: 'test_fac',
        name: 'Test Centre',
        category: FacilityCategory.wardOffice,
        address: 'Test Road',
        latitude: 17.3850,
        longitude: 78.4867,
        phoneNumber: '040-00000',
        timing: '9 - 5',
        servicesOffered: ['Service A'],
      );

      final distStr = facility.formattedDistance(17.3850, 78.4867);
      expect(distStr, equals('0 m away'));

      // 1 degree latitude is ~111 km
      final distantStr = facility.formattedDistance(17.4850, 78.4867);
      expect(distantStr, contains('km away'));
    });
  });

  group('PhotoService Geotag Integrity', () {
    test('1. extractGpsFromBytes returns null for empty or non-exif byte buffers', () async {
      final emptyBytes = Uint8List(128);
      final result = await PhotoService.extractGpsFromBytes(emptyBytes);
      expect(result, isNull);
    });

    test('2. PhotoResult formats coordinate strings correctly', () {
      final resWithGps = PhotoResult(
        file: XFile('test.jpg'),
        bytes: Uint8List(0),
        fileName: 'test.jpg',
        sizeBytes: 2048,
        latitude: 17.3850,
        longitude: 78.4867,
        hasGeotag: true,
      );
      expect(resWithGps.formattedCoordinates, equals('17.3850° N, 78.4867° E'));
      expect(resWithGps.formattedSize, equals('2.0 KB'));
    });
  });
}
