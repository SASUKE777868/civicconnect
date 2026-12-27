import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:civicconnect_app/screens/auth/login_screen.dart';
import 'package:civicconnect_app/screens/auth/register_screen.dart';
import 'package:civicconnect_app/screens/auth/forgot_password_screen.dart';
import 'package:civicconnect_app/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

void main() {
  group('Phase 3 Firebase Authentication UI & Validation Suite', () {
    testWidgets('LoginScreen renders branding, fields, and action buttons',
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

      expect(find.text('CivicConnect'), findsOneWidget);
      expect(find.text('Citizen Portal • Municipal Services'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
    });

    testWidgets('LoginScreen validates email format and required fields',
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

      // Tap Sign In with empty fields
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email address'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);

      // Enter invalid email
      final textFields = find.byType(TextFormField);
      await tester.enterText(textFields.first, 'invalid-email-format');
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address'), findsOneWidget);
    });

    testWidgets('RegisterScreen validates all fields, password match, and terms',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: RegisterScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Join CivicConnect'), findsOneWidget);
      expect(find.text('Full Name'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);

      // Tap Create Account without filling
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your full name'), findsOneWidget);
      expect(find.text('Please enter your email address'), findsOneWidget);
      expect(find.text('Please enter a password'), findsOneWidget);

      // Fill weak password first to verify password rules
      final textFields = find.byType(TextFormField);
      await tester.enterText(textFields.at(0), 'John Citizen');
      await tester.enterText(textFields.at(1), 'john@example.org');
      await tester.enterText(textFields.at(2), 'weak');
      await tester.enterText(textFields.at(3), 'weak');
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Password must be at least 8 characters'), findsOneWidget);

      // Fill strong password with mismatched confirm password
      await tester.enterText(textFields.at(2), 'Password@123');
      await tester.enterText(textFields.at(3), 'Mismatch@456');
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match'), findsOneWidget);

      // Fix confirm password but do not accept terms
      await tester.enterText(textFields.at(3), 'Password@123');
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(
        find.text(
            'Please accept the Terms of Service & Privacy Notice to continue.'),
        findsOneWidget,
      );
    });

    testWidgets('ForgotPasswordScreen validates email and provides return navigation',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: ForgotPasswordScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Forgot Your Password?'), findsOneWidget);
      expect(find.text('Send Reset Link'), findsOneWidget);
      expect(find.text('Back to Sign In'), findsOneWidget);

      // Try empty submission
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your registered email'), findsOneWidget);
    });

    test('AuthService error message mapping covers all common Firebase Auth codes', () {
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'invalid-email')),
        contains('format is not valid'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'user-disabled')),
        contains('account has been disabled'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'user-not-found')),
        contains('No citizen account found'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'wrong-password')),
        contains('Incorrect password'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'email-already-in-use')),
        contains('already registered'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'weak-password')),
        contains('too weak'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'too-many-requests')),
        contains('Too many unsuccessful attempts'),
      );
      expect(
        AuthService.getErrorMessage(FirebaseAuthException(code: 'network-request-failed')),
        contains('Network connection unavailable'),
      );
    });
  });
}
