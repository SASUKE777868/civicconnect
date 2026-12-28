import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification_service.dart';
import 'user_data_store.dart';

/// Service managing all Firebase Authentication interactions for CivicConnect.
/// Adheres strictly to security requirements: no credential logging, no local password storage.
/// Built with defensive null-checks so tests and offline state do not crash before Firebase initialization.
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService({FirebaseAuth? auth}) {
    if (auth != null) {
      _instance._customAuth = auth;
    }
    return _instance;
  }
  AuthService._internal();

  FirebaseAuth? _customAuth;

  FirebaseAuth get _auth {
    if (_customAuth != null) return _customAuth!;
    return FirebaseAuth.instance;
  }

  /// Whether a Firebase App is initialized on the current platform.
  bool get isFirebaseInitialized {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Stream of authentication state changes.
  Stream<User?> get authStateChanges {
    try {
      if (isFirebaseInitialized || _customAuth != null) {
        return _auth.authStateChanges();
      }
    } catch (_) {}
    return const Stream.empty();
  }

  /// Currently authenticated user, or null if unauthenticated.
  User? get currentUser {
    try {
      if (isFirebaseInitialized || _customAuth != null) {
        return _auth.currentUser;
      }
    } catch (_) {}
    return null;
  }

  static const String _kSessionUidKey = 'cc_persisted_session_uid';

  /// Records a lightweight local marker indicating this device has an active
  /// signed-in citizen session (cleared only on explicit signOut), and persists
  /// safe login details (phone, email, name, auth method) for continuity.
  Future<void> markSessionActive(User user, {String? authMethod}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSessionUidKey, user.uid);
      final inferredMethod = authMethod ??
          ((user.phoneNumber != null && user.phoneNumber!.isNotEmpty) ? 'phone_otp' : 'email');
      await UserDataStore.saveLoginDetails(
        uid: user.uid,
        phoneNumber: user.phoneNumber,
        email: user.email,
        displayName: user.displayName,
        authMethod: inferredMethod,
      );
    } catch (_) {}
  }

  /// Returns whether this device previously signed in and has not signed out.
  Future<bool> hasPersistedSessionMarker() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final uid = prefs.getString(_kSessionUidKey);
      return uid != null && uid.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _clearSessionMarker() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kSessionUidKey);
    } catch (_) {}
  }

  /// Whether a user is currently signed in.
  bool get isAuthenticated => currentUser != null;

  /// Register a new citizen account with Email, Password, and Display Name.
  Future<UserCredential> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    if (displayName.trim().isNotEmpty && credential.user != null) {
      await credential.user!.updateDisplayName(displayName.trim());
      await credential.user!.reload();
    }
    if (credential.user != null) {
      await markSessionActive(credential.user!);
    }

    return credential;
  }

  /// Sign in an existing citizen using Email and Password.
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (credential.user != null) {
      await markSessionActive(credential.user!);
    }
    return credential;
  }

  /// Send a real password-reset email to the provided address.
  Future<void> sendPasswordResetEmail({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Send an email verification link to the current citizen user.
  Future<void> sendEmailVerification() async {
    final user = currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  /// Refresh user profile and verification status from Firebase Authentication.
  Future<User?> reloadUser() async {
    final user = currentUser;
    if (user != null) {
      await user.reload();
      return currentUser;
    }
    return null;
  }

  /// Sign out the current user session and clear authenticated state.
  Future<void> signOut() async {
    final uid = currentUser?.uid;
    if (uid != null) {
      try {
        await NotificationService.instance
            .cleanupToken(uid)
            .timeout(const Duration(seconds: 2));
      } catch (_) {}
    }
    try {
      await _clearSessionMarker();
    } catch (_) {}
    if (isFirebaseInitialized || _customAuth != null) {
      try {
        await _auth.signOut().timeout(const Duration(seconds: 3));
      } catch (_) {}
    }
  }

  /// Format and validate Indian mobile phone number (+91).
  /// Strips whitespace, hyphens, and leading 0s. Accepts 10 digits starting with 6, 7, 8, or 9.
  /// Returns formatted E.164 string: +91XXXXXXXXXX, or null if invalid.
  static String? formatIndianPhoneNumber(String raw) {
    String cleaned = raw.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.startsWith('+91')) {
      cleaned = cleaned.substring(3);
    } else if (cleaned.startsWith('91') && cleaned.length == 12) {
      cleaned = cleaned.substring(2);
    } else if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }
    // Indian mobile numbers are 10 digits starting with 6-9 (plus Firebase test number 1111111111)
    final mobileRegex = RegExp(r'^([6-9]\d{9}|1111111111)$');
    if (!mobileRegex.hasMatch(cleaned)) {
      return null;
    }
    return '+91$cleaned';
  }

  /// Request SMS OTP delivery via Firebase Phone Authentication.
  /// Official FlutterFire verifyPhoneNumber integration.
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(PhoneAuthCredential credential) onVerificationCompleted,
    required void Function(FirebaseAuthException exception) onVerificationFailed,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String verificationId) onCodeAutoRetrievalTimeout,
    int? resendToken,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: onVerificationCompleted,
      verificationFailed: onVerificationFailed,
      codeSent: onCodeSent,
      codeAutoRetrievalTimeout: onCodeAutoRetrievalTimeout,
      forceResendingToken: resendToken,
      timeout: timeout,
    );
  }

  /// Sign in using the received SMS OTP code and verification ID.
  Future<UserCredential> signInWithPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode.trim(),
    );
    final result = await _auth.signInWithCredential(credential);
    if (result.user != null) {
      await markSessionActive(result.user!);
    }
    return result;
  }

  /// Link phone number to current authenticated citizen session.
  /// Preserves existing citizenUid, historical complaints, and notification tokens.
  Future<UserCredential> linkPhoneCredential({
    required String verificationId,
    required String smsCode,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No active citizen session found to link.',
      );
    }
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode.trim(),
    );
    return await user.linkWithCredential(credential);
  }

  /// Maps Firebase Authentication error codes to clear, citizen-friendly explanations.
  /// Never exposes raw stack traces or internal implementation details.
  static String getErrorMessage(dynamic error, {bool isPhoneAuth = false}) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'The email address format is not valid. Please enter a valid email.';
        case 'user-disabled':
          return 'This citizen account has been disabled. Please contact municipal support.';
        case 'user-not-found':
          return 'No citizen account found with this email address. Please register first.';
        case 'wrong-password':
          return 'Incorrect password. Please verify and try again.';
        case 'invalid-credential':
          return 'Invalid email or password. Please verify your credentials and try again.';
        case 'email-already-in-use':
          return 'An account is already registered with this email. Please sign in or reset your password.';
        case 'operation-not-allowed':
          return isPhoneAuth
              ? 'Phone SMS is restricted: Please enable India (+91) in Firebase Console > Authentication > Settings > SMS Region Policy, or add your number under "Phone numbers for testing".'
              : 'Email/Password registration is not enabled yet in Firebase Console. Please enable Email/Password under Authentication > Sign-in method.';
        case 'weak-password':
          return 'The password is too weak. Please use at least 6 characters including letters and numbers.';
        case 'too-many-requests':
          return 'Too many unsuccessful attempts. Access has been temporarily blocked for security. Please try again later.';
        case 'network-request-failed':
          return 'Network connection unavailable. Please check your internet connection.';
        case 'requires-recent-login':
          return 'For security, please sign in again before performing this action.';
        case 'invalid-phone-number':
          return 'The phone number format is invalid. For India, please enter a valid 10-digit mobile number.';
        case 'missing-phone-number':
          return 'Please enter a valid phone number.';
        case 'quota-exceeded':
          return 'SMS quota has been exceeded for this project. Please contact municipal support or try again later.';
        case 'captcha-check-failed':
          return 'reCAPTCHA or device verification failed. Please try again.';
        case 'app-not-authorized':
          return 'App verification failed (Play Integrity). Ensure Android SHA-1 fingerprint & SHA-256 for Debug and Release are registered in Firebase Console.';
        case 'invalid-verification-code':
          return 'Invalid OTP entered. Please check the 6-digit code sent to your phone and try again.';
        case 'invalid-verification-id':
          return 'The OTP session has expired or is invalid. Please request a new OTP.';
        case 'session-expired':
          return 'The OTP verification session has expired. Please request a new OTP.';
        case 'credential-already-in-use':
          return 'This phone number is already linked to another citizen account.';
        case 'provider-already-linked':
          return 'This citizen account is already linked to a phone number.';
        default:
          if (error.message != null && error.message!.contains('BILLING_NOT_ENABLED')) {
            return 'Firebase requires Cloud Billing (Blaze Plan) to send real carrier SMS. To test without billing, add your mobile number under Firebase Console > Authentication > Phone numbers for testing.';
          }
          return error.message ?? 'An authentication error occurred. Please try again.';
      }
    }
    return 'An unexpected error occurred. Please check your connection and try again.';
  }
}
