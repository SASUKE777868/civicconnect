import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:civicconnect_app/models/complaint.dart';
import 'package:civicconnect_app/models/complaint_category.dart';
import 'package:civicconnect_app/models/complaint_draft.dart';
import 'package:civicconnect_app/screens/report/municipal_e_ticket_screen.dart';

void main() {
  group('Municipal E-Ticket & Tracking ID Test Suite', () {
    final sampleComplaint = Complaint(
      id: 'doc987654321',
      citizenUid: 'citizen_xyz_123',
      category: ComplaintCategory.roadPothole,
      title: 'Dangerous Pothole on 100ft Road',
      description: 'Deep road cavity causing severe vehicular damage near signal.',
      latitude: 12.9716,
      longitude: 77.5946,
      locationSource: LocationSource.gps,
      streetAddress: '100ft Road, Indiranagar',
      area: 'Ward 82, East Zone',
      pincode: '560038',
      status: ComplaintStatus.submitted,
      createdAt: DateTime(2026, 10, 20, 10, 30),
    );

    testWidgets('1. MunicipalETicketScreen renders official municipal header and formatted tracking ID',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalETicketScreen(
            complaint: sampleComplaint,
            complaintId: sampleComplaint.id,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Header
      expect(find.text('MUNICIPAL GRIEVANCE CELL'), findsOneWidget);
      expect(find.text('Official Citizen Complaint E-Ticket'), findsOneWidget);
      expect(find.text('ISSUED'), findsOneWidget);

      // Verify Tracking ID Box
      expect(find.text('OFFICIAL COMPLAINT TRACKING ID'), findsOneWidget);
      expect(find.text('MUNI-KA-TKT-DOC98765'), findsOneWidget);
    });

    testWidgets('2. MunicipalETicketScreen displays municipal portal verification link & SLA notice',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalETicketScreen(
            complaint: sampleComplaint,
            complaintId: sampleComplaint.id,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Portal Verification Link
      expect(find.text('Municipal Website Verification Portal'), findsOneWidget);
      expect(
        find.text('https://civicconnect-gis-command-centre.vercel.app/?track=doc987654321'),
        findsOneWidget,
      );

      // Verify Details Matrix
      expect(find.text('Road / Pothole'), findsOneWidget);
      expect(find.text('Dangerous Pothole on 100ft Road'), findsOneWidget);
      expect(find.text('48 to 72 Hours (Municipal Priority Review)'), findsOneWidget);
      expect(find.textContaining('Instant On-Site Verified'), findsOneWidget);
    });

    testWidgets('3. MunicipalETicketScreen provides utility actions: Save, Copy ID, and Track in App',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalETicketScreen(
            complaint: sampleComplaint,
            complaintId: sampleComplaint.id,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Save E-Ticket'), findsOneWidget);
      expect(find.text('Copy ID'), findsOneWidget);
      expect(find.text('Track Status in App'), findsOneWidget);

      // Tap Copy ID
      await tester.tap(find.text('Copy ID'));
      await tester.pump();

      // Snackbar should appear
      expect(find.textContaining('copied to clipboard'), findsOneWidget);
    });
  });
}
