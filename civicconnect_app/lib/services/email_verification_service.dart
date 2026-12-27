import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';
import 'citizen_profile_service.dart';

/// Active email verification session details.
class EmailVerificationSession {
  EmailVerificationSession({
    required this.email,
    required this.code,
    required this.createdAt,
    required this.expiresAt,
    required this.cooldownUntil,
    this.remainingAttempts = 5,
  });

  final String email;
  final String code;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime cooldownUntil;
  int remainingAttempts;

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isCooldownActive => DateTime.now().isBefore(cooldownUntil);
  int get cooldownSecondsRemaining =>
      isCooldownActive ? cooldownUntil.difference(DateTime.now()).inSeconds : 0;

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'code': code,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'cooldownUntil': cooldownUntil.toIso8601String(),
      'remainingAttempts': remainingAttempts,
    };
  }

  factory EmailVerificationSession.fromMap(Map<String, dynamic> map) {
    return EmailVerificationSession(
      email: map['email'] as String? ?? '',
      code: map['code'] as String? ?? '',
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
      expiresAt: DateTime.tryParse(map['expiresAt'] as String? ?? '') ??
          DateTime.now().add(const Duration(minutes: 10)),
      cooldownUntil: DateTime.tryParse(map['cooldownUntil'] as String? ?? '') ?? DateTime.now(),
      remainingAttempts: map['remainingAttempts'] as int? ?? 5,
    );
  }
}

/// Result of dispatching an email verification code.
class EmailCodeDispatchResult {
  const EmailCodeDispatchResult({
    required this.success,
    required this.message,
    this.code,
    this.cooldownSeconds = 0,
    this.alreadyVerified = false,
  });

  final bool success;
  final String message;
  final String? code;
  final int cooldownSeconds;
  final bool alreadyVerified;
}

/// Result of verifying an entered code.
class EmailVerificationResult {
  const EmailVerificationResult({
    required this.isSuccess,
    required this.message,
    this.isExpired = false,
    this.remainingAttempts = 5,
  });

  final bool isSuccess;
  final String message;
  final bool isExpired;
  final int remainingAttempts;
}

