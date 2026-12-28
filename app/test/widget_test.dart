import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:civicconnect_app/main.dart';
import 'package:civicconnect_app/models/complaint_draft.dart';
import 'package:civicconnect_app/screens/main_scaffold.dart';
import 'package:civicconnect_app/screens/report/select_category_screen.dart';
import 'package:civicconnect_app/screens/report/add_description_screen.dart';

void main() {
  testWidgets('CivicConnect renders home screen and empty state', (WidgetTester tester) async {
    // Configure standard mobile device viewport
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const CivicConnectApp(home: MainScaffold()));
    await tester.pumpAndSettle();

    // Verify app brand and primary heading
    expect(find.text('CivicConnect'), findsOneWidget);
    expect(find.text('What would you like to report?'), findsOneWidget);
    expect(find.text('Register\nComplaint'), findsOneWidget);

    // Verify recent reports empty state
    expect(find.text('Recent Reports'), findsOneWidget);
    expect(find.text('No reports filed yet'), findsOneWidget);
  });

  testWidgets('Bottom navigation switches tabs to My Reports and Profile', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const CivicConnectApp(home: MainScaffold()));
    await tester.pumpAndSettle();

    // Switch to My Reports tab
    await tester.tap(find.text('My Reports'));
    await tester.pumpAndSettle();

    expect(find.text('No complaints on record'), findsOneWidget);
    expect(find.text('All Reports'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Resolved'), findsOneWidget);

    // Switch to Profile tab
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Citizen Profile'), findsOneWidget);
    expect(find.text('Citizen User'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Language Settings'), 100);
    expect(find.text('Language Settings'), findsOneWidget);
  });

  testWidgets('SelectCategoryScreen validates selection before proceeding', (WidgetTester tester) async {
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

    // Attempt to continue without selecting
    await tester.tap(find.text('Continue to Description'));
    await tester.pumpAndSettle();

    // Expect validation message
    expect(find.text('Please select a category to continue.'), findsOneWidget);

    // Select Road/Pothole category
    await tester.tap(find.text('Road / Pothole'));
    await tester.pumpAndSettle();

    // Attempt continue after selection
    await tester.tap(find.text('Continue to Description'));
    await tester.pumpAndSettle();

    // Should navigate to AddDescriptionScreen
    expect(find.byType(AddDescriptionScreen), findsOneWidget);
    expect(find.text('Describe the Issue'), findsOneWidget);
  });
}
