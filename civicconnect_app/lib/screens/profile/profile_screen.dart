import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../services/app_translations.dart';
import '../../services/auth_service.dart';
import '../../services/citizen_profile_service.dart';
import '../../services/language_service.dart';
import '../../services/location_service.dart';
import '../../services/notification_service.dart';
import '../../services/municipal_hierarchy_service.dart';
import '../../services/security_service.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';
import '../auth/citizen_onboarding_screen.dart';
import '../auth/email_verification_screen.dart';
import '../auth/phone_auth_screen.dart';
import '../auth/welcome_auth_screen.dart';
import 'language_settings_screen.dart';
import 'municipal_hierarchy_screen.dart';
import 'security_settings_screen.dart';


/// Profile screen displaying real authenticated citizen details from Firebase Authentication.
/// Supports checking email verification status, resending verification, and signing out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  final _profileService = CitizenProfileService();
  CitizenProfile? _citizenProfile;
  bool _isRefreshing = false;
  bool _isSecuringGps = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await _profileService.getProfile(uid: _authService.currentUser?.uid);
    if (mounted) {
      setState(() => _citizenProfile = profile);
    }
  }

  Future<void> _secureLocationNow() async {
    setState(() => _isSecuringGps = true);
    try {
      final user = _authService.currentUser;
      final result = await MunicipalHierarchyService.instance.secureUserLocation(
        currentProfile: _citizenProfile,
        uid: user?.uid,
      );
      if (mounted) {
        setState(() {
          _citizenProfile = result.profile;
          _isSecuringGps = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.verified_user_rounded, color: Colors.white, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Location Secured: ${result.hierarchy.corporation.name} (${result.hierarchy.assignedWard})',
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSecuringGps = false);
        final errText = e.toString().replaceAll('Exception:', '').trim();
        final isGpsOff = errText.toLowerCase().contains('turned off');
        final isPermDenied = errText.toLowerCase().contains('permission');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errText),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
            action: isGpsOff
                ? SnackBarAction(
                    label: 'Turn on GPS',
                    textColor: Colors.white,
                    onPressed: () => LocationService().openLocationSettings(),
                  )
                : (isPermDenied
                    ? SnackBarAction(
                        label: 'Settings',
                        textColor: Colors.white,
                        onPressed: () => LocationService().openAppSettings(),
                      )
                    : null),
          ),
        );
      }
    }
  }

  Future<void> _refreshVerificationStatus() async {
    setState(() => _isRefreshing = true);
    try {
      final user = await _authService.reloadUser();
      if (mounted) {
        setState(() => _isRefreshing = false);
        final isVerified = user?.emailVerified ?? false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isVerified
                  ? 'Your email address is verified!'
                  : 'Email is not verified yet. Please check your inbox or spam folder.',
            ),
            backgroundColor: isVerified ? AppColors.success : AppColors.accent,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRefreshing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AuthService.getErrorMessage(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _sendVerificationEmail(String email) async {
    if (email.isEmpty || email == 'No email associated' || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please update your profile with a valid email address first.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final verified = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => EmailVerificationScreen(
          email: email,
          onVerified: () async {
            await _authService.reloadUser();
            await _loadProfile();
          },
        ),
      ),
    );

    if (verified == true) {
      await _authService.reloadUser();
      await _loadProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email verified successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  Future<void> _confirmSignOut() async {
    HapticFeedback.mediumImpact();
    final shouldSignOut = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Confirm Sign Out'),
        content: const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'Are you sure you want to end your current CivicConnect citizen session?',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (shouldSignOut == true) {
      try {
        await _profileService.clearProfile();
      } catch (_) {}
      try {
        await SecurityService.instance.purgeSensitiveCache();
      } catch (_) {}
      try {
        await _authService.signOut();
      } catch (_) {}

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const WelcomeAuthScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LanguageService.instance,
      builder: (context, _) {
        return StreamBuilder<User?>(
          stream: _authService.authStateChanges,
          builder: (context, snapshot) {
        final user = snapshot.data ?? _authService.currentUser;
        final displayName = user?.displayName?.trim().isNotEmpty == true
            ? user!.displayName!
            : (_citizenProfile?.fullName.trim().isNotEmpty == true
                ? _citizenProfile!.fullName
                : 'Citizen User');
        final email = user?.email ?? _citizenProfile?.email ?? 'No email associated';
        final isEmailVerified = (user?.emailVerified == true) || (_citizenProfile?.emailVerified == true);
        final uid = user?.uid ?? 'Unavailable';

        return Scaffold(
          appBar: AppBar(
            title: Text('citizen_profile'.tr),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              104,
            ),
            children: [
              // Header Card with Avatar & Real User Name
              CivicCard(
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primaryContainer,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 32,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Email Verification Status Card
              CivicCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isEmailVerified
                                  ? Icons.verified_user_rounded
                                  : Icons.mark_email_unread_rounded,
                              color: isEmailVerified ? AppColors.success : AppColors.accent,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              isEmailVerified ? 'email_verified'.tr : 'email_unverified'.tr,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isEmailVerified ? AppColors.success : AppColors.accent,
                              ),
                            ),
                          ],
                        ),
                        if (!isEmailVerified)
                          TextButton.icon(
                            onPressed: _isRefreshing ? null : _refreshVerificationStatus,
                            icon: _isRefreshing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 16),
                            label: Text('check_status'.tr, style: const TextStyle(fontSize: 12)),
                          ),
                      ],
                    ),
                    if (!isEmailVerified) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'verify_email_msg'.tr,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      CivicButton(
                        label: 'Verify Email (Enter Code)',
                        icon: Icons.mark_email_read_outlined,
                        variant: CivicButtonVariant.outline,
                        onPressed: () => _sendVerificationEmail(email),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Account Information
              Text(
                'account_details'.tr,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              CivicCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _buildInfoTile(
                      icon: Icons.fingerprint_rounded,
                      label: 'citizen_uid'.tr,
                      value: uid,
                    ),
                    const Divider(height: 1),
                    _buildInfoTile(
                      icon: Icons.email_outlined,
                      label: 'registered_email'.tr,
                      value: email,
                      trailing: TextButton(
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => const CitizenOnboardingScreen(
                                isEditingFromProfile: true,
                              ),
                            ),
                          );
                          _loadProfile();
                        },
                        child: const Text('Change', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.phone_android_rounded, color: AppColors.textMuted),
                      title: Text('registered_mobile'.tr, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      subtitle: Text(
                        user?.phoneNumber ?? 'not_linked'.tr,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      ),
                      trailing: user?.phoneNumber != null
                          ? const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20)
                          : TextButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => const PhoneAuthScreen(isLinking: true),
                                  ),
                                );
                              },
                              child: Text('link_otp'.tr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                    ),
                    if (user?.metadata.creationTime != null) ...[
                      const Divider(height: 1),
                      _buildInfoTile(
                        icon: Icons.calendar_today_rounded,
                        label: 'member_since'.tr,
                        value: user!.metadata.creationTime!.toLocal().toString().split(' ')[0],
                      ),
                    ],
                  ],
                ),
              ),
              // Municipal Jurisdiction & Office Hierarchy Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Municipal Jurisdiction & Hierarchy',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const MunicipalHierarchyScreen(),
                        ),
                      ).then((_) => _loadProfile());
                    },
                    icon: const Icon(Icons.account_tree_rounded, size: 16),
                    label: const Text('View Hierarchy', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              CivicCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.chakraNavy.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                          ),
                          child: const Icon(
                            Icons.location_city_rounded,
                            color: AppColors.chakraNavy,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _citizenProfile?.municipalCorporation ??
                                    'Municipal Body Not Secured',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.chakraNavy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                (_citizenProfile?.wardOffice?.isNotEmpty == true || _citizenProfile?.ward.isNotEmpty == true)
                                    ? '${_citizenProfile?.wardOffice ?? _citizenProfile?.ward} • ${_citizenProfile?.zonalOffice ?? "Local Zone"}'
                                    : 'Tap Secure Location to detect your ward',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    // Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: (_citizenProfile?.isLocationSecured == true || _citizenProfile?.latitude != null)
                            ? AppColors.successContainer
                            : AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            (_citizenProfile?.isLocationSecured == true || _citizenProfile?.latitude != null)
                                ? Icons.verified_user_rounded
                                : Icons.location_searching_rounded,
                            size: 14,
                            color: (_citizenProfile?.isLocationSecured == true || _citizenProfile?.latitude != null)
                                ? AppColors.success
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              (_citizenProfile?.isLocationSecured == true || _citizenProfile?.latitude != null)
                                  ? 'GPS Secured: ${_citizenProfile!.latitude!.toStringAsFixed(4)}° N, ${_citizenProfile!.longitude!.toStringAsFixed(4)}° E'
                                  : 'Location Services Ready to Secure',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: (_citizenProfile?.isLocationSecured == true || _citizenProfile?.latitude != null)
                                    ? AppColors.success
                                    : AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: CivicButton(
                            label: 'Office Hierarchy',
                            icon: Icons.account_tree_outlined,
                            variant: CivicButtonVariant.outline,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const MunicipalHierarchyScreen(),
                                ),
                              ).then((_) => _loadProfile());
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: CivicButton(
                            label: _isSecuringGps ? 'Securing...' : 'Secure Location',
                            icon: Icons.gps_fixed_rounded,
                            variant: CivicButtonVariant.primary,
                            isLoading: _isSecuringGps,
                            onPressed: _isSecuringGps ? null : _secureLocationNow,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Residential & Location Profile Card
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'residential_profile'.tr,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const CitizenOnboardingScreen(
                            isEditingFromProfile: true,
                          ),
                        ),
                      );
                      _loadProfile();
                    },
                    icon: const Icon(Icons.edit_location_alt_rounded, size: 16),
                    label: Text('update'.tr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              CivicCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _buildInfoTile(
                      icon: Icons.map_outlined,
                      label: 'State / District',
                      value: (_citizenProfile?.state != null || _citizenProfile?.district != null)
                          ? '${_citizenProfile?.state ?? ""}${_citizenProfile?.district != null && _citizenProfile!.district!.isNotEmpty ? " • ${_citizenProfile!.district}" : ""}'
                          : 'not_configured'.tr,
                    ),
                    const Divider(height: 1),
                    _buildInfoTile(
                      icon: Icons.apartment_rounded,
                      label: 'City / Ward / Locality',
                      value: (_citizenProfile?.city != null || _citizenProfile?.ward.isNotEmpty == true)
                          ? '${_citizenProfile?.city ?? ""}${_citizenProfile?.ward.isNotEmpty == true ? " • ${_citizenProfile!.ward}" : ""}'
                          : 'not_configured'.tr,
                    ),
                    if (_citizenProfile?.address.isNotEmpty == true) ...[
                      const Divider(height: 1),
                      _buildInfoTile(
                        icon: Icons.home_rounded,
                        label: 'street_residential_address'.tr,
                        value: _citizenProfile!.address,
                      ),
                    ],
                    if (_citizenProfile?.pincode.isNotEmpty == true) ...[
                      const Divider(height: 1),
                      _buildInfoTile(
                        icon: Icons.pin_drop_rounded,
                        label: 'postal_pincode'.tr,
                        value: _citizenProfile!.pincode,
                      ),
                    ],
                    if (_citizenProfile?.latitude != null && _citizenProfile?.longitude != null) ...[
                      const Divider(height: 1),
                      _buildInfoTile(
                        icon: Icons.gps_fixed_rounded,
                        label: 'gps_coordinates'.tr,
                        value:
                            '${_citizenProfile!.latitude!.toStringAsFixed(4)}° N, ${_citizenProfile!.longitude!.toStringAsFixed(4)}° E',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Preferences & Support
              Text(
                'preferences_support'.tr,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              CivicCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.security_rounded, color: AppColors.primary),
                      title: const Text(
                        'Security & Privacy',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'App Lock PIN, PII masking & active defenses',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const SecuritySettingsScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.language_rounded, color: AppColors.primary),
                      title: Text(
                        'language_settings'.tr,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        LanguageService.instance.currentLanguage.combinedLabel,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const LanguageSettingsScreen(),
                          ),
                        );
                        if (mounted) setState(() {});
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: LanguageService.instance.supportedLanguages.map((lang) {
                          final isSelected =
                              LanguageService.instance.currentLanguageCode == lang.code;
                          return ChoiceChip(
                            label: Text(
                              lang.combinedLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected ? AppColors.primary : AppColors.textPrimary,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.primaryContainer,
                            side: BorderSide(
                              color: isSelected ? AppColors.primary : AppColors.border,
                            ),
                            visualDensity: VisualDensity.compact,
                            onSelected: (selected) async {
                              if (!selected) return;
                              await LanguageService.instance.setLanguage(lang.code);
                              if (_citizenProfile != null) {
                                final updated = _citizenProfile!.copyWith(
                                  preferredLanguage: lang.combinedLabel,
                                );
                                await _profileService.saveProfile(
                                  updated,
                                  uid: _authService.currentUser?.uid,
                                );
                                if (mounted) {
                                  setState(() => _citizenProfile = updated);
                                }
                              }
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded, color: AppColors.primary),
                      title: Text(
                        'about_civicconnect'.tr,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Version 5.1.0',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                      onTap: () {
                        showAboutDialog(
                          context: context,
                          applicationName: 'CivicConnect',
                          applicationVersion: '5.1.0',
                          applicationLegalese: 'about_civicconnect_desc'.tr,
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Logout Action
              CivicButton(
                label: 'sign_out'.tr,
                variant: CivicButtonVariant.outline,
                onPressed: _confirmSignOut,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        );
      },
    );
      },
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textMuted),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
