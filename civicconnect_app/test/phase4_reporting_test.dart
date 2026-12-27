import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import 'package:civicconnect_app/models/complaint_category.dart';
import 'package:civicconnect_app/models/complaint_draft.dart';
import 'package:civicconnect_app/screens/report/select_category_screen.dart';
import 'package:civicconnect_app/screens/report/add_description_screen.dart';
import 'package:civicconnect_app/screens/report/add_photo_screen.dart';
import 'package:civicconnect_app/screens/report/select_location_screen.dart';
import 'package:civicconnect_app/screens/report/review_complaint_screen.dart';
import 'package:civicconnect_app/services/photo_service.dart';
import 'package:civicconnect_app/services/location_service.dart';
import 'package:civicconnect_app/services/submission_service.dart';
import 'package:civicconnect_app/widgets/civic_text_field.dart';

// ---------------------------------------------------------------------------
// Test Doubles (Zero Physical Hardware Dependency)
// ---------------------------------------------------------------------------

class TestDoublePhotoService extends PhotoService {
  TestDoublePhotoService({
    this.stubResult,
    this.throwException,
  });

  PhotoResult? stubResult;
  Exception? throwException;
  bool cameraCalled = false;
  bool galleryCalled = false;

  @override
  Future<PhotoResult?> captureFromCamera() async {
    cameraCalled = true;
    if (throwException != null) throw throwException!;
    return stubResult;
  }

  @override
  Future<PhotoResult?> pickFromGallery() async {
    galleryCalled = true;
    if (throwException != null) throw throwException!;
    return stubResult;
  }
}

class TestDoubleLocationService extends LocationService {
  TestDoubleLocationService({
    this.stubResult,
    this.throwException,
  });

  GpsLocationResult? stubResult;
  Exception? throwException;
  bool locationCalled = false;

  @override
  Future<GpsLocationResult> getCurrentGpsLocation({bool forceRefresh = false}) async {
    locationCalled = true;
    if (throwException != null) throw throwException!;
    return stubResult ??
        GpsLocationResult(
          latitude: 12.9716,
          longitude: 77.5946,
          accuracyMeters: 5.0,
          timestamp: DateTime(2026, 10, 18),
        );
  }
}

class TestDoubleSubmissionService implements ComplaintSubmissionInterface {
  bool submitCalled = false;
  ComplaintDraft? capturedDraft;

  @override
  Future<SubmissionResult> submitComplaint(
    ComplaintDraft draft, {
    void Function(double progress)? onPhotoUploadProgress,
  }) async {
    submitCalled = true;
    capturedDraft = draft;
    return const SubmissionResult(
      status: SubmissionStatus.boundaryNotConnected,
      message:
          'Backend submission is scheduled for Phase 5 (Cloud Firestore & Storage integration). Your draft has been preserved in application memory.',
      complaintId: null,
    );
  }
}

// ---------------------------------------------------------------------------
// Test Suite
// ---------------------------------------------------------------------------

