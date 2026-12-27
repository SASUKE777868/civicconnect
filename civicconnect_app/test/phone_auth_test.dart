import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:civicconnect_app/screens/auth/login_screen.dart';
import 'package:civicconnect_app/screens/auth/phone_auth_screen.dart';
import 'package:civicconnect_app/services/auth_service.dart';

void main() {
  group('Firebase Phone Authentication & Indian (+91) OTP Test Suite', () {
    test('1. formatIndianPhoneNumber validates and standardizes 10-digit Indian numbers', () {
      // Valid inputs
      expect(AuthService.formatIndianPhoneNumber('9876543210'), equals('+919876543210'));
      expect(AuthService.formatIndianPhoneNumber('8123456789'), equals('+918123456789'));
      expect(AuthService.formatIndianPhoneNumber('7001122334'), equals('+917001122334'));
      expect(AuthService.formatIndianPhoneNumber('6398765432'), equals('+916398765432'));

      // With prefix / formatting
      expect(AuthService.formatIndianPhoneNumber('+91 9876543210'), equals('+919876543210'));
      expect(AuthService.formatIndianPhoneNumber('+91-98765-43210'), equals('+919876543210'));
      expect(AuthService.formatIndianPhoneNumber('09876543210'), equals('+919876543210'));
      expect(AuthService.formatIndianPhoneNumber('919876543210'), equals('+919876543210'));

      // Invalid inputs
      expect(AuthService.formatIndianPhoneNumber(''), isNull);
      expect(AuthService.formatIndianPhoneNumber('12345'), isNull); // Too short
      expect(AuthService.formatIndianPhoneNumber('1234567890'), isNull); // Starts with 1
      expect(AuthService.formatIndianPhoneNumber('5555555555'), isNull); // Starts with 5
      expect(AuthService.formatIndianPhoneNumber('abcdefghij'), isNull); // Non-numeric
      expect(AuthService.formatIndianPhoneNumber('987654321099'), isNull); // Too long
    });

    test('2. getErrorMessage maps all phone-auth specific Firebase exceptions to citizen explanations', () {
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'invalid-phone-number')),
        contains('10-digit mobile number'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'quota-exceeded')),
        contains('SMS quota has been exceeded'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'captcha-check-failed')),
        contains('verification failed'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'app-not-authorized')),
        contains('Android SHA-1 fingerprint'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'invalid-verification-code')),
        contains('Invalid OTP entered'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'invalid-verification-id')),
        contains('session has expired or is invalid'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'credential-already-in-use')),
        contains('already linked to another citizen'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'provider-already-linked')),
        contains('already linked to a phone number'),
      );
    });

    testWidgets('3. PhoneAuthScreen renders Step 1 with +91 country badge and input validation',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: PhoneAuthScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1 UI Elements
      expect(find.text('Sign in with Mobile'), findsOneWidget);
      expect(find.text('🇮🇳 +91'), findsOneWidget);
      expect(find.text('Mobile Number'), findsOneWidget);
      expect(find.text('Get OTP'), findsOneWidget);

      // Tap Get OTP with empty field
      await tester.tap(find.text('Get OTP'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your mobile number'), findsOneWidget);

      // Enter invalid mobile number (starts with 2)
      final phoneField = find.byType(TextFormField).first;
      await tester.enterText(phoneField, '2345678901');
      await tester.tap(find.text('Get OTP'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);
    });

    testWidgets('4. LoginScreen includes Sign In with Phone OTP action and navigates to PhoneAuthScreen',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign In with Phone OTP'), findsOneWidget);

      // Tap the Phone OTP button
      await tester.tap(find.text('Sign In with Phone OTP'));
      await tester.pumpAndSettle();

      // Verifies navigation to PhoneAuthScreen
      expect(find.byType(PhoneAuthScreen), findsOneWidget);
      expect(find.text('Sign in with Mobile'), findsOneWidget);
    });
  });
}
