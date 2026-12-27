import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../services/auth_service.dart';
import '../../services/citizen_profile_service.dart';
import '../main_scaffold.dart';
import 'citizen_onboarding_screen.dart';
import 'email_verification_screen.dart';
import 'welcome_auth_screen.dart';

/// Root gatekeeper widget that routes users based on their persisted Firebase Authentication state.
/// Stateful so auth stream subscriptions and profile checks are never recreated on rebuilds,
/// keeping citizens seamlessly logged in across app restarts on the same device.
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final AuthService _authService = AuthService();
  final CitizenProfileService _profileService = CitizenProfileService();

  StreamSubscription<User?>? _authSub;
  User? _user;
  bool _isRestoringSession = true;
  bool _isCheckingProfile = false;
  bool _isProfileCompleted = false;
  bool _needsEmailVerification = false;
  String? _checkedProfileUid;

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  Future<void> _initSession() async {
    // 1. Check synchronous currentUser immediately (already restored by Firebase native SDK)
    final initialUser = _authService.currentUser;
    if (initialUser != null) {
      await _authService.markSessionActive(initialUser);
      if (mounted) {
        setState(() {
          _user = initialUser;
          _isRestoringSession = false;
        });
      }
      await _resolveProfileForUser(initialUser);
    } else if (_authService.isFirebaseInitialized) {
      // 2. If Firebase is initialized and device had a previous session, give Firebase Auth
      // a short grace window to hydrate the persisted credential from Android Keystore.
      final hadSession = await _authService.hasPersistedSessionMarker();
      if (hadSession) {
        try {
          final restored = await _authService.authStateChanges
              .where((u) => u != null)
              .first
              .timeout(const Duration(milliseconds: 900));
          if (restored != null && mounted) {
            await _authService.markSessionActive(restored);
            setState(() {
              _user = restored;
              _isRestoringSession = false;
            });
            await _resolveProfileForUser(restored);
          }
        } catch (_) {
          // Timeout or no persisted credential; fall through to unauthenticated state
        }
      }
    }

    if (mounted && _isRestoringSession) {
      setState(() {
        _isRestoringSession = false;
      });
    }

    // 3. Subscribe once to live auth state changes (sign-in / sign-out)
    _authSub = _authService.authStateChanges.listen((user) async {
      if (!mounted) return;
      if (user != null) {
        await _authService.markSessionActive(user);
        if (!mounted) return;
        setState(() {
          _user = user;
          _isRestoringSession = false;
        });
        await _resolveProfileForUser(user);
      } else {
        setState(() {
          _user = null;
          _checkedProfileUid = null;
          _isProfileCompleted = false;
          _isCheckingProfile = false;
          _isRestoringSession = false;
        });
      }
    });
  }

  Future<void> _resolveProfileForUser(User user) async {
    if (_checkedProfileUid == user.uid && !_isCheckingProfile) return;
    if (mounted) {
      setState(() {
        _isCheckingProfile = true;
      });
    }
    bool completed = false;
    bool needsEmailVerification = false;
    try {
      completed = await _profileService.isProfileCompletedFast(uid: user.uid);
      final isEmailAccount = (user.email != null && user.email!.isNotEmpty) &&
          (user.phoneNumber == null || user.phoneNumber!.isEmpty);
      if (isEmailAccount && !user.emailVerified) {
        final profile = await _profileService
            .getProfile(uid: user.uid)
            .timeout(const Duration(milliseconds: 2500), onTimeout: () => null);
        if (profile?.emailVerified != true) {
          needsEmailVerification = true;
        }
      }
    } catch (_) {
      completed = false;
    }
    if (!mounted) return;
    setState(() {
      _checkedProfileUid = user.uid;
      _isProfileCompleted = completed;
      _needsEmailVerification = needsEmailVerification;
      _isCheckingProfile = false;
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isRestoringSession) {
      return const _AuthLoadingSplashScreen();
    }

    final user = _user;
    if (user == null) {
      return const WelcomeAuthScreen();
    }

    if (_isCheckingProfile && _checkedProfileUid != user.uid) {
      return const _AuthLoadingSplashScreen();
    }

    if (_needsEmailVerification && user.email != null && user.email!.isNotEmpty) {
      return EmailVerificationScreen(
        email: user.email!,
        isNewRegistration: true,
      );
    }

    if (_isProfileCompleted) {
      return const MainScaffold();
    }

    return CitizenOnboardingScreen(
      initialPhoneNumber: user.phoneNumber,
      profileService: _profileService,
    );
  }
}

/// Clean branded splash screen displayed while resolving initial session persistence.
class _AuthLoadingSplashScreen extends StatelessWidget {
  const _AuthLoadingSplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.chakraNavy.withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  'assets/images/app_logo.png',
                  width: 88,
                  height: 88,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'CivicConnect',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Securing your citizen session...',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
