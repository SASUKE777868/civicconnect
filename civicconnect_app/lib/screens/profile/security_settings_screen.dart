import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../services/auth_service.dart';
import '../../services/security_service.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';

/// Screen allowing citizens to manage application security settings,
/// configure the 4-digit App Lock PIN, view active security defenses,
/// and purge sensitive cached session data.
class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({
    super.key,
    this.securityService,
    this.authService,
  });

  final SecurityService? securityService;
  final AuthService? authService;

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  SecurityService get _sec => widget.securityService ?? SecurityService.instance;
  AuthService get _auth => widget.authService ?? AuthService();

  bool _isAppLockEnabled = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final enabled = await _sec.isAppLockEnabled();
    if (mounted) {
      setState(() {
        _isAppLockEnabled = enabled;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleToggleAppLock(bool value) async {
    if (value) {
      _showSetPinDialog();
    } else {
      _showDisablePinDialog();
    }
  }

  void _showSetPinDialog() {
    final pinController = TextEditingController();
    final confirmController = TextEditingController();
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Row(
              children: const [
                Icon(Icons.lock_outline_rounded, color: AppColors.primary),
                SizedBox(width: 8),
                Text('Set 4-Digit PIN', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose a 4-digit security PIN to lock access to your CivicConnect reports and profile.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: pinController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    labelText: 'Enter 4-Digit PIN',
                    prefixIcon: Icon(Icons.pin_rounded),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: confirmController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    labelText: 'Confirm 4-Digit PIN',
                    prefixIcon: Icon(Icons.lock_clock_rounded),
                    counterText: '',
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final pin = pinController.text.trim();
                  final confirm = confirmController.text.trim();
                  if (pin.length != 4 || int.tryParse(pin) == null) {
                    setDialogState(() => errorMessage = 'PIN must be exactly 4 digits');
                    return;
                  }
                  if (pin != confirm) {
                    setDialogState(() => errorMessage = 'PINs do not match');
                    return;
                  }

                  final success = await _sec.setAppLockPin(pin);
                  if (!mounted) return;
                  if (dialogCtx.mounted) {
                    Navigator.of(dialogCtx).pop();
                  }
                  if (success) {
                    await _loadStatus();
                    if (!mounted) return;
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(
                        content: Text('App Lock PIN enabled successfully!'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                },
                child: const Text('Enable PIN'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDisablePinDialog() {
    final pinController = TextEditingController();
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Verify PIN to Disable'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter your current 4-digit PIN to turn off App Lock protection.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: pinController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    labelText: 'Current 4-Digit PIN',
                    prefixIcon: Icon(Icons.lock_open_rounded),
                    counterText: '',
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                onPressed: () async {
                  final isValid = await _sec.verifyAppLockPin(pinController.text.trim());
                  if (!isValid) {
                    setDialogState(() => errorMessage = 'Incorrect PIN. Try again.');
                    return;
                  }

                  await _sec.disableAppLock();
                  if (!mounted) return;
                  if (dialogCtx.mounted) {
                    Navigator.of(dialogCtx).pop();
                  }
                  await _loadStatus();
                  if (!mounted) return;
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(
                      content: Text('App Lock PIN has been disabled.'),
                      backgroundColor: AppColors.warning,
                    ),
                  );
                },
                child: const Text('Turn Off'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _handlePurgeCache() async {
    await _sec.purgeSensitiveCache();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Temporary cache and sensitive session storage purged.'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final maskedPhone = _sec.maskPhoneNumber(user?.phoneNumber);
    final maskedEmail = _sec.maskEmail(user?.email);
    final defenses = _sec.getSecurityAuditDefenses();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Security & Privacy'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: AppSpacing.pagePadding,
              children: [
                // Top Header Shield
                CivicCard(
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.successContainer,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                        ),
                        child: const Icon(
                          Icons.verified_user_rounded,
                          color: AppColors.success,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'GovShield™ Protection',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Active multi-layer defense securing your identity, location, and civic grievances.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // App Lock Settings Card
                const Text(
                  'Access Protection',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                CivicCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        title: const Text(
                          'App Lock PIN (4-Digit)',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          _isAppLockEnabled
                              ? 'Enabled • PIN required to access sensitive reports'
                              : 'Disabled • Tap to configure security PIN',
                          style: TextStyle(
                            fontSize: 12,
                            color: _isAppLockEnabled ? AppColors.success : AppColors.textMuted,
                          ),
                        ),
                        value: _isAppLockEnabled,
                        onChanged: _handleToggleAppLock,
                        activeTrackColor: AppColors.primary,
                      ),
                      if (_isAppLockEnabled) ...[
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.pin_outlined, color: AppColors.primary, size: 20),
                          title: const Text('Change Security PIN', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                          onTap: _showSetPinDialog,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // PII Masking Preview
                const Text(
                  'Identity Privacy Masking',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                CivicCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.phone_locked_rounded, color: AppColors.primary, size: 20),
                        title: const Text('Masked Phone Number', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                        subtitle: Text(
                          maskedPhone,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        trailing: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 18),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.mark_email_read_rounded, color: AppColors.primary, size: 20),
                        title: const Text('Masked Email Address', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                        subtitle: Text(
                          maskedEmail,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        trailing: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 18),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Local Cache & Memory Purge
                const Text(
                  'Forensic Storage Purge',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                CivicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Clean all cached camera frames, temporary location snapshots, and volatile tokens stored on this device.',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.3),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      CivicButton(
                        label: 'Purge Temporary Cache Now',
                        icon: Icons.cleaning_services_rounded,
                        variant: CivicButtonVariant.outline,
                        onPressed: _handlePurgeCache,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Active Defenses List
                const Text(
                  'Active Defense Architecture',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                CivicCard(
                  padding: EdgeInsets.zero,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: defenses.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = defenses[index];
                      return ListTile(
                        leading: const Icon(Icons.shield_outlined, color: AppColors.success, size: 20),
                        title: Text(
                          item['title']!,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            item['description']!,
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.3),
                          ),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.successContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item['status']!,
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.success),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
    );
  }
}
