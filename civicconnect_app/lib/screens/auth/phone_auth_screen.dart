import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../services/auth_rate_limiter.dart';
import '../../services/auth_service.dart';
import '../../services/citizen_profile_service.dart';
import '../../services/user_data_store.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_text_field.dart';
import '../../widgets/code_slots.dart';
import '../main_scaffold.dart';
import 'citizen_onboarding_screen.dart';

/// Screen managing Firebase Phone Authentication (SMS OTP) for Indian mobile numbers (+91).
/// Provides two sequential steps: Phone Number Entry and OTP Verification with resend cooldown.
class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({
    super.key,
    this.isLinking = false,
  });

  /// Whether this screen is being used to link a phone number to an existing authenticated session.
  final bool isLinking;

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phoneFormKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();

  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _authService = AuthService();

  // Screen Flow State: 0 = Enter Phone, 1 = Enter OTP
  int _currentStep = 0;
  CodeSlotsStatus _otpStatus = CodeSlotsStatus.idle;

  bool _isLoading = false;
  bool _isAuthCompleted = false;
  String? _errorMessage;
  String? _formattedPhoneNumber;
  String? _verificationId;
  int? _resendToken;

  // Resend Cooldown Timer
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;
  static const int _cooldownDuration = 30;

  @override
  void initState() {
    super.initState();
    _prefillSavedPhone();
  }

  Future<void> _prefillSavedPhone() async {
    final saved = await UserDataStore.getSavedLoginDetails();
    final raw = saved?.phoneNumber;
    if (mounted && raw != null && raw.isNotEmpty && _phoneController.text.isEmpty) {
      final digits = raw.replaceAll(RegExp(r'\D'), '');
      final local10 = digits.length > 10 ? digits.substring(digits.length - 10) : digits;
      _phoneController.text = local10;
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    setState(() {
      _cooldownSeconds = _cooldownDuration;
    });

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() {
          _cooldownSeconds = 0;
        });
      } else {
        setState(() {
          _cooldownSeconds--;
        });
      }
    });
  }

  /// Sends or resends SMS OTP to the entered Indian phone number via Firebase Phone Auth.
  Future<void> _sendOtp({bool isResend = false}) async {
    if (!isResend) {
      if (!_phoneFormKey.currentState!.validate()) return;
    }

    if (_isLoading) return;

    final rateStatus = await AuthRateLimiter.getStatus();
    if (rateStatus.isBlocked) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Too many failed login attempts. Please wait ${AuthRateLimiter.formatDuration(rateStatus.remainingLockout)} before trying again.';
        });
      }
      return;
    }

    final formatted = AuthService.formatIndianPhoneNumber(_phoneController.text);
    if (formatted == null) {
      setState(() {
        _errorMessage = 'Please enter a valid 10-digit Indian mobile number starting with 6, 7, 8, or 9.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _formattedPhoneNumber = formatted;
    });

    await UserDataStore.saveLoginDetails(
      uid: '',
      phoneNumber: formatted,
      authMethod: 'phone_otp',
    );

    try {
      await _authService.verifyPhoneNumber(
        phoneNumber: formatted,
        resendToken: isResend ? _resendToken : null,
        timeout: const Duration(seconds: 30),
        onVerificationCompleted: (PhoneAuthCredential credential) async {
          // Instant verification via Android Play Integrity / SMS retriever
          debugPrint('FCM Instant phone verification completed automatically.');
          if (!mounted || _isAuthCompleted || _isLoading) return;
          setState(() {
            _isLoading = true;
            _errorMessage = null;
          });
          try {
            if (widget.isLinking) {
              await _authService.currentUser
                  ?.linkWithCredential(credential)
                  .timeout(const Duration(seconds: 15));
              _isAuthCompleted = true;
              if (mounted) {
                Navigator.of(context).pop();
              }
            } else {
              await FirebaseAuth.instance
                  .signInWithCredential(credential)
                  .timeout(const Duration(seconds: 15));
              _isAuthCompleted = true;
              await _navigateToAppropriateScreen();
            }
          } catch (e) {
            if (mounted) {
              setState(() {
                _isLoading = false;
                _errorMessage = AuthService.getErrorMessage(e, isPhoneAuth: true);
              });
            }
          }
        },
        onVerificationFailed: (FirebaseAuthException e) {
          debugPrint('FCM phone verification failed: ${e.code} - ${e.message}');
          if (mounted) {
            setState(() {
              _isLoading = false;
              _errorMessage = '${AuthService.getErrorMessage(e, isPhoneAuth: true)} [${e.code}]';
            });
          }
        },
        onCodeSent: (String verificationId, int? resendToken) {
          debugPrint('FCM OTP Code sent successfully. VerificationId: $verificationId');
          if (mounted) {
            setState(() {
              _verificationId = verificationId;
              _resendToken = resendToken;
              _isLoading = false;
              _currentStep = 1;
              _otpStatus = CodeSlotsStatus.idle;
              _errorMessage = null;
            });
            _startCooldownTimer();
          }
        },
        onCodeAutoRetrievalTimeout: (String verificationId) {
          debugPrint('FCM Code auto-retrieval timeout.');
          if (mounted) {
            setState(() {
              _verificationId = verificationId;
            });
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = AuthService.getErrorMessage(e, isPhoneAuth: true);
        });
      }
    }
  }

  /// Verifies the entered 6-digit OTP code against Firebase Authentication.
  Future<void> _verifyOtp([String? submittedCode]) async {
    if (_isLoading || _isAuthCompleted) return;

    final rateStatus = await AuthRateLimiter.getStatus();
    if (rateStatus.isBlocked) {
      if (mounted) {
        setState(() {
          _otpStatus = CodeSlotsStatus.error;
          _errorMessage =
              'Login temporarily locked for ${AuthRateLimiter.formatDuration(rateStatus.remainingLockout)} due to repeated failed attempts.';
        });
      }
      return;
    }

    if (_verificationId == null) {
      setState(() {
        _otpStatus = CodeSlotsStatus.error;
        _errorMessage = 'Verification session expired. Please request a new OTP.';
      });
      return;
    }

    final code = (submittedCode ?? _otpController.text).trim();
    if (code.length != 6) {
      setState(() {
        _otpStatus = CodeSlotsStatus.error;
        _errorMessage = 'Please enter the full 6-digit OTP received via SMS.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (widget.isLinking) {
        await _authService
            .linkPhoneCredential(
              verificationId: _verificationId!,
              smsCode: code,
            )
            .timeout(const Duration(seconds: 15));
        _isAuthCompleted = true;
        if (mounted) {
          setState(() => _otpStatus = CodeSlotsStatus.success);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Mobile number linked successfully!'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.of(context).pop();
        }
      } else {
        await _authService
            .signInWithPhoneCredential(
              verificationId: _verificationId!,
              smsCode: code,
            )
            .timeout(const Duration(seconds: 15));
        _isAuthCompleted = true;
        await AuthRateLimiter.recordSuccess();
        if (mounted) {
          setState(() => _otpStatus = CodeSlotsStatus.success);
        }
        await _navigateToAppropriateScreen();
      }
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _otpStatus = CodeSlotsStatus.error;
          _errorMessage = 'Verification timed out. Please check your network and tap Verify again.';
        });
      }
    } catch (e) {
      final fail = await AuthRateLimiter.recordFailure();
      if (mounted) {
        setState(() {
          _otpStatus = CodeSlotsStatus.error;
          _errorMessage = fail.isBlocked
              ? '${AuthService.getErrorMessage(e, isPhoneAuth: true)} Locked for ${AuthRateLimiter.formatDuration(fail.remainingLockout)}.'
              : '${AuthService.getErrorMessage(e, isPhoneAuth: true)} (${fail.attemptsLeft} attempt(s) remaining)';
        });
      }
    } finally {
      if (mounted && !_isAuthCompleted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _navigateToAppropriateScreen() async {
    final user = FirebaseAuth.instance.currentUser;
    final profileService = CitizenProfileService();
    bool isCompleted = false;
    if (user != null) {
      // Fast-path: check local cache first, with strict 2.5s cap on remote Firestore read
      try {
        isCompleted = await profileService
            .isProfileCompletedFast(uid: user.uid)
            .timeout(const Duration(milliseconds: 2500), onTimeout: () => false);
      } catch (_) {}
    }

    if (!mounted) return;
    if (isCompleted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainScaffold()),
        (route) => false,
      );
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => CitizenOnboardingScreen(
            initialPhoneNumber: _formattedPhoneNumber ?? user?.phoneNumber,
          ),
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isLinking ? 'Link Mobile Number' : 'Phone Sign In'),
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.pagePadding,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: _currentStep == 0 ? _buildPhoneInputStep() : _buildOtpVerificationStep(),
            ),
          ),
        ),
      ),
    );
  }

  /// Step 1: Mobile Phone Number Input with +91 Country Code Badge.
  Widget _buildPhoneInputStep() {
    return Form(
      key: _phoneFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              ),
              child: const Icon(
                Icons.phone_android_rounded,
                size: 38,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            widget.isLinking ? 'Link Your Mobile Number' : 'Sign in with Mobile',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            widget.isLinking
                ? 'Link your mobile number to receive grievance status alerts via SMS.'
                : 'Enter your 10-digit Indian mobile number to receive a secure OTP.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Error Banner
          if (_errorMessage != null) ...[
            _buildErrorBanner(_errorMessage!),
            const SizedBox(height: AppSpacing.md),
          ],

          // Phone Number Input with +91 Country Prefix
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                margin: const EdgeInsets.only(top: 24),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: const [
                    Text(
                      '🇮🇳 +91',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: CivicTextField(
                  controller: _phoneController,
                  label: 'Mobile Number',
                  hint: '9876543210',
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your mobile number';
                    }
                    if (AuthService.formatIndianPhoneNumber(value) == null) {
                      return 'Enter a valid 10-digit mobile number';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.sms_outlined, size: 15, color: AppColors.primaryDark),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'SMS Policy (Phone Sign-In Only): Standard carrier SMS rates may apply. Your mobile number is used strictly for 6-digit OTP verification and grievance status alerts.',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.3),
                  ),
                ),
              ],
            ),
          ),

          const Text(
            'We will send a 6-digit verification code via SMS. Standard carrier SMS rates may apply.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          CivicButton(
            label: 'Get OTP',
            icon: Icons.send_rounded,
            isLoading: _isLoading,
            onPressed: () => _sendOtp(isResend: false),
          ),
        ],
      ),
    );
  }

  /// Step 2: 6-Digit OTP Verification with Resend Countdown.
  Widget _buildOtpVerificationStep() {
    return Form(
      key: _otpFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              ),
              child: const Icon(
                Icons.mark_chat_unread_rounded,
                size: 38,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Verify OTP Code',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              children: [
                const TextSpan(text: 'Enter the 6-digit code sent to '),
                TextSpan(
                  text: _formattedPhoneNumber ?? 'your phone',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tip: If the SMS is not in your main inbox, check Messages → Spam & blocked and mark as "Not spam".',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Center(
            child: TextButton.icon(
              onPressed: _isLoading
                  ? null
                  : () {
                      setState(() {
                        _currentStep = 0;
                        _errorMessage = null;
                        _otpController.clear();
                      });
                    },
              icon: const Icon(Icons.edit_rounded, size: 14),
              label: const Text('Change Number', style: TextStyle(fontSize: 12)),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Error Banner
          if (_errorMessage != null) ...[
            _buildErrorBanner(_errorMessage!),
            const SizedBox(height: AppSpacing.md),
          ],

          // CodeSlots OTP Input (React Bits UI)
          CodeSlots(
            length: 6,
            status: _otpStatus,
            disabled: _isLoading,
            autoFocus: true,
            accentColor: AppColors.primary,
            inkColor: AppColors.primaryDark,
            slotColor: AppColors.primaryContainer,
            digitColor: Colors.white,
            dangerColor: AppColors.error,
            slotSize: 44,
            gap: 8,
            radius: 12,
            onChange: (code) {
              _otpController.text = code;
              if (_otpStatus != CodeSlotsStatus.idle || _errorMessage != null) {
                setState(() {
                  _otpStatus = CodeSlotsStatus.idle;
                  _errorMessage = null;
                });
              }
            },
            onComplete: (code) {
              _otpController.text = code;
              _verifyOtp(code);
            },
          ),
          const SizedBox(height: AppSpacing.md),

          // Resend OTP Cooldown Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (_cooldownSeconds > 0)
                Text(
                  'Resend code in ${_formatTimer(_cooldownSeconds)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                )
              else
                const Text(
                  "Didn't receive code?",
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              TextButton(
                onPressed: (_cooldownSeconds == 0 && !_isLoading)
                    ? () => _sendOtp(isResend: true)
                    : null,
                child: Text(
                  'Resend OTP',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _cooldownSeconds == 0 && !_isLoading
                        ? AppColors.primary
                        : AppColors.textDisabled,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          CivicButton(
            label: widget.isLinking ? 'Verify & Link Mobile' : 'Verify & Sign In',
            icon: Icons.check_circle_outline_rounded,
            isLoading: _isLoading,
            onPressed: _verifyOtp,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: AppColors.error),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 20, color: AppColors.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimer(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
