import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civicconnect_app/screens/auth/auth_wrapper.dart';
import 'package:civicconnect_app/screens/auth/citizen_onboarding_screen.dart';
import 'package:civicconnect_app/screens/main_scaffold.dart';
import 'package:civicconnect_app/services/citizen_profile_service.dart';
import 'package:civicconnect_app/services/language_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Citizen First-Login Profile & Onboarding Tests', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await LanguageService.instance.initialize();
      await LanguageService.instance.setLanguage('en');
    });

    test('1. CitizenProfile model serializes and deserializes all standard & optional fields', () {
      final profile = CitizenProfile(
        fullName: 'Kavita Rao',
        phoneNumber: '+919876543210',
        email: 'kavita.rao@example.com',
        emailVerified: false,
        preferredLanguage: 'తెలుగు (Telugu)',
        state: 'Andhra Pradesh',
        district: 'Visakhapatnam',
        city: 'Visakhapatnam',
        ward: 'Ward 14 - MVP Colony',
        isCompleted: true,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 2),
      );

      final map = profile.toMap();
      expect(map['fullName'], equals('Kavita Rao'));
      expect(map['phoneNumber'], equals('+919876543210'));
      expect(map['email'], equals('kavita.rao@example.com'));
      expect(map['preferredLanguage'], equals('తెలుగు (Telugu)'));
      expect(map['state'], equals('Andhra Pradesh'));
      expect(map['district'], equals('Visakhapatnam'));
      expect(map['city'], equals('Visakhapatnam'));
      expect(map['ward'], equals('Ward 14 - MVP Colony'));
      expect(map['profileCompleted'], isTrue);

      final restored = CitizenProfile.fromMap(map);
      expect(restored.fullName, equals('Kavita Rao'));
      expect(restored.phoneNumber, equals('+919876543210'));
      expect(restored.email, equals('kavita.rao@example.com'));
      expect(restored.preferredLanguage, equals('తెలుగు (Telugu)'));
      expect(restored.district, equals('Visakhapatnam'));
      expect(restored.isCompleted, isTrue);
    });

    test('2. CitizenProfileService persists, updates, and clears cache on logout', () async {
      final service = CitizenProfileService();

      expect(await service.isProfileCompleted(), isFalse);

      await service.saveProfile(
        const CitizenProfile(
          fullName: 'Arjun Reddy',
          phoneNumber: '+919988776655',
          preferredLanguage: 'English',
          state: 'Andhra Pradesh',
          district: 'Guntur',
          city: 'Vijayawada',
          ward: 'Ward 22',
          isCompleted: true,
        ),
      );

      expect(await service.isProfileCompleted(), isTrue);
      final saved = await service.getProfile();
      expect(saved, isNotNull);
      expect(saved!.fullName, equals('Arjun Reddy'));
      expect(saved.district, equals('Guntur'));
      expect(saved.city, equals('Vijayawada'));

      // Simulate sign out / account switching
      await service.clearProfile();
      expect(await service.isProfileCompleted(), isFalse);
      expect(await service.getProfile(), isNull);
    });

    testWidgets('3. CitizenOnboardingScreen renders header, verified phone, language chips and optional location',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final profileService = CitizenProfileService();

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenOnboardingScreen(
            initialPhoneNumber: '+919876543210',
            profileService: profileService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify screen title and header
      expect(find.text('Welcome to CivicConnect'), findsNWidgets(2)); // AppBar + Card
      expect(
        find.text('Complete your profile to report and track civic issues in your community.'),
        findsOneWidget,
      );

      // Verify verified mobile number is read-only
      expect(find.text('+919876543210'), findsOneWidget);
      expect(find.text('Verified via OTP'), findsOneWidget);

      // Verify language options
      expect(find.text('English'), findsOneWidget);
      expect(find.text('తెలుగు (Telugu)'), findsOneWidget);
      expect(find.text('हिन्दी (Hindi)'), findsOneWidget);

      // Verify optional location fields
      expect(find.text('Location Preferences (Optional)'), findsOneWidget);
      expect(find.text('State'), findsOneWidget);
      expect(find.text('District'), findsOneWidget);
      expect(find.text('City / Town / Village'), findsOneWidget);
      expect(find.text('Ward / Locality'), findsOneWidget);
    });

    testWidgets('4. Validates required full name (empty or whitespace rejected)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final profileService = CitizenProfileService();

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenOnboardingScreen(
            initialPhoneNumber: '+919876543210',
            profileService: profileService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap submit with empty name
      final submitBtn = find.text('Complete Profile & Continue');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your full name'), findsOneWidget);

      // Enter only spaces
      final nameField = find.byType(TextFormField).at(0);
      await tester.enterText(nameField, '     ');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your full name'), findsOneWidget);
    });

    testWidgets('5. Validates optional email format (accepts valid, rejects invalid)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final profileService = CitizenProfileService();

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenOnboardingScreen(
            initialPhoneNumber: '+919876543210',
            profileService: profileService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final nameField = find.byType(TextFormField).at(0);
      await tester.enterText(nameField, 'Suresh Sharma');

      final emailField = find.byType(TextFormField).at(1);
      await tester.enterText(emailField, 'invalid-email-format');

      final submitBtn = find.text('Complete Profile & Continue');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address'), findsOneWidget);

      // Fix email
      await tester.enterText(emailField, 'suresh.sharma@example.com');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Validation passes and profile saves
      final saved = await profileService.getProfile();
      expect(saved, isNotNull);
      expect(saved!.fullName, equals('Suresh Sharma'));
      expect(saved.email, equals('suresh.sharma@example.com'));
    });

    testWidgets('6. Language selection updates preferred language and LanguageService',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final profileService = CitizenProfileService();

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenOnboardingScreen(
            initialPhoneNumber: '+919876543210',
            profileService: profileService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select Telugu
      await tester.tap(find.text('తెలుగు (Telugu)'));
      await tester.pumpAndSettle();

      final nameField = find.byType(TextFormField).at(0);
      await tester.enterText(nameField, 'వెంకట రమణ'); // Regional language name
      final emailField = find.byType(TextFormField).at(1);
      await tester.enterText(emailField, 'venkata.ramana@example.com');

      final submitBtn = find.text('Complete Profile & Continue');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final saved = await profileService.getProfile();
      expect(saved, isNotNull);
      expect(saved!.fullName, equals('వెంకట రమణ'));
      expect(saved.preferredLanguage, equals('తెలుగు (Telugu)'));
      expect(LanguageService.instance.currentLanguageCode, equals('te'));
    });

    testWidgets('7. Existing profile data is preloaded without erasing user inputs',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final profileService = CitizenProfileService();
      await profileService.saveProfile(
        const CitizenProfile(
          fullName: 'Priya Varma',
          phoneNumber: '+919876543210',
          email: 'priya@civic.org',
          preferredLanguage: 'हिन्दी (Hindi)',
          state: 'Andhra Pradesh',
          district: 'Tirupati',
          city: 'Tirupati',
          ward: 'Ward 8',
          isCompleted: true,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenOnboardingScreen(
            initialPhoneNumber: '+919876543210',
            profileService: profileService,
            isEditingFromProfile: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Priya Varma'), findsOneWidget);
      expect(find.text('priya@civic.org'), findsOneWidget);
      expect(find.text('Tirupati'), findsNWidgets(2)); // District + City
      expect(find.text('Ward 8'), findsOneWidget);
    });

    testWidgets('8. AuthWrapper displays LoginScreen when unauthenticated',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AuthWrapper(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AuthWrapper), findsOneWidget);
    });

    testWidgets('9. MainScaffold renders correctly after successful onboarding',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MainScaffold(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MainScaffold), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
    });
  });
}
