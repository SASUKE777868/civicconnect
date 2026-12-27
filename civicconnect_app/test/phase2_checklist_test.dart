import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:civicconnect_app/main.dart';
import 'package:civicconnect_app/screens/main_scaffold.dart';
import 'package:civicconnect_app/screens/report/register_complaint_screen.dart';
import 'package:civicconnect_app/screens/report/select_location_screen.dart';
import 'package:civicconnect_app/screens/report/review_complaint_screen.dart';
import 'package:civicconnect_app/widgets/civic_text_field.dart';

void main() {
  group('Phase 2 Deliverables & Checklist Verification', () {
    testWidgets('1. App opens without crashing', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const CivicConnectApp(home: MainScaffold()));
      await tester.pumpAndSettle();

      expect(find.text('CivicConnect'), findsOneWidget);
      expect(find.byType(MaterialApp), findsOneWidget);
    });

    testWidgets('2. Bottom navigation works across all tabs', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const CivicConnectApp(home: MainScaffold()));
      await tester.pumpAndSettle();

      // Home Tab is initial
      expect(find.text('What would you like to report?'), findsOneWidget);

      // Tap My Reports Tab
      await tester.tap(find.text('My Reports'));
      await tester.pumpAndSettle();
      expect(find.text('No complaints on record'), findsOneWidget);

      // Tap Profile Tab
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Citizen Profile'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Language Settings'), 100);
      expect(find.text('Language Settings'), findsOneWidget);

      // Tap Home Tab again
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('What would you like to report?'), findsOneWidget);
    });

    testWidgets('3. Reporting screens navigate in correct order and 4. Back navigation works', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const CivicConnectApp(home: MainScaffold()));
      await tester.pumpAndSettle();

      // 1. From Home, click "Register\nComplaint" -> Navigates to RegisterComplaintScreen (Step 1)
      await tester.tap(find.text('Register\nComplaint'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterComplaintScreen), findsOneWidget);
      expect(find.text('Register Complaint'), findsOneWidget);

      // Select category via bottom sheet and enter issue description
      await tester.tap(find.text('Select Issue Category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Road / Pothole'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'Hazardous pothole causing severe traffic disruption and safety risk to two-wheelers.',
      );
      await tester.pumpAndSettle();

      // Advance to Step 2: Select Location
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectLocationScreen), findsOneWidget);

      // Test Back navigation from Step 2 to Step 1
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterComplaintScreen), findsOneWidget);

      // Re-advance to Step 2
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectLocationScreen), findsOneWidget);

      // Fill manual location fields in Step 2
      await tester.enterText(
        find.widgetWithText(CivicTextField, 'Street / Road Address'),
        'Cross 4, 8th Main Road',
      );
      await tester.enterText(
        find.widgetWithText(CivicTextField, 'Landmark / Nearby Spot'),
        'Opposite Metro Gate 2',
      );
      await tester.enterText(
        find.widgetWithText(CivicTextField, 'PIN Code'),
        '560001',
      );
      await tester.pumpAndSettle();

      // Proceed to Step 3: Review Complaint
      await tester.tap(find.text('Review Complaint'));
      await tester.pumpAndSettle();

      expect(find.byType(ReviewComplaintScreen), findsOneWidget);
      expect(find.text('Road / Pothole'), findsOneWidget);

      // Test submission boundary in Step 5
      await tester.tap(find.text('Submit Complaint'));
      await tester.pumpAndSettle();
      expect(find.text('Submission Status'), findsOneWidget);
      await tester.tap(find.text('Understood'));
      await tester.pumpAndSettle();
    });

    testWidgets('5. UI remains usable and does not overflow on compact mobile screens (360x780)', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 780 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const CivicConnectApp(home: MainScaffold()));
      await tester.pumpAndSettle();

      // Home renders without layout overflow
      expect(tester.takeException(), isNull);
      expect(find.text('CivicConnect'), findsOneWidget);

      // My Reports renders without layout overflow
      await tester.tap(find.text('My Reports'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('No complaints on record'), findsOneWidget);

      // Profile renders without layout overflow
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Citizen Profile'), findsOneWidget);
    });

    testWidgets('6. Empty states contain no fake complaints or fabricated statistics', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const CivicConnectApp(home: MainScaffold()));
      await tester.pumpAndSettle();

      // Check Home empty state
      expect(find.text('No reports filed yet'), findsOneWidget);
      expect(find.textContaining('resolved'), findsNothing);
      expect(find.textContaining('Ticket #'), findsNothing);
      expect(find.textContaining('dummy'), findsNothing);

      // Check My Reports empty state
      await tester.tap(find.text('My Reports'));
      await tester.pumpAndSettle();

      expect(find.text('No complaints on record'), findsOneWidget);
      expect(find.textContaining('resolved'), findsNothing);
      expect(find.textContaining('Ticket #'), findsNothing);
    });
  });
}
