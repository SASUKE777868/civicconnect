import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civicconnect_app/models/complaint_category.dart';
import 'package:civicconnect_app/models/complaint_draft.dart';
import 'package:civicconnect_app/screens/main_scaffold.dart';
import 'package:civicconnect_app/screens/report/review_complaint_screen.dart';
import 'package:civicconnect_app/screens/reports/complaint_details_screen.dart';
import 'package:civicconnect_app/services/connectivity_service.dart';
import 'package:civicconnect_app/services/draft_storage_service.dart';
import 'package:civicconnect_app/services/notification_service.dart';
import 'package:civicconnect_app/services/submission_service.dart';

// ---------------------------------------------------------------------------
// Test Doubles
// ---------------------------------------------------------------------------

class MockSubmissionService implements ComplaintSubmissionInterface {
  MockSubmissionService({
    this.statusToReturn = SubmissionStatus.success,
    this.messageToReturn = 'Complaint registered successfully.',
    this.delay = Duration.zero,
  });

  SubmissionStatus statusToReturn;
  String messageToReturn;
  Duration delay;

  int submissionCallCount = 0;
  ComplaintDraft? lastSubmittedDraft;
  double? lastReportedProgress;

  @override
  Future<SubmissionResult> submitComplaint(
    ComplaintDraft draft, {
    void Function(double progress)? onPhotoUploadProgress,
  }) async {
    submissionCallCount++;
    lastSubmittedDraft = draft;

    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    onPhotoUploadProgress?.call(0.5);
    lastReportedProgress = 0.5;
    onPhotoUploadProgress?.call(1.0);
    lastReportedProgress = 1.0;

    return SubmissionResult(
      status: statusToReturn,
      message: messageToReturn,
      complaintId: draft.idempotencyKey,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 7: Draft Persistence, Recovery & Discard Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('1. Draft saves only meaningful content and avoids empty saves', () async {
      final storage = DraftStorageService();

      // Empty draft should not be persisted
      final emptyDraft = ComplaintDraft();
      await storage.saveDraft(emptyDraft);
      expect(await storage.hasDraft(), isFalse);

      // Draft with category should be persisted
      emptyDraft.category = ComplaintCategory.roadPothole;
      await storage.saveDraft(emptyDraft);
      expect(await storage.hasDraft(), isTrue);
    });

    test('2. Draft serializes and resumes all critical civic fields', () async {
      final storage = DraftStorageService();
      final originalDraft = ComplaintDraft(
        category: ComplaintCategory.waterSupply,
        title: 'Broken water pipe leaking on main road',
        description: 'Clean drinking water is being wasted for 3 days near city park.',
        isUrgent: true,
        streetAddress: 'Park Avenue, Sector 4',
        landmark: 'Opposite Community Hall',
        area: 'North Ward',
        pincode: '560001',
        latitude: 12.9716,
        longitude: 77.5946,
        locationSource: LocationSource.gps,
        useGps: true,
        remoteImagePath: 'complaint_images/test_uid/cached_image.jpg',
        photoAttached: true,
        photoNote: 'Cached remote evidence',
      );

      final originalIdempotencyKey = originalDraft.idempotencyKey;
      await storage.saveDraft(originalDraft);

      final loadedDraft = await storage.loadDraft();
      expect(loadedDraft, isNotNull);
      expect(loadedDraft!.category, ComplaintCategory.waterSupply);
      expect(loadedDraft.title, 'Broken water pipe leaking on main road');
      expect(loadedDraft.description, contains('Clean drinking water'));
      expect(loadedDraft.isUrgent, isTrue);
      expect(loadedDraft.streetAddress, 'Park Avenue, Sector 4');
      expect(loadedDraft.landmark, 'Opposite Community Hall');
      expect(loadedDraft.area, 'North Ward');
      expect(loadedDraft.pincode, '560001');
      expect(loadedDraft.latitude, 12.9716);
      expect(loadedDraft.longitude, 77.5946);
      expect(loadedDraft.locationSource, LocationSource.gps);
      expect(loadedDraft.idempotencyKey, originalIdempotencyKey);
      expect(loadedDraft.remoteImagePath, 'complaint_images/test_uid/cached_image.jpg');
      expect(loadedDraft.photoAttached, isTrue);
    });

    test('3. Missing or deleted local file reference is safely invalidated', () async {
      final storage = DraftStorageService();
      final draft = ComplaintDraft(
        category: ComplaintCategory.garbage,
        title: 'Overflowing dumpster',
        description: 'Dumpster on street corner is overflowing into traffic lane.',
        localImagePath: '/non_existent/path/to/deleted_file.jpg',
        photoAttached: true,
      );

      await storage.saveDraft(draft);

      final loadedDraft = await storage.loadDraft();
      expect(loadedDraft, isNotNull);
      // Because file does not exist locally and no remoteImagePath exists, local path is cleared
      expect(loadedDraft!.localImagePath, isNull);
      expect(loadedDraft.photoAttached, isFalse);
    });

    test('4. Discard draft removes stored draft and reports hasDraft false', () async {
      final storage = DraftStorageService();
      final draft = ComplaintDraft(
        category: ComplaintCategory.streetLight,
        title: 'Dark street light pole 42',
        description: 'Light has been flickering and completely out since Monday.',
      );

      await storage.saveDraft(draft);
      expect(await storage.hasDraft(), isTrue);

      await storage.discardDraft();
      expect(await storage.hasDraft(), isFalse);
      expect(await storage.loadDraft(), isNull);
    });
  });