/// Service managing municipal 6-digit email verification codes, dispatch,
/// countdown cooldowns, and citizen profile verification updates.
class EmailVerificationService {
  EmailVerificationService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    CitizenProfileService? profileService,
  })  : _customAuth = auth,
        _customFirestore = firestore,
        _profileService = profileService ?? CitizenProfileService.instance;

  static final EmailVerificationService instance = EmailVerificationService();

  final FirebaseAuth? _customAuth;
  final FirebaseFirestore? _customFirestore;
  final CitizenProfileService _profileService;

  FirebaseAuth get _authInstance => _customAuth ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestoreInstance => _customFirestore ?? FirebaseFirestore.instance;

  static const String _kSessionEmail = 'pending_email_verification_email';
  static const String _kSessionCode = 'pending_email_verification_code';
  static const String _kSessionExpiry = 'pending_email_verification_expiry';
  static const String _kSessionCooldown = 'pending_email_verification_cooldown';
  static const String _kSessionAttempts = 'pending_email_verification_attempts';

  EmailVerificationSession? _currentSession;
  String? _lastDispatchedCode;

  EmailVerificationSession? get currentSession => _currentSession;
  String? get lastDispatchedCode => _lastDispatchedCode ?? _currentSession?.code;

  /// Generate a secure, pseudo-random 6-digit verification code.
  String generateCode() {
    final rng = Random.secure();
    final number = 100000 + rng.nextInt(900000);
    return number.toString();
  }

  /// Sends a 6-digit municipal verification code to the target citizen email.
  Future<EmailCodeDispatchResult> sendVerificationCode(
    String email, {
    bool isResend = false,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return const EmailCodeDispatchResult(
        success: false,
        message: 'Please enter a valid email address.',
      );
    }

    // Check existing cooldown
    if (_currentSession != null &&
        _currentSession!.email == cleanEmail &&
        _currentSession!.isCooldownActive) {
      final remaining = _currentSession!.cooldownSecondsRemaining;
      return EmailCodeDispatchResult(
        success: false,
        message: 'Please wait ${remaining}s before requesting a new verification code.',
        cooldownSeconds: remaining,
      );
    }

    final code = generateCode();
    final now = DateTime.now();
    final expiresAt = now.add(const Duration(minutes: 10));
    final cooldownUntil = now.add(const Duration(seconds: 60));

    _currentSession = EmailVerificationSession(
      email: cleanEmail,
      code: code,
      createdAt: now,
      expiresAt: expiresAt,
      cooldownUntil: cooldownUntil,
      remainingAttempts: 5,
    );
    _lastDispatchedCode = code;

    // Persist session to local storage
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSessionEmail, cleanEmail);
      await prefs.setString(_kSessionCode, code);
      await prefs.setString(_kSessionExpiry, expiresAt.toIso8601String());
      await prefs.setString(_kSessionCooldown, cooldownUntil.toIso8601String());
      await prefs.setInt(_kSessionAttempts, 5);
    } catch (_) {}

    // 1. Send official verification email via Firebase Authentication
    String? firebaseNotice;
    try {
      final currentUser = _authInstance.currentUser;
      if (currentUser != null) {
        if (currentUser.email?.toLowerCase() == cleanEmail) {
          if (currentUser.emailVerified) {
            await _profileService.updateEmailVerification(
              emailVerified: true,
              email: cleanEmail,
              uid: currentUser.uid,
            );
            return const EmailCodeDispatchResult(
              success: true,
              message: 'Your email address is already verified!',
              alreadyVerified: true,
            );
          } else {
            await currentUser.sendEmailVerification();
            debugPrint('Official Firebase verification email sent to $cleanEmail');
          }
        } else {
          // If citizen registered via phone or wants to update email address
          try {
            await currentUser.verifyBeforeUpdateEmail(cleanEmail);
            debugPrint('Firebase verifyBeforeUpdateEmail dispatched to $cleanEmail');
          } catch (updateErr) {
            debugPrint('verifyBeforeUpdateEmail note: $updateErr');
            if (updateErr is FirebaseAuthException) {
              firebaseNotice = AuthService.getErrorMessage(updateErr);
            }
          }
        }
      }
    } on FirebaseAuthException catch (fbErr) {
      debugPrint('Firebase sendEmailVerification error: ${fbErr.code} - ${fbErr.message}');
      firebaseNotice = AuthService.getErrorMessage(fbErr);
    } catch (authErr) {
      debugPrint('Firebase sendEmailVerification note: $authErr');
    }

    // 2. Log verification request in Firestore for cloud delivery/audit
    try {
      await _firestoreInstance.collection('email_verifications').doc(cleanEmail).set({
        'email': cleanEmail,
        'code': code,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expiresAt),
        'status': 'pending',
      }, SetOptions(merge: true));

      // Also enqueue to 'mail' collection (Firebase Trigger Email extension compatible)
      await _firestoreInstance.collection('mail').add({
        'to': [cleanEmail],
        'message': {
          'subject': 'CivicConnect Verification Code: $code',
          'text': 'Your CivicConnect municipal email verification code is $code. Valid for 10 minutes.',
          'html': '''
<div style="font-family:Arial,sans-serif;padding:24px;border:1px solid #E0E0E0;border-radius:12px;max-width:540px;margin:auto;">
  <div style="border-bottom:3px solid #FF9933;padding-bottom:12px;margin-bottom:16px;">
    <h2 style="color:#000080;margin:0;">CivicConnect Municipal Portal</h2>
    <span style="font-size:12px;color:#138808;font-weight:bold;">Government of India Civic Grievance System</span>
  </div>
  <p style="font-size:15px;color:#333;">Namaste Citizen,</p>
  <p style="font-size:14px;color:#555;line-height:1.5;">Use the 6-digit verification code below to verify your email address on the CivicConnect citizen application:</p>
  <div style="background:#FFF8E1;border:1.5px dashed #FF9933;border-radius:10px;padding:18px;text-align:center;margin:24px 0;">
    <span style="font-size:34px;letter-spacing:8px;font-weight:900;color:#D84315;font-family:monospace;">$code</span>
  </div>
  <p style="font-size:13px;color:#777;">This code is valid for <strong>10 minutes</strong>. Never share your verification code with anyone.</p>
  <hr style="border:none;border-top:1px solid #EEE;margin:20px 0;"/>
  <p style="font-size:11px;color:#999;">Ministry of Housing and Urban Affairs • Digital India Civic Initiative</p>
</div>
''',
        },
      });
    } catch (fsErr) {
      debugPrint('Firestore email dispatch note: $fsErr');
    }

    debugPrint('CivicConnect Email Verification Code dispatched for $cleanEmail: $code');

    final successMsg = firebaseNotice ?? 'Verification email sent to $cleanEmail. Please check your inbox and spam folder.';

    return EmailCodeDispatchResult(
      success: true,
      message: successMsg,
      code: code,
      cooldownSeconds: 60,
    );
  }

  /// Checks whether citizen has clicked the email verification link in their email inbox.
  Future<bool> checkEmailVerifiedViaLink({String? uid}) async {
    try {
      final currentUser = _authInstance.currentUser;
      if (currentUser != null) {
        await currentUser.reload();
        final refreshedUser = _authInstance.currentUser;
        if (refreshedUser?.emailVerified == true) {
          await _profileService.updateEmailVerification(
            emailVerified: true,
            email: refreshedUser?.email,
            uid: uid ?? refreshedUser?.uid,
          );
          await clearSession();
          return true;
        }
      }
    } catch (e) {
      debugPrint('checkEmailVerifiedViaLink note: $e');
    }
    return false;
  }

  /// Verifies the entered 6-digit code against the active session.
  Future<EmailVerificationResult> verifyCode({
    required String email,
    required String code,
    String? uid,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanCode = code.trim().replaceAll(RegExp(r'\s+'), '');

    if (cleanCode.length != 6 || int.tryParse(cleanCode) == null) {
      return const EmailVerificationResult(
        isSuccess: false,
        message: 'Please enter the complete 6-digit numeric verification code.',
      );
    }

    // Restore session if null
    if (_currentSession == null) {
      await restoreSessionFromCache();
    }

    final session = _currentSession;
    if (session == null || session.email != cleanEmail) {
      return const EmailVerificationResult(
        isSuccess: false,
        message: 'No active verification session found. Please request a new code.',
      );
    }

    if (session.isExpired) {
      await clearSession();
      return const EmailVerificationResult(
        isSuccess: false,
        message: 'Verification code has expired. Please request a new code.',
        isExpired: true,
      );
    }

    if (session.remainingAttempts <= 0) {
      await clearSession();
      return const EmailVerificationResult(
        isSuccess: false,
        message: 'Maximum verification attempts exceeded. Please request a new code.',
        remainingAttempts: 0,
      );
    }

    if (session.code != cleanCode) {
      session.remainingAttempts -= 1;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_kSessionAttempts, session.remainingAttempts);
      } catch (_) {}

      return EmailVerificationResult(
        isSuccess: false,
        message: 'Incorrect verification code. ${session.remainingAttempts} attempts remaining.',
        remainingAttempts: session.remainingAttempts,
      );
    }

    // Code matches! Mark verified locally and in Firestore
    try {
      final targetUid = uid ?? _authInstance.currentUser?.uid;

      // Update CitizenProfile
      await _profileService.updateEmailVerification(
        emailVerified: true,
        email: cleanEmail,
        uid: targetUid,
      );

      // Update Firestore verification record
      try {
        await _firestoreInstance.collection('email_verifications').doc(cleanEmail).set({
          'status': 'verified',
          'verifiedAt': FieldValue.serverTimestamp(),
          'verifiedUid': targetUid,
        }, SetOptions(merge: true));
      } catch (_) {}

      // Refresh Firebase Auth user state if applicable
      try {
        await _authInstance.currentUser?.reload();
      } catch (_) {}

      await clearSession();

      return const EmailVerificationResult(
        isSuccess: true,
        message: 'Email verified successfully!',
      );
    } catch (e) {
      debugPrint('Email verification completion error: $e');
      return EmailVerificationResult(
        isSuccess: true,
        message: 'Email verified successfully! (Local record updated)',
      );
    }
  }

  /// Restores pending verification session from SharedPreferences cache.
  Future<EmailVerificationSession?> restoreSessionFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString(_kSessionEmail);
      final code = prefs.getString(_kSessionCode);
      final expiryStr = prefs.getString(_kSessionExpiry);
      final cooldownStr = prefs.getString(_kSessionCooldown);
      final attempts = prefs.getInt(_kSessionAttempts) ?? 5;

      if (email != null && code != null && expiryStr != null && cooldownStr != null) {
        final expiresAt = DateTime.tryParse(expiryStr) ?? DateTime.now();
        final cooldownUntil = DateTime.tryParse(cooldownStr) ?? DateTime.now();

        if (DateTime.now().isBefore(expiresAt)) {
          _currentSession = EmailVerificationSession(
            email: email,
            code: code,
            createdAt: expiresAt.subtract(const Duration(minutes: 10)),
            expiresAt: expiresAt,
            cooldownUntil: cooldownUntil,
            remainingAttempts: attempts,
          );
          _lastDispatchedCode = code;
          return _currentSession;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Clears active session and stored keys.
  Future<void> clearSession() async {
    _currentSession = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kSessionEmail);
      await prefs.remove(_kSessionCode);
      await prefs.remove(_kSessionExpiry);
      await prefs.remove(_kSessionCooldown);
      await prefs.remove(_kSessionAttempts);
    } catch (_) {}
  }
}
