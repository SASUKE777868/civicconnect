import 'dart:async';
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../services/auth_service.dart';
import '../../services/citizen_profile_service.dart';
import '../../services/email_verification_service.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';
import '../main_scaffold.dart';
import 'citizen_onboarding_screen.dart';
import 'welcome_auth_screen.dart';

/// Screen allowing citizens to verify their email address via the official Firebase verification email link
/// or by entering a 6-digit municipal verification code.
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({
    super.key,
    required this.email,
    this.isNewRegistration = false,
    this.onVerified,
  });

  final String email;
  final bool isNewRegistration;
  final VoidCallback? onVerified;

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final _codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _verificationService = EmailVerificationService.instance;

  late String _currentEmail;
  bool _isVerifying = false;
  bool _isSending = false;
  bool _isCheckingLink = false;
  String? _errorMessage;
  String? _successMessage;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  Timer? _linkPollingTimer;

  @override
  void initState() {
    super.initState();
    _currentEmail = widget.email.trim();
    // Dispatch official verification email and start polling
    _initiateVerification();
    _startLinkPolling();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _cooldownTimer?.cancel();
    _linkPollingTimer?.cancel();
    super.dispose();
  }

  void _startLinkPolling() {
    _linkPollingTimer?.cancel();
    // Silently check every 4 seconds whether the citizen has clicked the email verification link
    _linkPollingTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _checkLinkStatusSilently();
    });
  }

  Future<void> _checkLinkStatusSilently() async {
    final verified = await _verificationService.checkEmailVerifiedViaLink();
    if (verified && mounted) {
      _linkPollingTimer?.cancel();
      widget.onVerified?.call();
      _showSuccessDialog();
    }
  }

  Future<void> _checkLinkStatusManually() async {
    setState(() {
      _isCheckingLink = true;
      _errorMessage = null;
    });

    final verified = await _verificationService.checkEmailVerifiedViaLink();

    if (!mounted) return;

    setState(() => _isCheckingLink = false);

    if (verified) {
      _linkPollingTimer?.cancel();
      widget.onVerified?.call();
      _showSuccessDialog();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Verification pending for $_currentEmail. Please open the email sent to you, check your Spam / Junk folder, and click the verification link.',
          ),
          backgroundColor: AppColors.accent,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_cooldownSeconds > 1) {
          _cooldownSeconds -= 1;
        } else {
          _cooldownSeconds = 0;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _initiateVerification({bool isResend = false}) async {
    setState(() {
      _isSending = true;
      _errorMessage = null;
      _successMessage = null;
    });

    final result = await _verificationService.sendVerificationCode(
      _currentEmail,
      isResend: isResend,
    );

    if (!mounted) return;

    setState(() {
      _isSending = false;
      if (result.alreadyVerified) {
        widget.onVerified?.call();
        _showSuccessDialog();
        return;
      }

      if (result.success) {
        _successMessage = 'Verification email dispatched to $_currentEmail';
        _startCooldown(result.cooldownSeconds > 0 ? result.cooldownSeconds : 60);
      } else {
        _errorMessage = result.message;
        if (result.cooldownSeconds > 0) {
          _startCooldown(result.cooldownSeconds);
        }
      }
    });
  }

  Future<void> _handleVerifyCode() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    final enteredCode = _codeController.text.trim();
    final result = await _verificationService.verifyCode(
      email: _currentEmail,
      code: enteredCode,
    );

    if (!mounted) return;

    setState(() => _isVerifying = false);

    if (result.isSuccess) {
      _linkPollingTimer?.cancel();
      widget.onVerified?.call();
      _showSuccessDialog();
    } else {
      setState(() {
        _errorMessage = result.message;
      });
    }
  }

  void _showSuccessDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.all(AppSpacing.lg),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFFE8F5E9),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.verified_rounded, color: AppColors.success, size: 36),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Email Verified!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your email ($_currentEmail) has been successfully verified. You will receive official municipal grievance tracking updates.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  if (widget.isNewRegistration) {
                    final user = AuthService().currentUser;
                    bool completed = false;
                    if (user != null) {
                      try {
                        completed = await CitizenProfileService()
                            .isProfileCompletedFast(uid: user.uid);
                      } catch (_) {}
                    }
                    if (!mounted) return;
                    if (completed) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const MainScaffold()),
                        (route) => false,
                      );
                    } else {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => CitizenOnboardingScreen(
                            initialPhoneNumber: user?.phoneNumber,
                          ),
                        ),
                        (route) => false,
                      );
                    }
                  } else {
                    Navigator.of(context).pop(true);
                  }
                },
                child: const Text('Continue to App', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _promptChangeEmail() {
    final editController = TextEditingController(text: _currentEmail);
    showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Verification Email'),
        content: TextField(
          controller: editController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email Address',
            hintText: 'citizen@example.com',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final newEmail = editController.text.trim();
              if (newEmail.contains('@') && newEmail.contains('.')) {
                Navigator.of(ctx).pop(newEmail);
              }
            },
            child: const Text('Update & Send'),
          ),
        ],
      ),
    ).then((newEmail) {
      if (newEmail != null && newEmail.isNotEmpty && newEmail != _currentEmail) {
        setState(() {
          _currentEmail = newEmail;
          _codeController.clear();
        });
        _initiateVerification(isResend: false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.isNewRegistration,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        appBar: AppBar(
          title: const Text('Email Verification'),
          automaticallyImplyLeading: !widget.isNewRegistration,
          leading: widget.isNewRegistration
              ? null
              : IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).pop(false),
                ),
          actions: [
            if (widget.isNewRegistration)
              TextButton.icon(
                onPressed: () async {
                  await AuthService().signOut();
                  if (!mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const WelcomeAuthScreen()),
                    (route) => false,
                  );
                },
                icon: const Icon(Icons.logout_rounded, size: 16, color: AppColors.primary),
                label: const Text(
                  'Sign Out',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppSpacing.pagePadding,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand Icon
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF9933), Color(0xFF138808)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF9933).withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.mark_email_read_rounded,
                            size: 38,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    const Text(
                      'Verify Your Email Address',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),

                    const Text(
                      'A verification email has been dispatched to your registered email address:',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Active Recipient Email Pill
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.email_outlined, size: 16, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _currentEmail,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _promptChangeEmail,
                              borderRadius: BorderRadius.circular(12),
                              child: const Padding(
                                padding: EdgeInsets.all(2.0),
                                child: Icon(Icons.edit_outlined, size: 16, color: AppColors.accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Official Delivery Guidance Box
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.mark_email_unread_rounded, size: 18, color: Color(0xFF15803D)),
                              SizedBox(width: 8),
                              Text(
                                'Check Your Email Inbox',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: Color(0xFF166534),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '• Sender: noreply@civiccoonect.firebaseapp.com',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
                          ),
                          const SizedBox(height: 4),
                          const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.warning_amber_rounded, size: 14, color: Color(0xFFD97706)),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Important: Check your Spam, Junk, or Promotions folder if not in primary inbox.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFFB45309),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Success Feedback Banner
                    if (_successMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                          border: Border.all(color: AppColors.success),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_outline_rounded,
                                size: 20, color: AppColors.success),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                _successMessage!,
                                style: const TextStyle(fontSize: 12, color: AppColors.success),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Error Feedback Banner
                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: AppColors.errorContainer,
                          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, size: 20, color: AppColors.error),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Method 1: Check Email Link (Recommended)
                    CivicCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.touch_app_rounded, size: 16, color: AppColors.primary),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Method 1: Click Link in Email',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Click the verification link inside your email, then tap the button below to complete verification:',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          CivicButton(
                            label: 'I\'ve Clicked the Verification Link',
                            icon: Icons.check_circle_outline_rounded,
                            isLoading: _isCheckingLink,
                            onPressed: _checkLinkStatusManually,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Divider: OR
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'OR ENTER 6-DIGIT CODE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textMuted,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Method 2: Enter 6-Digit Code
                    CivicCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.pin_outlined, size: 16, color: AppColors.primary),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Method 2: 6-Digit Verification Code',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          TextFormField(
                            controller: _codeController,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 12,
                              color: AppColors.textPrimary,
                              fontFamily: 'monospace',
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: '------',
                              hintStyle: TextStyle(
                                fontSize: 24,
                                letterSpacing: 12,
                                color: AppColors.textMuted.withValues(alpha: 0.4),
                              ),
                              contentPadding: const EdgeInsets.symmetric(vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                                borderSide: const BorderSide(color: AppColors.border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                                borderSide: const BorderSide(color: AppColors.primary, width: 2),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Please enter the 6-digit verification code';
                              }
                              if (val.trim().length != 6) {
                                return 'Code must be exactly 6 digits';
                              }
                              if (int.tryParse(val.trim()) == null) {
                                return 'Code must contain numbers only';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          // Resend Cooldown Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _cooldownSeconds > 0
                                    ? 'Resend in ${_cooldownSeconds}s'
                                    : 'Didn\'t get the email?',
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                              ),
                              TextButton(
                                onPressed: (_cooldownSeconds > 0 || _isSending)
                                    ? null
                                    : () => _initiateVerification(isResend: true),
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: _isSending
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Text(
                                        'Resend Email',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          CivicButton(
                            label: 'Verify 6-Digit Code',
                            variant: CivicButtonVariant.outline,
                            isLoading: _isVerifying,
                            onPressed: _handleVerifyCode,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Security & Privacy Notice
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shield_outlined, size: 14, color: AppColors.textMuted),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Secured with Municipal Grievance Verification Protocol',
                            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}
