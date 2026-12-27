import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:civicconnect_app/services/security_service.dart';

void main() {
  group('SecurityService - Input Sanitization & Injection Defense', () {
    late SecurityService securityService;

    setUp(() {
      securityService = SecurityService();
    });

    test('strips <script> tags and malicious payloads', () {
      const dirty = 'Pothole on Main Road <script>alert("hacked")</script> near hospital';
      final clean = securityService.sanitizeInput(dirty);
      expect(clean, equals('Pothole on Main Road  near hospital'));
      expect(clean.contains('<script>'), isFalse);
      expect(clean.contains('alert'), isFalse);
    });

    test('neutralizes DOM event handlers like onerror and onload', () {
      const dirty = '<img src="invalid.jpg" onerror="fetch(\'malicious.com\')" /> Broken drain';
      final clean = securityService.sanitizeInput(dirty);
      expect(clean.contains('onerror'), isFalse);
      expect(clean.contains('fetch'), isFalse);
    });

    test('strips dangerous iframe and embed elements', () {
      const dirty = 'Report text <iframe src="http://evil.com"></iframe> finished';
      final clean = securityService.sanitizeInput(dirty);
      expect(clean, equals('Report text  finished'));
    });

    test('neutralizes SQL injection patterns', () {
      const dirty = "Street light broken'; DROP TABLE complaints; --";
      final clean = securityService.sanitizeInput(dirty);
      expect(clean.contains('DROP TABLE'), isFalse);
      expect(clean.contains('--'), isFalse);
    });

    test('strips directory traversal patterns (../ and ..\\)', () {
      const dirty = '../../etc/passwd';
      final clean = securityService.sanitizeInput(dirty);
      expect(clean.contains('..'), isFalse);
    });

    test('truncates strings that exceed maximum allowed length', () {
      final longString = 'A' * 4000;
      final clean = securityService.sanitizeInput(longString, maxLength: 500);
      expect(clean.length, equals(500));
    });
  });

  group('SecurityService - Privacy & PII Masking', () {
    late SecurityService securityService;

    setUp(() {
      securityService = SecurityService();
    });

    test('masks phone numbers safely', () {
      final masked = securityService.maskPhoneNumber('+919876543210');
      expect(masked.startsWith('+919'), isTrue);
      expect(masked.endsWith('210'), isTrue);
      expect(masked.contains('***'), isTrue);
      expect(masked.length, equals(13));
    });

    test('handles empty or null phone number gracefully', () {
      expect(securityService.maskPhoneNumber(null), equals('Not provided'));
      expect(securityService.maskPhoneNumber(''), equals('Not provided'));
    });

    test('masks email addresses accurately', () {
      expect(securityService.maskEmail('citizen.tn@gmail.com'), equals('c***n@gmail.com'));
      expect(securityService.maskEmail('user@civic.gov.in'), equals('u***r@civic.gov.in'));
      expect(securityService.maskEmail(null), equals('Not provided'));
    });
  });

  group('SecurityService - App Lock PIN & Integrity Checksum', () {
    late SecurityService securityService;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      securityService = SecurityService();
    });

    test('sets and verifies 4-digit App Lock PIN', () async {
      expect(await securityService.isAppLockEnabled(), isFalse);

      final success = await securityService.setAppLockPin('1234');
      expect(success, isTrue);
      expect(await securityService.isAppLockEnabled(), isTrue);

      // Verify correct PIN
      final isCorrect = await securityService.verifyAppLockPin('1234');
      expect(isCorrect, isTrue);

      // Verify incorrect PIN
      final isWrong = await securityService.verifyAppLockPin('9999');
      expect(isWrong, isFalse);

      // Disable App Lock
      await securityService.disableAppLock();
      expect(await securityService.isAppLockEnabled(), isFalse);
    });

    test('rejects invalid PIN formats (non-numeric or wrong length)', () async {
      expect(await securityService.setAppLockPin('12'), isFalse);
      expect(await securityService.setAppLockPin('abcd'), isFalse);
      expect(await securityService.setAppLockPin('12345'), isFalse);
    });

    test('generates deterministic tamper-proof SHA-256 integrity token', () {
      final token1 = securityService.generateIntegrityChecksum(
        complaintId: 'COMP-101',
        citizenUid: 'UID-999',
        category: 'Road',
        latitude: 13.0827,
        longitude: 80.2707,
      );

      final token2 = securityService.generateIntegrityChecksum(
        complaintId: 'COMP-101',
        citizenUid: 'UID-999',
        category: 'Road',
        latitude: 13.0827,
        longitude: 80.2707,
      );

      final tokenTampered = securityService.generateIntegrityChecksum(
        complaintId: 'COMP-101',
        citizenUid: 'UID-999',
        category: 'Road',
        latitude: 13.0828, // slight coordinate modification
        longitude: 80.2707,
      );

      expect(token1.startsWith('SEC-'), isTrue);
      expect(token1, equals(token2));
      expect(token1, isNot(equals(tokenTampered)));
    });

    test('returns structured security audit defense list', () {
      final defenses = securityService.getSecurityAuditDefenses();
      expect(defenses.length, greaterThanOrEqualTo(5));
      expect(defenses.any((d) => d['title']!.contains('TLS 1.3')), isTrue);
      expect(defenses.any((d) => d['title']!.contains('ADB')), isTrue);
    });
  });
}