void main() {
  group('Phase 4: Complaint Reporting Flow & Validation Tests', () {
    // -----------------------------------------------------------------------
    // 1. ComplaintDraft Model Integrity
    // -----------------------------------------------------------------------
    test('ComplaintDraft model initializes correctly and enforces readiness checks', () {
      final draft = ComplaintDraft();

      expect(draft.hasCategory, isFalse);
      expect(draft.hasDescription, isFalse);
      expect(draft.hasLocation, isFalse);
      expect(draft.isReadyForReview, isFalse);
      expect(draft.locationSource, LocationSource.none);
      expect(draft.formattedLocation, 'No location specified');

      // Populate draft
      draft.category = ComplaintCategory.roadPothole;
      draft.title = 'Large pothole on 4th cross';
      draft.description = 'Deep pothole causing vehicle breakdown.';
      draft.streetAddress = '4th Cross Road';
      draft.locationSource = LocationSource.manual;

      expect(draft.hasCategory, isTrue);
      expect(draft.hasDescription, isTrue);
      expect(draft.hasLocation, isTrue);
      expect(draft.isReadyForReview, isTrue);

      // Verify reset clears draft
      draft.reset();
      expect(draft.hasCategory, isFalse);
      expect(draft.isReadyForReview, isFalse);
    });

    // -----------------------------------------------------------------------
    // 2. Step 1: Category Selection
    // -----------------------------------------------------------------------
    testWidgets('SelectCategoryScreen displays 7 categories and requires explicit selection', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final draft = ComplaintDraft();

      await tester.pumpWidget(
        MaterialApp(
          home: SelectCategoryScreen(initialDraft: draft),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all 7 categories are displayed
      expect(find.text('Road / Pothole'), findsOneWidget);
      expect(find.text('Garbage'), findsOneWidget);
      expect(find.text('Water Supply'), findsOneWidget);
      expect(find.text('Drainage'), findsOneWidget);
      expect(find.text('Street Light'), findsOneWidget);
      expect(find.text('Traffic'), findsOneWidget);
      expect(find.text('Other'), findsOneWidget);

      // Verify draft does not automatically select any category
      expect(draft.category, isNull);

      // Tap Next without selecting a category - should display error
      await tester.tap(find.text('Continue to Description'));
      await tester.pumpAndSettle();
      expect(find.text('Please select a category to continue.'), findsOneWidget);
      expect(draft.category, isNull);

      // Select 'Water Supply'
      await tester.tap(find.text('Water Supply'));
      await tester.pumpAndSettle();

      // Proceed to Next
      await tester.tap(find.text('Continue to Description'));
      await tester.pumpAndSettle();
      expect(find.byType(AddDescriptionScreen), findsOneWidget);
    });

    // -----------------------------------------------------------------------
    // 3. Step 2: Description Validation & Whitespace Trimming
    // -----------------------------------------------------------------------
    testWidgets('AddDescriptionScreen validates inputs, trims whitespace, and retains data', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final draft = ComplaintDraft(category: ComplaintCategory.waterSupply);

      await tester.pumpWidget(
        MaterialApp(
          home: AddDescriptionScreen(draft: draft),
        ),
      );
      await tester.pumpAndSettle();

      // Attempt to proceed with empty fields
      await tester.tap(find.text('Continue to Photo'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a summary title.'), findsOneWidget);
      expect(find.text('Please provide a detailed description.'), findsOneWidget);

      // Enter input with untrimmed whitespace
      await tester.enterText(
        find.widgetWithText(CivicTextField, 'Complaint Summary / Title'),
        '   Low water pressure in 2nd block   ',
      );
      await tester.enterText(
        find.widgetWithText(CivicTextField, 'Detailed Description'),
        '   Drinking water has not arrived for 2 days. Kindly investigate urgently.   ',
      );
      await tester.tap(find.byType(Switch)); // Mark urgent
      await tester.pumpAndSettle();

      // Proceed to Step 3
      await tester.tap(find.text('Continue to Photo'));
      await tester.pumpAndSettle();

      // Verify whitespace trimming on draft
      expect(draft.title, 'Low water pressure in 2nd block');
      expect(draft.description, 'Drinking water has not arrived for 2 days. Kindly investigate urgently.');
      expect(draft.isUrgent, isTrue);
      expect(find.byType(AddPhotoScreen), findsOneWidget);
    });

    // -----------------------------------------------------------------------
    // 4. Step 3: Photo Capture, Preview, and Error Handling (Test Double)
    // -----------------------------------------------------------------------
    testWidgets('AddPhotoScreen handles camera capture, preview, removal, and skip', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final draft = ComplaintDraft(
        category: ComplaintCategory.roadPothole,
        title: 'Broken road',
        description: 'Road has large cracks and loose stones.',
      );

      final dummyBytes = Uint8List.fromList([
        137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82,
        0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196,
        137, 0, 0, 0, 10, 73, 68, 65, 84, 120, 156, 63, 0, 1, 0, 0,
        1, 0, 5, 254, 2, 254, 167, 53, 129, 132, 0, 0, 0, 0, 73, 69,
        78, 68, 174, 66, 96, 130
      ]);
      final photoDouble = TestDoublePhotoService(
        stubResult: PhotoResult(
          file: XFile('pothole_evidence.png'),
          bytes: dummyBytes,
          fileName: 'pothole_evidence.png',
          sizeBytes: 1024 * 500, // 500 KB
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AddPhotoScreen(
            draft: draft,
            photoService: photoDouble,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Camera and Gallery options exist
      expect(find.text('Take Photo'), findsOneWidget);
      expect(find.text('From Gallery'), findsOneWidget);
      expect(find.text('Skip & Continue to Location'), findsOneWidget);

      // Simulate Camera Capture
      await tester.tap(find.text('Take Photo'));
      await tester.pumpAndSettle();

      expect(photoDouble.cameraCalled, isTrue);
      expect(draft.photoAttached, isTrue);
      expect(draft.imageFileName, 'pothole_evidence.png');
      expect(find.text('pothole_evidence.png'), findsOneWidget);
      expect(find.text('Retake'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);

      // Test Remove Photo action
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(draft.photoAttached, isFalse);
      expect(draft.localImagePath, isNull);
      expect(find.text('Take Photo'), findsOneWidget);

      // Test Skip & Continue to Location
      await tester.tap(find.text('Skip & Continue to Location'));
      await tester.pumpAndSettle();

      expect(find.byType(SelectLocationScreen), findsOneWidget);
    });

    testWidgets('AddPhotoScreen displays friendly error when capture fails', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final draft = ComplaintDraft(
        category: ComplaintCategory.streetLight,
        title: 'Flickering street light',
        description: 'Light on pole 42 is not working.',
      );

      final photoDouble = TestDoublePhotoService(
        throwException: Exception('Camera hardware is not available on this device.'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AddPhotoScreen(
            draft: draft,
            photoService: photoDouble,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Take Photo'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Camera hardware is not available on this device'), findsOneWidget);
    });

    // -----------------------------------------------------------------------
    // 5. Step 4: GPS Location & Manual Address Fallback (Test Double)
    // -----------------------------------------------------------------------
    testWidgets('SelectLocationScreen locks GPS coordinates with provenance badge', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final draft = ComplaintDraft(
        category: ComplaintCategory.streetLight,
        title: 'Dark street',
        description: 'No lights on 1st avenue.',
      );

      final locationDouble = TestDoubleLocationService(
        stubResult: GpsLocationResult(
          latitude: 12.97500,
          longitude: 77.60500,
          accuracyMeters: 4.8,
          timestamp: DateTime(2026, 10, 18),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SelectLocationScreen(
            draft: draft,
            locationService: locationDouble,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap GPS Acquire button
      await tester.tap(find.text('Use Current Device Location'));
      await tester.pumpAndSettle();

      expect(locationDouble.locationCalled, isTrue);
      expect(draft.latitude, 12.97500);
      expect(draft.longitude, 77.60500);
      expect(draft.locationSource, LocationSource.gps);
      expect(find.textContaining('12.97500, 77.60500'), findsOneWidget);

      // Complete required fields and proceed to Review
      await tester.enterText(
        find.widgetWithText(CivicTextField, 'Landmark / Nearby Spot'),
        'Near Town Hall',
      );
      await tester.enterText(
        find.widgetWithText(CivicTextField, 'PIN Code'),
        '560001',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Review Complaint'));
      await tester.pumpAndSettle();

      expect(find.byType(ReviewComplaintScreen), findsOneWidget);
    });

    testWidgets('SelectLocationScreen handles manual address entry when GPS is unavailable', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final draft = ComplaintDraft(
        category: ComplaintCategory.garbage,
        title: 'Garbage dump',
        description: 'Uncleaned garbage on corner lot.',
      );

      final locationDouble = TestDoubleLocationService(
        throwException: Exception('location service disabled'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SelectLocationScreen(
            draft: draft,
            locationService: locationDouble,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap GPS button -> Should display error banner
      await tester.tap(find.text('Use Current Device Location'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Device location service (GPS) is turned off'), findsOneWidget);
      expect(draft.locationSource, LocationSource.none);

      // Provide manual fallback address
      await tester.enterText(
        find.widgetWithText(CivicTextField, 'Street / Road Address'),
        '14th Cross, 5th Main, Jayanagar',
      );
      await tester.enterText(
        find.widgetWithText(CivicTextField, 'Landmark / Nearby Spot'),
        'Near Government School',
      );
      await tester.enterText(
        find.widgetWithText(CivicTextField, 'PIN Code'),
        '560041',
      );
      await tester.pumpAndSettle();

      // Proceed to Review
      await tester.tap(find.text('Review Complaint'));
      await tester.pumpAndSettle();

      expect(draft.locationSource, LocationSource.manual);
      expect(draft.streetAddress, '14th Cross, 5th Main, Jayanagar');
      expect(draft.latitude, isNull);
      expect(find.byType(ReviewComplaintScreen), findsOneWidget);
    });

    // -----------------------------------------------------------------------
    // 6. Step 5: Review Complaint & Phase 4 Submission Boundary
    // -----------------------------------------------------------------------
    testWidgets('ReviewComplaintScreen shows details and enforces Phase 4 submission boundary', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final draft = ComplaintDraft(
        category: ComplaintCategory.drainage,
        title: 'Clogged drainage overflowing',
        description: 'Sewage water flowing on main road during rain.',
        isUrgent: true,
        streetAddress: 'Main Ring Road, Sector 3',
        landmark: 'Near Central Park',
        pincode: '560034',
        locationSource: LocationSource.manual,
      );

      final submissionDouble = TestDoubleSubmissionService();

      await tester.pumpWidget(
        MaterialApp(
          home: ReviewComplaintScreen(
            draft: draft,
            submissionService: submissionDouble,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all summary cards exist
      expect(find.text('Drainage'), findsOneWidget);
      expect(find.text('Clogged drainage overflowing'), findsOneWidget);
      expect(find.text('URGENT'), findsOneWidget);
      expect(find.text('MANUAL ADDRESS'), findsOneWidget);
      expect(find.textContaining('Main Ring Road, Sector 3'), findsOneWidget);

      // Tap Submit Complaint
      await tester.tap(find.text('Submit Complaint'));
      await tester.pumpAndSettle();

      // Verify submission double was invoked
      expect(submissionDouble.submitCalled, isTrue);

      // Verify strict Phase 4 submission boundary modal
      expect(find.text('Submission Status'), findsOneWidget);
      expect(
        find.textContaining('Backend submission is scheduled for Phase 5 (Cloud Firestore & Storage integration).'),
        findsOneWidget,
      );
      expect(find.textContaining('Your draft has been preserved in application memory.'), findsOneWidget);

      // Dismiss dialog
      await tester.tap(find.text('Understood'));
      await tester.pumpAndSettle();

      // Confirm draft still exists with all details intact
      expect(draft.title, 'Clogged drainage overflowing');
      expect(draft.category, ComplaintCategory.drainage);
    });

    testWidgets('Phase4SubmissionService validates readiness and returns boundary message without fake ID', (tester) async {
      const service = Phase4SubmissionService();

      // Incomplete draft
      final incompleteDraft = ComplaintDraft();
      final incompleteResult = await service.submitComplaint(incompleteDraft);
      expect(incompleteResult.status, SubmissionStatus.validationError);
      expect(incompleteResult.complaintId, isNull);

      // Ready draft
      final readyDraft = ComplaintDraft(
        category: ComplaintCategory.other,
        title: 'Fallen tree branch',
        description: 'Branch blocking sidewalk',
        streetAddress: 'Oak Street',
        locationSource: LocationSource.manual,
      );
      final result = await service.submitComplaint(readyDraft);

      expect(result.status, SubmissionStatus.boundaryNotConnected);
      expect(result.isSuccess, isFalse);
      expect(result.complaintId, isNull); // Never generates fake ID
      expect(result.message, contains('Phase 5'));
    });
  });
}
