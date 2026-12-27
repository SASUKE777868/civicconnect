import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../services/citizen_profile_service.dart';
import '../../services/language_service.dart';
import '../../services/location_service.dart';
import '../../services/municipal_hierarchy_service.dart';
import '../../services/user_data_store.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';
import '../../widgets/civic_text_field.dart';
import '../main_scaffold.dart';
import 'email_verification_screen.dart';

/// First-login Onboarding and Profile Completion screen.
/// Collects the citizen's verified profile details (Full name, Preferred Language,
/// Optional Email, and Optional Location Preferences) without demanding forced GPS or full street address.
class CitizenOnboardingScreen extends StatefulWidget {
  const CitizenOnboardingScreen({
    super.key,
    this.initialPhoneNumber,
    this.profileService,
    this.isEditingFromProfile = false,
    this.autoDetectLocation = true,
  });

  final String? initialPhoneNumber;
  final CitizenProfileService? profileService;
  final bool isEditingFromProfile;
  final bool autoDetectLocation;

  @override
  State<CitizenOnboardingScreen> createState() => _CitizenOnboardingScreenState();
}

class _CitizenOnboardingScreenState extends State<CitizenOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final CitizenProfileService _profileService;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _stateController = TextEditingController();
  final _districtController = TextEditingController();
  final _cityController = TextEditingController();
  final _wardController = TextEditingController();
  final _addressController = TextEditingController();
  final _pincodeController = TextEditingController();

  String _selectedLanguage = 'English';

  bool _isLoadingExisting = true;
  bool _isSaving = false;
  bool _isEmailVerified = false;
  String? _errorMessage;

  // Secured Location and Municipal Hierarchy State
  bool _isDetectingLocation = false;
  double? _detectedLatitude;
  double? _detectedLongitude;
  String? _detectedCorporation;
  String? _detectedZone;
  String? _detectedCircle;
  String? _detectedWard;
  String? _locationAccuracyStatus;

  User? _getCurrentUser() {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? CitizenProfileService();

    // Initialize preferred language from app's active language
    final currentLang = LanguageService.instance.currentLanguage;
    _selectedLanguage = currentLang.combinedLabel;

    _loadExistingProfileData();
  }

  Future<void> _loadExistingProfileData() async {
    try {
      final user = _getCurrentUser();
      final existing = await _profileService.getProfile(uid: user?.uid);

      if (mounted) {
        if (existing != null) {
          if (existing.fullName.isNotEmpty) {
            _nameController.text = existing.fullName;
          }
          if (existing.email != null && existing.email!.isNotEmpty) {
            _emailController.text = existing.email!;
            _isEmailVerified = existing.emailVerified;
          }
          if (existing.state != null && existing.state!.isNotEmpty) {
            _stateController.text = existing.state!;
          }
          if (existing.district != null && existing.district!.isNotEmpty) {
            _districtController.text = existing.district!;
          }
          if (existing.city != null && existing.city!.isNotEmpty) {
            _cityController.text = existing.city!;
          }
          if (existing.ward.isNotEmpty) {
            _wardController.text = existing.ward;
          } else if (existing.locality != null && existing.locality!.isNotEmpty) {
            _wardController.text = existing.locality!;
          }
          if (existing.address.isNotEmpty) {
            _addressController.text = existing.address;
          }
          if (existing.pincode.isNotEmpty) {
            _pincodeController.text = existing.pincode;
          }

          if (existing.preferredLanguage.isNotEmpty) {
            _selectedLanguage = existing.preferredLanguage;
            final matched = LanguageService.instance.supportedLanguages.firstWhere(
              (l) =>
                  l.code == existing.preferredLanguage ||
                  l.combinedLabel == existing.preferredLanguage ||
                  l.englishName.toLowerCase() == existing.preferredLanguage.toLowerCase() ||
                  l.nativeName == existing.preferredLanguage,
              orElse: () => LanguageService.instance.supportedLanguages.first,
            );
            LanguageService.instance.setLanguage(matched.code);
          }

          _detectedLatitude = existing.latitude;
          _detectedLongitude = existing.longitude;
          _detectedCorporation = existing.municipalCorporation;
          _detectedZone = existing.zonalOffice;
          _detectedCircle = existing.circleOffice;
          _detectedWard = existing.wardOffice;

          if (existing.isLocationSecured) {
            _locationAccuracyStatus = 'High Accuracy Hardware GPS Lock';
          }
        } else if (user?.displayName != null && user!.displayName!.isNotEmpty) {
          _nameController.text = user.displayName!;
        }

        if (user?.email != null && _emailController.text.isEmpty) {
          _emailController.text = user!.email!;
          _isEmailVerified = user.emailVerified;
        }

        setState(() {
          _isLoadingExisting = false;
        });

        // Automatically detect and save authentic living location on first login / unconfigured profile
        if (widget.autoDetectLocation &&
            widget.profileService == null &&
            (_detectedLatitude == null || _addressController.text.isEmpty)) {
          _autoDetectAndSecureLocation(autoSave: true);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingExisting = false;
        });
      }
    }
  }

  Future<void> _autoDetectAndSecureLocation({bool autoSave = false}) async {
    setState(() => _isDetectingLocation = true);
    try {
      final user = _getCurrentUser();
      final result = await MunicipalHierarchyService.instance.secureUserLocation(
        currentProfile: CitizenProfile(
          fullName: _nameController.text.trim().isNotEmpty
              ? _nameController.text.trim()
              : (user?.displayName ?? 'Citizen User'),
          email: _emailController.text.trim().isNotEmpty ? _emailController.text.trim() : null,
          phoneNumber: user?.phoneNumber ?? widget.initialPhoneNumber,
          state: _stateController.text.trim(),
          district: _districtController.text.trim(),
          city: _cityController.text.trim(),
          ward: _wardController.text.trim(),
          address: _addressController.text.trim(),
          pincode: _pincodeController.text.trim(),
        ),
        uid: user?.uid,
      );

      if (mounted) {
        setState(() {
          _isDetectingLocation = false;
          _detectedLatitude = result.profile.latitude;
          _detectedLongitude = result.profile.longitude;
          _detectedCorporation = result.hierarchy.corporation.name;
          _detectedZone = result.hierarchy.assignedZone;
          _detectedCircle = result.hierarchy.assignedCircle;
          _detectedWard = result.hierarchy.assignedWard;

          _stateController.text = result.profile.state ?? result.hierarchy.corporation.state;
          _districtController.text = result.profile.district ?? result.hierarchy.corporation.district;
          _cityController.text = result.profile.city ?? result.hierarchy.corporation.city;
          _wardController.text = result.profile.ward;
          if (result.profile.address.isNotEmpty) {
            _addressController.text = result.profile.address;
          }
          if (result.profile.pincode.isNotEmpty) {
            _pincodeController.text = result.profile.pincode;
          }
          _locationAccuracyStatus = 'High Accuracy Hardware GPS Lock (Verified)';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.verified_user_rounded, color: Colors.white, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    autoSave
                        ? 'Living address auto-detected & saved: ${result.hierarchy.corporation.name}'
                        : 'Connected to ${result.hierarchy.corporation.name} (${result.hierarchy.assignedWard})',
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
        setState(() => _isDetectingLocation = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not detect location: ${e.toString().replaceAll("Exception:", "").trim()}',
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _stateController.dispose();
    _districtController.dispose();
    _cityController.dispose();
    _wardController.dispose();
    _addressController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  String? _validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your full name';
    }
    final trimmed = value.trim();
    if (trimmed.length > 60) {
      return 'Name cannot exceed 60 characters';
    }
    // Reject strings with dangerous characters while allowing Indian regional characters, spaces, hyphens, and apostrophes
    if (RegExp(r'[<>{}\[\]\\\/]').hasMatch(trimmed)) {
      return 'Please enter a valid citizen name';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email address';
    }
    final trimmed = value.trim();
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  Future<void> _handleSaveAndContinue() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final user = _getCurrentUser();
      final verifiedPhone = user?.phoneNumber ?? widget.initialPhoneNumber;

      final emailText = _emailController.text.trim();
      if (user != null && emailText.isNotEmpty && emailText != (user.email ?? '')) {
        try {
          await user.verifyBeforeUpdateEmail(emailText);
        } catch (_) {
          // Gracefully handled in profile persistence if email update requires re-authentication
        }
      }

      final inferredState = (_detectedLatitude != null && _detectedLongitude != null)
          ? LocationService.inferStateFromCoordinates(_detectedLatitude!, _detectedLongitude!).state
          : 'Tamil Nadu';

      final profile = CitizenProfile(
        fullName: _nameController.text.trim(),
        phoneNumber: verifiedPhone,
        email: emailText.isNotEmpty ? emailText : null,
        emailVerified: _isEmailVerified || (user?.emailVerified ?? false),
        preferredLanguage: _selectedLanguage,
        state: _stateController.text.trim().isNotEmpty
            ? _stateController.text.trim()
            : inferredState,
        district: _districtController.text.trim().isNotEmpty ? _districtController.text.trim() : null,
        city: _cityController.text.trim().isNotEmpty ? _cityController.text.trim() : null,
        ward: _wardController.text.trim(),
        locality: _wardController.text.trim().isNotEmpty ? _wardController.text.trim() : null,
        address: _addressController.text.trim(),
        pincode: _pincodeController.text.trim(),
        latitude: _detectedLatitude,
        longitude: _detectedLongitude,
        isLocationSecured: _detectedLatitude != null && _detectedLongitude != null,
        securedLocationTimestamp: (_detectedLatitude != null) ? DateTime.now() : null,
        municipalCorporation: _detectedCorporation,
        zonalOffice: _detectedZone,
        circleOffice: _detectedCircle,
        wardOffice: _detectedWard ?? (_wardController.text.trim().isNotEmpty ? _wardController.text.trim() : null),
        isCompleted: true,
        updatedAt: DateTime.now(),
      );

      await _profileService.saveProfile(profile, uid: user?.uid);
      if (user != null) {
        try {
          await user.reload();
        } catch (_) {}
      }
      await UserDataStore.saveLoginDetails(
        uid: user?.uid ?? '',
        phoneNumber: verifiedPhone,
        email: emailText.isNotEmpty ? emailText : null,
        displayName: _nameController.text.trim(),
        authMethod: (verifiedPhone != null && verifiedPhone.isNotEmpty) ? 'phone_otp' : 'email',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile saved successfully!'),
          backgroundColor: AppColors.success,
          duration: Duration(seconds: 2),
        ),
      );

      if (widget.isEditingFromProfile) {
        Navigator.of(context).pop();
      } else {
        // Navigate to the main application and clear backstack
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainScaffold()),
          (route) => false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Could not save profile: ${e.toString().replaceAll('Exception: ', '')}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _getCurrentUser();
    final verifiedPhone = user?.phoneNumber ?? widget.initialPhoneNumber ?? 'Verified Mobile';

    return PopScope(
      canPop: widget.isEditingFromProfile,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        // Onboarding back-press policy: confirm exit/signout
        final shouldExit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Exit Profile Setup?'),
            content: const Text(
              'Your profile is required to file and track civic grievances. Are you sure you want to exit?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Stay'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Exit & Sign Out'),
              ),
            ],
          ),
        );

        if (shouldExit == true) {
          try {
            await FirebaseAuth.instance.signOut();
          } catch (_) {}
          if (mounted) {
            navigator.pushReplacement(
              MaterialPageRoute(builder: (_) => const MainScaffold()),
            );
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditingFromProfile ? 'Edit Profile' : 'Welcome to CivicConnect'),
          elevation: 0,
          automaticallyImplyLeading: widget.isEditingFromProfile,
        ),
        body: SafeArea(
          child: _isLoadingExisting
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: AppSpacing.pagePadding,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header Banner
                        CivicCard(
                          backgroundColor: AppColors.primaryContainer.withValues(alpha: 0.35),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                                ),
                                child: const Icon(
                                  Icons.account_circle_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Welcome to CivicConnect',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    SizedBox(height: 3),
                                    Text(
                                      'Complete your profile to report and track civic issues in your community.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Error message banner if save fails (preserving user inputs)
                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.errorContainer,
                              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                              border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: const TextStyle(
                                      fontSize: 13,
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

                        // Verified Mobile Number (Read-only)
                        CivicCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.phone_android_rounded, size: 16, color: AppColors.primary),
                                  SizedBox(width: 6),
                                  Text(
                                    'Verified Mobile Number',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        verifiedPhone,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.successContainer,
                                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                                        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.check_circle_rounded, color: AppColors.success, size: 14),
                                          SizedBox(width: 4),
                                          Text(
                                            'Verified via OTP',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.success,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Required: Full Name
                        CivicTextField(
                          controller: _nameController,
                          label: 'Full Name *',
                          hint: 'Enter your full name',
                          prefixIcon: Icons.person_outline_rounded,
                          textInputAction: TextInputAction.next,
                          validator: _validateFullName,
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Required: Preferred Language Selection
                        CivicCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.translate_rounded, size: 16, color: AppColors.primary),
                                  SizedBox(width: 6),
                                  Text(
                                    'Preferred Language *',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                children: LanguageService.instance.supportedLanguages.map((lang) {
                                  final isSelected = _selectedLanguage == lang.combinedLabel ||
                                      _selectedLanguage == lang.code ||
                                      _selectedLanguage == lang.englishName ||
                                      LanguageService.instance.currentLanguageCode == lang.code;
                                  return ChoiceChip(
                                    label: Text(lang.combinedLabel),
                                    selected: isSelected,
                                    selectedColor: AppColors.primaryContainer,
                                    labelStyle: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                                    ),
                                    side: BorderSide(
                                      color: isSelected ? AppColors.primary : AppColors.border,
                                    ),
                                    onSelected: (selected) {
                                      if (selected) {
                                        setState(() {
                                          _selectedLanguage = lang.combinedLabel;
                                        });
                                        LanguageService.instance.setLanguage(lang.code);
                                      }
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Email Address (Required)
                        CivicTextField(
                          controller: _emailController,
                          label: 'Email Address',
                          hint: 'citizen@example.com',
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: _validateEmail,
                        ),
                        if (_emailController.text.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                _isEmailVerified ? Icons.check_circle_rounded : Icons.pending_outlined,
                                size: 16,
                                color: _isEmailVerified ? AppColors.success : AppColors.accent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _isEmailVerified ? 'Email Verified' : 'Email Unverified',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _isEmailVerified ? AppColors.success : AppColors.accent,
                                ),
                              ),
                              const Spacer(),
                              if (!_isEmailVerified)
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () async {
                                    final mail = _emailController.text.trim();
                                    if (mail.contains('@') && mail.contains('.')) {
                                      final verified = await Navigator.of(context).push<bool>(
                                        MaterialPageRoute(
                                          builder: (_) => EmailVerificationScreen(
                                            email: mail,
                                            onVerified: () {
                                              if (mounted) setState(() => _isEmailVerified = true);
                                            },
                                          ),
                                        ),
                                      );
                                      if (verified == true && mounted) {
                                        setState(() => _isEmailVerified = true);
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.mark_email_read_outlined, size: 14),
                                  label: const Text('Verify Code', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),

                        // Optional: Location Preferences Header
                        const Row(
                          children: [
                            Icon(Icons.location_city_rounded, size: 18, color: AppColors.primary),
                            SizedBox(width: 8),
                            Text(
                              'Location Preferences (Optional)',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Helps route your civic reports to the appropriate municipal authorities. Precise GPS is requested only when reporting an issue.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        // Auto-Detect & Secure Live Location Button
                        CivicButton(
                          label: _isDetectingLocation
                              ? 'Detecting GPS Location...'
                              : 'Auto-Detect & Secure Live Location',
                          icon: Icons.my_location_rounded,
                          variant: CivicButtonVariant.outline,
                          isLoading: _isDetectingLocation,
                          onPressed: _isDetectingLocation ? null : _autoDetectAndSecureLocation,
                        ),
                        if (_detectedCorporation != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.successContainer,
                              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                              border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.verified_rounded, size: 16, color: AppColors.success),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Connected to $_detectedCorporation (${_detectedWard ?? "Central Zone"})',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),

                        // State & District Fields
                        Row(
                          children: [
                            Expanded(
                              child: CivicTextField(
                                controller: _stateController,
                                label: 'State',
                                hint: 'Andhra Pradesh',
                                prefixIcon: Icons.map_outlined,
                                textInputAction: TextInputAction.next,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: CivicTextField(
                                controller: _districtController,
                                label: 'District',
                                hint: 'e.g. Visakhapatnam',
                                prefixIcon: Icons.domain_rounded,
                                textInputAction: TextInputAction.next,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        // City & Ward Fields
                        Row(
                          children: [
                            Expanded(
                              child: CivicTextField(
                                controller: _cityController,
                                label: 'City / Town / Village',
                                hint: 'e.g. Vijayawada',
                                prefixIcon: Icons.location_on_outlined,
                                textInputAction: TextInputAction.next,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: CivicTextField(
                                controller: _wardController,
                                label: 'Ward / Locality',
                                hint: 'e.g. Ward 14',
                                prefixIcon: Icons.holiday_village_outlined,
                                textInputAction: TextInputAction.next,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        // Living / Residential Street & Door/House Address
                        CivicTextField(
                          controller: _addressController,
                          label: 'Living Address (Street / Building / Door No.)',
                          hint: 'e.g. Flat 301, Sri Krishna Residency, Main Road',
                          prefixIcon: Icons.home_outlined,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        // Pincode / Postal Area
                        CivicTextField(
                          controller: _pincodeController,
                          label: 'Pincode / Postal Area',
                          hint: 'e.g. 530002',
                          prefixIcon: Icons.pin_drop_outlined,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                        ),
                        if (_locationAccuracyStatus != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            children: [
                              const Icon(Icons.gps_fixed_rounded, size: 14, color: AppColors.success),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _locationAccuracyStatus!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xl),

                        // Submit Button with loading & duplicate prevention
                        CivicButton(
                          label: widget.isEditingFromProfile
                              ? 'Update Profile'
                              : 'Complete Profile & Continue',
                          icon: Icons.arrow_forward_rounded,
                          isLoading: _isSaving,
                          onPressed: _isSaving ? null : _handleSaveAndContinue,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