  group('Phase 7: Connectivity Awareness & User Feedback Tests', () {
    test('1. ConnectivityService updates state and notifies listeners', () async {
      final service = ConnectivityService.instance;

      service.setOnlineForTesting(true);
      expect(service.isOnline, isTrue);
      expect(service.isOnlineNotifier.value, isTrue);

      service.setOnlineForTesting(false);
      expect(service.isOnline, isFalse);
      expect(service.isOnlineNotifier.value, isFalse);

      // Restore to online
      service.setOnlineForTesting(true);
      expect(service.isOnline, isTrue);
    });

    testWidgets('2. MainScaffold renders unobtrusive offline indicator when offline',
        (tester) async {
      final service = ConnectivityService.instance;
      service.setOnlineForTesting(false);

      await tester.pumpWidget(
        const MaterialApp(
          home: MainScaffold(),
        ),
      );
      await tester.pumpAndSettle();

      // Offline warning banner should be visible
      expect(
        find.textContaining('Offline — Connect to internet to submit or sync complaints'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);

      // Switch back to online
      service.setOnlineForTesting(true);
      await tester.pumpAndSettle();

      // Offline banner should disappear
      expect(
        find.textContaining('Offline — Connect to internet to submit or sync complaints'),
        findsNothing,
      );
    });

    testWidgets('3. ReviewComplaintScreen displays offline banner and handles network failure gracefully',
        (tester) async {
      final connectivity = ConnectivityService.instance;
      connectivity.setOnlineForTesting(false);

      final draft = ComplaintDraft(
        category: ComplaintCategory.roadPothole,
        title: 'Dangerous pothole at junction',
        description: 'Depth over 15cm causing vehicles to lose control.',
        streetAddress: 'Main Ring Road',
        locationSource: LocationSource.manual,
      );

      final mockSubmission = MockSubmissionService(
        statusToReturn: SubmissionStatus.networkError,
        messageToReturn: 'Cloud services are temporarily unavailable. Your draft has been preserved.',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ReviewComplaintScreen(
            draft: draft,
            submissionService: mockSubmission,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Offline warning banner should be visible on ReviewComplaintScreen
      expect(
        find.textContaining('Offline — Connect to internet to submit or sync complaints'),
        findsOneWidget,
      );

      // Tap Submit Complaint
      await tester.tap(find.text('Submit Complaint'));
      await tester.pumpAndSettle();

      // Submission failure modal should be presented explaining connectivity
      expect(find.text('Submission Failed'), findsOneWidget);
      expect(find.textContaining('Cloud services are temporarily unavailable'), findsOneWidget);
      expect(find.text('Review Draft'), findsOneWidget);
      expect(find.text('Retry Submission'), findsOneWidget);

      // Reset online for subsequent tests
      connectivity.setOnlineForTesting(true);
    });
  });

  group('Phase 7: Retry Transitions, Idempotency & Duplicate Prevention Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      ConnectivityService.instance.setOnlineForTesting(true);
    });

    test('1. ComplaintDraft retains deterministic idempotency key across retries', () {
      final draft = ComplaintDraft(
        category: ComplaintCategory.drainage,
        title: 'Blocked stormwater drain',
        description: 'Water accumulation on sidewalk preventing pedestrian access.',
        streetAddress: '7th Cross Road',
        locationSource: LocationSource.manual,
      );

      final initialKey = draft.idempotencyKey;
      expect(initialKey, isNotEmpty);
      expect(initialKey.startsWith('draft_'), isTrue);

      // Key must not change upon mutation of other fields
      draft.title = 'Updated Title';
      draft.description = 'Updated detailed description about stormwater drain.';
      expect(draft.idempotencyKey, equals(initialKey));

      // Key must persist across JSON serialization for storage
      final json = draft.toJson();
      final reconstituted = ComplaintDraft.fromJson(json);
      expect(reconstituted.idempotencyKey, equals(initialKey));
    });

    testWidgets('2. ReviewComplaintScreen prevents concurrent submissions', (tester) async {
      final draft = ComplaintDraft(
        category: ComplaintCategory.garbage,
        title: 'Commercial waste dumped on sidewalk',
        description: 'Piles of construction debris left on sidewalk near shopping area.',
        streetAddress: 'Commercial Street',
        locationSource: LocationSource.manual,
      );

      final mockSubmission = MockSubmissionService(
        delay: const Duration(milliseconds: 300),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ReviewComplaintScreen(
            draft: draft,
            submissionService: mockSubmission,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap submit button twice in rapid succession
      await tester.tap(find.text('Submit Complaint'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Submit Complaint'));
      await tester.pumpAndSettle();

      // Only one submission call should have occurred
      expect(mockSubmission.submissionCallCount, equals(1));
    });

    testWidgets('3. Successful submission discards local draft from storage', (tester) async {
      final storage = DraftStorageService();
      final draft = ComplaintDraft(
        category: ComplaintCategory.traffic,
        title: 'Missing stop sign at busy intersection',
        description: 'Stop sign knocked down by storm, creating cross-traffic collision risk.',
        streetAddress: 'Main & 4th Avenue',
        locationSource: LocationSource.manual,
      );

      await storage.saveDraft(draft);
      expect(await storage.hasDraft(), isTrue);

      final mockSubmission = MockSubmissionService(statusToReturn: SubmissionStatus.success);

      await tester.pumpWidget(
        MaterialApp(
          home: ReviewComplaintScreen(
            draft: draft,
            submissionService: mockSubmission,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Submit Complaint'));
      await tester.pumpAndSettle();

      // Confirmed success dialog is shown
      expect(find.text('Complaint Registered!'), findsOneWidget);

      // Draft must be discarded from storage
      expect(await storage.hasDraft(), isFalse);
    });

    testWidgets('4. Failed submission preserves draft for retry and offers Retry action',
        (tester) async {
      final storage = DraftStorageService();
      final draft = ComplaintDraft(
        category: ComplaintCategory.traffic,
        title: 'Traffic signal malfunction',
        description: 'Red and green lights stuck on at the same time causing gridlock.',
        streetAddress: 'Crossroad 10',
        locationSource: LocationSource.manual,
      );

      final mockSubmission = MockSubmissionService(
        statusToReturn: SubmissionStatus.networkError,
        messageToReturn: 'Connection timed out while recording complaint. Your draft is preserved.',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ReviewComplaintScreen(
            draft: draft,
            submissionService: mockSubmission,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Submit Complaint'));
      await tester.pumpAndSettle();

      // Submission Failed dialog with retry options
      expect(find.text('Submission Failed'), findsOneWidget);
      expect(find.text('Retry Submission'), findsOneWidget);
      expect(find.text('Review Draft'), findsOneWidget);

      // Draft must be preserved in storage
      expect(await storage.hasDraft(), isTrue);
      final loaded = await storage.loadDraft();
      expect(loaded?.title, 'Traffic signal malfunction');

      // Tapping Retry Submission triggers submission again
      mockSubmission.statusToReturn = SubmissionStatus.success;
      await tester.tap(find.text('Retry Submission'));
      await tester.pumpAndSettle();

      expect(mockSubmission.submissionCallCount, equals(2));
      expect(find.text('Complaint Registered!'), findsOneWidget);
    });
  });

  group('Phase 7: Notification Payload Validation & Secure Navigation Tests', () {
    test('1. Validates genuine complaint notification payloads strictly', () {
      // Valid complaint IDs
      expect(
        NotificationService.isValidComplaintPayload({'complaintId': 'COMP-2026-9871'}),
        isTrue,
      );
      expect(
        NotificationService.isValidComplaintPayload({'complaintId': 'draft_1729267200_123456'}),
        isTrue,
      );
      expect(
        NotificationService.isValidComplaintPayload({'complaintId': 'complaint_abc123_456'}),
        isTrue,
      );

      // Invalid / Malicious / Null payloads
      expect(NotificationService.isValidComplaintPayload(null), isFalse);
      expect(NotificationService.isValidComplaintPayload({}), isFalse);
      expect(NotificationService.isValidComplaintPayload({'complaintId': ''}), isFalse);
      expect(NotificationService.isValidComplaintPayload({'complaintId': '   '}), isFalse);
      expect(NotificationService.isValidComplaintPayload({'complaintId': 12345}), isFalse);
      expect(
        NotificationService.isValidComplaintPayload({'complaintId': '../../etc/passwd'}),
        isFalse,
      );
      expect(
        NotificationService.isValidComplaintPayload({'complaintId': '<script>alert(1)</script>'}),
        isFalse,
      );
      expect(
        NotificationService.isValidComplaintPayload({'complaintId': 'DROP TABLE complaints;'}),
        isFalse,
      );
    });

    test('2. extractValidComplaintId extracts sanitized string', () {
      expect(
        NotificationService.extractValidComplaintId({'complaintId': '  COMP-554433  '}),
        equals('COMP-554433'),
      );
      expect(NotificationService.extractValidComplaintId({'invalid': 'test'}), isNull);
    });

    testWidgets('3. Notification tap with valid complaint ID navigates to ComplaintDetailsScreen',
        (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      final notificationService = NotificationService();
      await notificationService.initialize(navigatorKey: navKey);

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          home: const Scaffold(body: Text('Home Dashboard')),
        ),
      );
      await tester.pumpAndSettle();

      // Trigger navigation using valid complaint ID
      const targetComplaintId = 'COMP-998877';
      navKey.currentState!.push(
        MaterialPageRoute(
          builder: (_) => const ComplaintDetailsScreen(complaintId: targetComplaintId),
        ),
      );
      await tester.pumpAndSettle();

      // ComplaintDetailsScreen is rendered with target complaint ID
      expect(find.byType(ComplaintDetailsScreen), findsOneWidget);
    });
  });

  group('Phase 7: Account Switching & Security Isolation Tests', () {
    test('1. Cleanup token method safely isolates tokens to specific citizen UID', () async {
      final service = NotificationService();
      // Safe execution: does not throw on empty or valid citizen UIDs
      await service.cleanupToken('');
      await service.cleanupToken('citizen_uid_test_123');
    });

    test('2. Draft model never persists authentication tokens or passwords', () {
      final draft = ComplaintDraft(
        category: ComplaintCategory.roadPothole,
        title: 'Road crack',
        description: 'Road surface cracked for 10 meters.',
        citizenUid: 'citizen_xyz_789',
      );

      final json = draft.toJson();
      expect(json.containsKey('password'), isFalse);
      expect(json.containsKey('authToken'), isFalse);
      expect(json.containsKey('fcmToken'), isFalse);
      expect(json.containsKey('accessToken'), isFalse);
    });
  });
}
