import 'package:shared_preferences/shared_preferences.dart';

/// Persistent sliding-window login rate limiter to defend against OTP brute-force
/// and automated credential-stuffing attacks.
///
/// Policy:
/// - Maximum 5 failed OTP / login attempts within a 10-minute sliding window.
/// - Exceeding the limit triggers a 15-minute temporary lockout.
/// - Resets immediately upon a verified login.
class AuthRateLimiter {
  AuthRateLimiter._();

  static const int maxAttempts = 5;
  static const Duration windowDuration = Duration(minutes: 10);
  static const Duration lockoutDuration = Duration(minutes: 15);

  static const String _attemptsKey = 'cc_auth_rl_attempts_v1';
  static const String _lockedUntilKey = 'cc_auth_rl_locked_until_v1';

  // In-memory fallback so unit/widget tests without SharedPreferences still work cleanly.
  static List<int> _memAttempts = <int>[];
  static int _memLockedUntil = 0;

  static Future<AuthRateLimitStatus> getStatus() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final state = await _readState();
    final recent = state.attempts
        .where((ts) => now - ts < windowDuration.inMilliseconds)
        .toList();

    if (state.lockedUntil > now) {
      return AuthRateLimitStatus(
        isBlocked: true,
        remainingLockout: Duration(milliseconds: state.lockedUntil - now),
        attemptsUsed: maxAttempts,
        attemptsLeft: 0,
      );
    }

    if (recent.length != state.attempts.length || state.lockedUntil != 0) {
      await _writeState(recent, 0);
    }

    return AuthRateLimitStatus(
      isBlocked: false,
      remainingLockout: Duration.zero,
      attemptsUsed: recent.length,
      attemptsLeft: (maxAttempts - recent.length).clamp(0, maxAttempts),
    );
  }

  static Future<AuthRateLimitStatus> recordFailure() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final state = await _readState();
    final recent = state.attempts
        .where((ts) => now - ts < windowDuration.inMilliseconds)
        .toList()
      ..add(now);

    final shouldLock = recent.length >= maxAttempts;
    final lockedUntil = shouldLock ? now + lockoutDuration.inMilliseconds : 0;
    await _writeState(recent, lockedUntil);

    return AuthRateLimitStatus(
      isBlocked: shouldLock,
      remainingLockout: shouldLock ? lockoutDuration : Duration.zero,
      attemptsUsed: recent.length.clamp(0, maxAttempts),
      attemptsLeft: (maxAttempts - recent.length).clamp(0, maxAttempts),
    );
  }

  static Future<void> recordSuccess() async {
    await _writeState(<int>[], 0);
  }

  static String formatDuration(Duration d) {
    final totalSeconds = d.inSeconds.clamp(0, 86400);
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    if (mins > 0) {
      return '${mins}m ${secs.toString().padLeft(2, '0')}s';
    }
    return '${secs}s';
  }

  static Future<_RateState> _readState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawList = prefs.getStringList(_attemptsKey) ?? <String>[];
      final attempts = rawList
          .map((s) => int.tryParse(s))
          .whereType<int>()
          .toList();
      final lockedUntil = prefs.getInt(_lockedUntilKey) ?? 0;
      _memAttempts = attempts;
      _memLockedUntil = lockedUntil;
      return _RateState(attempts: attempts, lockedUntil: lockedUntil);
    } catch (_) {
      return _RateState(attempts: List<int>.from(_memAttempts), lockedUntil: _memLockedUntil);
    }
  }

  static Future<void> _writeState(List<int> attempts, int lockedUntil) async {
    _memAttempts = List<int>.from(attempts);
    _memLockedUntil = lockedUntil;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _attemptsKey,
        attempts.map((e) => e.toString()).toList(),
      );
      await prefs.setInt(_lockedUntilKey, lockedUntil);
    } catch (_) {
      // Fallback to in-memory state if SharedPreferences is unavailable
    }
  }
}

class AuthRateLimitStatus {
  const AuthRateLimitStatus({
    required this.isBlocked,
    required this.remainingLockout,
    required this.attemptsUsed,
    required this.attemptsLeft,
  });

  final bool isBlocked;
  final Duration remainingLockout;
  final int attemptsUsed;
  final int attemptsLeft;
}

class _RateState {
  const _RateState({required this.attempts, required this.lockedUntil});

  final List<int> attempts;
  final int lockedUntil;
}
