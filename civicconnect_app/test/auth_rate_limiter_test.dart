import 'package:civicconnect_app/services/auth_rate_limiter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AuthRateLimiter Security Tests', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await AuthRateLimiter.recordSuccess();
    });

    test('locks login after 5 failed attempts and resets on success', () async {
      final initial = await AuthRateLimiter.getStatus();
      expect(initial.isBlocked, isFalse);
      expect(initial.attemptsLeft, 5);

      for (int i = 1; i <= 4; i++) {
        final step = await AuthRateLimiter.recordFailure();
        expect(step.isBlocked, isFalse);
        expect(step.attemptsLeft, 5 - i);
      }

      final locked = await AuthRateLimiter.recordFailure();
      expect(locked.isBlocked, isTrue);
      expect(locked.attemptsLeft, 0);
      expect(locked.remainingLockout.inSeconds, greaterThanOrEqualTo(55));
      expect(locked.remainingLockout.inSeconds, lessThanOrEqualTo(60));

      await AuthRateLimiter.recordSuccess();
      final cleared = await AuthRateLimiter.getStatus();
      expect(cleared.isBlocked, isFalse);
      expect(cleared.attemptsUsed, 0);
      expect(cleared.attemptsLeft, 5);
    });

    test('formats lockout duration cleanly', () {
      expect(AuthRateLimiter.formatDuration(const Duration(minutes: 2, seconds: 5)), '2m 05s');
      expect(AuthRateLimiter.formatDuration(const Duration(seconds: 42)), '42s');
    });
  });
}
