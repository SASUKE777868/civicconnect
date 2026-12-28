import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:civicconnect_app/screens/auth/welcome_auth_screen.dart';
import 'package:civicconnect_app/screens/auth/login_screen.dart';
import 'package:civicconnect_app/screens/auth/phone_auth_screen.dart';
import 'package:civicconnect_app/screens/auth/register_screen.dart';
import 'package:civicconnect_app/widgets/civic_button.dart';

void main() {
  group('WelcomeAuthScreen 3/4 Rotating Images & Gateway Test Suite', () {
    testWidgets('1. WelcomeAuthScreen renders 3/4 rotating image carousel, branding, and indicators',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: WelcomeAuthScreen(),
        ),
      );
      await tester.pump();

      // Verify Branding
      expect(find.text('CivicConnect'), findsOneWidget);
      expect(find.text('Citizen Portal • Municipal Services'), findsOneWidget);

      // Verify PageView is present for rotating images
      expect(find.byType(PageView), findsOneWidget);

      // Verify Initial Tagline
      expect(find.text('Empowering Citizens, Transforming Cities'), findsOneWidget);
    });

    testWidgets('2. Bottom section displays separate Email, Phone OTP, and Register options',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: WelcomeAuthScreen(),
        ),
      );
      await tester.pump();

      // Find buttons in the bottom card
      final emailLoginButton = find.widgetWithText(CivicButton, 'Sign In with Email');
      final phoneOtpButton = find.widgetWithText(CivicButton, 'Sign In with Phone OTP');
      final registerButton = find.widgetWithText(CivicButton, 'Register New Account');

      expect(emailLoginButton, findsOneWidget);
      expect(phoneOtpButton, findsOneWidget);
      expect(registerButton, findsOneWidget);
      expect(find.byType(CivicButton), findsNWidgets(3));
    });

    testWidgets('3. Tapping Sign In with Email navigates to LoginScreen',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: WelcomeAuthScreen(),
        ),
      );
      await tester.pump();

      await tester.tap(find.widgetWithText(CivicButton, 'Sign In with Email'));
      await tester.pumpAndSettle();

      // Verify navigation to LoginScreen
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
    });

    testWidgets('4. Tapping Sign In with Phone OTP navigates to PhoneAuthScreen',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: WelcomeAuthScreen(),
        ),
      );
      await tester.pump();

      await tester.tap(find.widgetWithText(CivicButton, 'Sign In with Phone OTP'));
      await tester.pumpAndSettle();

      // Verify navigation to PhoneAuthScreen
      expect(find.byType(PhoneAuthScreen), findsOneWidget);
      expect(find.text('Phone Sign In'), findsOneWidget);
      expect(find.text('Sign in with Mobile'), findsOneWidget);
    });

    testWidgets('5. Tapping Register navigates to RegisterScreen',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: WelcomeAuthScreen(),
        ),
      );
      await tester.pump();

      await tester.tap(find.widgetWithText(CivicButton, 'Register New Account'));
      await tester.pumpAndSettle();

      // Verify navigation to RegisterScreen
      expect(find.byType(RegisterScreen), findsOneWidget);
    });
  });
}
