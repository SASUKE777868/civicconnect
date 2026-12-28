import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civicconnect_app/screens/auth/email_verification_screen.dart';
import 'package:civicconnect_app/services/email_verification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CivicConnect Municipal Email Verification Code Test Suite', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('1. generateCode generates authentic 6-digit numeric codes', () {
      final service = EmailVerificationService();
      for (int i = 0; i < 20; i++) {
        final code = service.generateCode();
        expect(code.length, equals(6));
        expect(int.tryParse(code), isNotNull);
        expect(int.parse(code), inInclusiveRange(100000, 999999));
      }
    });

    test('2. EmailVerificationSession models expiration and cooldown correctly', () {
      final now = DateTime.now();
      final activeSession = EmailVerificationSession(
        email: 'citizen@example.gov.in',
        code: '123456',
        createdAt: now,
        expiresAt: now.add(const Duration(minutes: 10)),
        cooldownUntil: now.add(const Duration(seconds: 45)),
        remainingAttempts: 5,
      );

      expect(activeSession.isExpired, isFalse);
      expect(activeSession.isCooldownActive, isTrue);
      expect(activeSession.cooldownSecondsRemaining, greaterThan(0));

      final expiredSession = EmailVerificationSession(
        email: 'citizen@example.gov.in',
        code: '654321',
        createdAt: now.subtract(const Duration(minutes: 15)),
        expiresAt: now.subtract(const Duration(minutes: 5)),
        cooldownUntil: now.subtract(const Duration(minutes: 4)),
        remainingAttempts: 5,
      );

      expect(expiredSession.isExpired, isTrue);
      expect(expiredSession.isCooldownActive, isFalse);
      expect(expiredSession.cooldownSecondsRemaining, equals(0));
    });

    test('3. sendVerificationCode rejects invalid emails and enforces cooldown', () async {
      final service = EmailVerificationService();

      // Invalid email formats
      final invalid1 = await service.sendVerificationCode('');
      expect(invalid1.success, isFalse);
      expect(invalid1.message, contains('valid email'));

      final invalid2 = await service.sendVerificationCode('not-an-email');
      expect(invalid2.success, isFalse);
      expect(invalid2.message, contains('valid email'));

      // Valid email dispatch
      final valid = await service.sendVerificationCode('citizen.delhi@gov.in');
      expect(valid.success, isTrue);
      expect(valid.code?.length, equals(6));
      expect(valid.cooldownSeconds, equals(60));

      // Attempt immediate resend while cooldown is active
      final spamResend = await service.sendVerificationCode('citizen.delhi@gov.in', isResend: true);
      expect(spamResend.success, isFalse);
      expect(spamResend.message, contains('Please wait'));
    });

    test('4. verifyCode validates correct code and rejects wrong or malformed codes', () async {
      final service = EmailVerificationService();
      const testEmail = 'verify.citizen@gov.in';

      final dispatch = await service.sendVerificationCode(testEmail);
      expect(dispatch.success, isTrue);
      final validCode = dispatch.code!;

      // Wrong length
      final shortCode = await service.verifyCode(email: testEmail, code: '123');
      expect(shortCode.isSuccess, isFalse);
      expect(shortCode.message, contains('6-digit'));

      // Non-numeric
      final nonNumeric = await service.verifyCode(email: testEmail, code: 'abcdef');
      expect(nonNumeric.isSuccess, isFalse);
      expect(nonNumeric.message, contains('6-digit'));

      // Incorrect 6-digit code
      final wrongCode = await service.verifyCode(email: testEmail, code: '000000');
      expect(wrongCode.isSuccess, isFalse);
      expect(wrongCode.message, contains('Incorrect verification code'));

      // Correct code
      final correct = await service.verifyCode(email: testEmail, code: validCode);
      expect(correct.isSuccess, isTrue);
      expect(correct.message, contains('Email verified successfully'));
    });

    testWidgets('5. EmailVerificationScreen displays target email, code input, and verify button', (tester) async {
      bool onVerifiedCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: EmailVerificationScreen(
            email: 'resident.ward12@civicconnect.in',
            isNewRegistration: true,
            onVerified: () => onVerifiedCalled = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Header and email pill
      expect(find.text('Verify Your Email Address'), findsOneWidget);
      expect(find.text('resident.ward12@civicconnect.in'), findsOneWidget);

      // 6-digit code input field and verify actions
      expect(find.text('Method 2: 6-Digit Verification Code'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);

      // Verify button, link button, and mandatory Sign Out (no Skip allowed)
      expect(find.text('Verify 6-Digit Code'), findsOneWidget);
      expect(find.text('I\'ve Clicked the Verification Link'), findsOneWidget);
      expect(find.text('Skip'), findsNothing);
      expect(find.text('Sign Out'), findsOneWidget);
      expect(onVerifiedCalled, isFalse);
    });
  });
}
