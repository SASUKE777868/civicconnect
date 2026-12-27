import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:civicconnect_app/models/complaint.dart';
import 'package:civicconnect_app/models/complaint_category.dart';
import 'package:civicconnect_app/models/complaint_draft.dart';
import 'package:civicconnect_app/screens/report/municipal_e_ticket_screen.dart';
import 'package:civicconnect_app/services/civic_ai.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('E2E App Complaint Registration -> E-Ticket Tracking ID -> Web Portal URL', (
    WidgetTester tester,
  ) async {
    // 1. Citizen enters complaint details & locks GPS
    final draft = ComplaintDraft(
      category: ComplaintCategory.roadPothole,
      title: 'Deep pothole near bus stand main road',
      description: 'Large pothole near the central bus stand causing severe traffic jams and two-wheeler accidents.',
      latitude: 16.5065,
      longitude: 80.6485,
      locationSource: LocationSource.gps,
      streetAddress: 'MG Road, Bus Stand Junction',
      area: 'Ward 14',
      citizenUid: 'citizen_e2e_001',
    );
    expect(draft.isReadyForReview, isTrue);

    // 2. Unified CivicAI v5.0 classifies & routes
    final ai = await tester.runAsync(() => CivicAI.instance.analyze(
          description: draft.description,
          title: draft.title,
        ));
    expect(ai, isNotNull);
    expect(ai!.category, equals(ComplaintCategory.roadPothole));
    expect(ai.isUrgent, isTrue);

    // 3. Construct canonical Complaint with App Tracking ID
    final trackingId = draft.idempotencyKey;
    final complaint = Complaint(
      id: trackingId,
      citizenUid: draft.citizenUid!,
      category: draft.category!,
      title: draft.title,
      description: draft.description,
      isUrgent: ai.isUrgent,
      latitude: draft.latitude,
      longitude: draft.longitude,
      locationSource: draft.locationSource,
      streetAddress: draft.streetAddress,
      area: draft.area,
      assignedDepartment: ai.department,
      status: ComplaintStatus.submitted,
      createdAt: DateTime.now(),
    );

    // 4. Render Official Municipal E-Ticket Receipt Screen
    final ticketScreen = MunicipalETicketScreen(
      complaint: complaint,
      complaintId: trackingId,
    );
    await tester.pumpWidget(MaterialApp(home: ticketScreen));
    await tester.pumpAndSettle();

    expect(find.textContaining('MUNI-KA-TKT-'), findsWidgets);
    expect(ticketScreen.portalVerificationUrl, contains('https://civicconnect-gis-command-centre.vercel.app/?track=$trackingId'));

    // ignore: avoid_print
    print('E2E_APP_TRACKING_ID=$trackingId');
    // ignore: avoid_print
    print('E2E_FORMATTED_TICKET=${ticketScreen.formattedTrackingId}');
    // ignore: avoid_print
    print('E2E_WEB_TRACK_URL=${ticketScreen.portalVerificationUrl}');
    // ignore: avoid_print
    print('E2E_AI_CATEGORY=${ai.category.id} (${ai.confidencePercent}%) | DEPT=${ai.department} | URGENT=${ai.isUrgent}');
  });
}
