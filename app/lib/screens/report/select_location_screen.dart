import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../models/complaint_draft.dart';
import '../../services/citizen_profile_service.dart';
import '../../services/draft_storage_service.dart';
import '../../services/location_service.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';
import '../../widgets/civic_text_field.dart';
import '../../widgets/step_progress_bar.dart';
import 'review_complaint_screen.dart';

/// Step 4 of 5 in the CivicConnect reporting flow.
/// Captures location using device GPS hardware or structured manual input with clear provenance.
class SelectLocationScreen extends StatefulWidget {
  const SelectLocationScreen({
    super.key,
    required this.draft,
    this.locationService,
  });

  final ComplaintDraft draft;
  final LocationService? locationService;

  @override
  State<SelectLocationScreen> createState() => _SelectLocationScreenState();
}

class _SelectLocationScreenState extends State<SelectLocationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final LocationService _locationService;

  late final TextEditingController _streetController;
  late final TextEditingController _landmarkController;
  late final TextEditingController _areaController;
  late final TextEditingController _pincodeController;

  CitizenProfile? _savedProfile;
  bool _isAcquiringGps = false;
  String? _gpsStatusMessage;
  bool _hasGpsError = false;
  String? _lastAutoFilledStreet;
  String? _lastAutoFilledArea;
  String? _lastAutoFilledPincode;

  @override
  void initState() {
    super.initState();
    _locationService = widget.locationService ?? LocationService();
    _streetController = TextEditingController(text: widget.draft.streetAddress);
    _landmarkController = TextEditingController(text: widget.draft.landmark);
    _areaController = TextEditingController(text: widget.draft.area);
    _pincodeController = TextEditingController(text: widget.draft.pincode);

    CitizenProfileService().getProfile().then((profile) {
      if (mounted && profile != null && profile.isCompleted) {
        setState(() => _savedProfile = profile);
      }
    });

    if (widget.draft.locationSource == LocationSource.gps &&
        widget.draft.latitude != null &&
        widget.draft.longitude != null) {
      _gpsStatusMessage =
          'GPS Coordinates: ${widget.draft.latitude!.toStringAsFixed(5)}, ${widget.draft.longitude!.toStringAsFixed(5)}';
    }
  }

  @override
  void dispose() {
    _streetController.dispose();
    _landmarkController.dispose();
    _areaController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _acquireGpsLocation() async {
    setState(() {
      _isAcquiringGps = true;
      _gpsStatusMessage = null;
      _hasGpsError = false;
    });

    try {
      final result = await _locationService.getCurrentGpsLocation(forceRefresh: true);
      if (mounted) {
        if (result.isLocationDisabled) {
          setState(() {
            _isAcquiringGps = false;
            _hasGpsError = true;
            _gpsStatusMessage =
                'Device location service (GPS) is turned off. Please turn on Location in settings, or enter your address manually below.';
          });
          return;
        }
        if (result.isPermissionDenied) {
          setState(() {
            _isAcquiringGps = false;
            _hasGpsError = true;
            _gpsStatusMessage =
                'Location permission was denied. Please grant Location permission in settings, or enter your address manually below.';
          });
          return;
        }

        setState(() {
          widget.draft.latitude = result.latitude;
          widget.draft.longitude = result.longitude;
          widget.draft.locationSource = LocationSource.gps;
          widget.draft.useGps = true;
          _isAcquiringGps = false;
          _hasGpsError = result.isMockOrFallback;
          _gpsStatusMessage = result.isMockOrFallback
              ? 'Approximate network location: ${result.formattedCoordinates} (GPS signal unavailable, accuracy ${result.formattedAccuracy})'
              : 'GPS Coordinates: ${result.formattedCoordinates} (Accuracy ${result.formattedAccuracy})';

          // Auto-populate address fields from reverse-geocoding
          final resolvedStreet = (result.street != null && result.street!.isNotEmpty)
              ? result.street!
              : ((result.displayName != null && result.displayName!.trim().isNotEmpty)
                  ? result.displayName!.trim()
                  : 'GPS Verified Location');
          if (_streetController.text.trim().isEmpty ||
              _streetController.text.trim() == _lastAutoFilledStreet) {
            _streetController.text = resolvedStreet;
            _lastAutoFilledStreet = resolvedStreet;
          }

          if (result.suburb != null &&
              result.suburb!.isNotEmpty &&
              (_areaController.text.trim().isEmpty ||
                  _areaController.text.trim() == _lastAutoFilledArea)) {
            _areaController.text = result.suburb!;
            _lastAutoFilledArea = result.suburb!;
          }

          if (result.pincode != null &&
              result.pincode!.isNotEmpty &&
              (_pincodeController.text.trim().isEmpty ||
                  _pincodeController.text.trim() == _lastAutoFilledPincode)) {
            _pincodeController.text = result.pincode!;
            _lastAutoFilledPincode = result.pincode!;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAcquiringGps = false;
          _hasGpsError = true;
          _gpsStatusMessage = _formatLocationError(e);
        });
      }
    }
  }

  String _formatLocationError(dynamic error) {
    final msg = error.toString().toLowerCase();
    if (msg.contains('disabled') || msg.contains('service')) {
      return 'Device location service (GPS) is turned off. Please turn on Location in quick settings, or enter your address manually below.';
    }
    if (msg.contains('deniedforever')) {
      return 'Location permissions are permanently denied. Please enable them in app settings, or type your address manually.';
    }
    if (msg.contains('denied')) {
      return 'Location permission was denied. You can enter your street address and landmark manually below.';
    }
    if (msg.contains('timeout')) {
      return 'GPS signal timed out. Please ensure you are outdoors with a clear view of the sky, or enter the location manually.';
    }
    return 'Unable to acquire GPS coordinates. Please provide your address manually below.';
  }

  void _onContinue() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    widget.draft.streetAddress = _streetController.text.trim();
    widget.draft.landmark = _landmarkController.text.trim();
    widget.draft.area = _areaController.text.trim();
    widget.draft.pincode = _pincodeController.text.trim();

    // If not tagged via GPS, explicitly mark provenance as manual
    if (widget.draft.locationSource != LocationSource.gps) {
      widget.draft.locationSource = LocationSource.manual;
      widget.draft.useGps = false;
    }

    DraftStorageService().saveDraft(widget.draft);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReviewComplaintScreen(draft: widget.draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasGpsLocked = widget.draft.locationSource == LocationSource.gps &&
        widget.draft.latitude != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Report a Problem'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          const StepProgressBar(
            currentStep: 4,
            totalSteps: 5,
            stepTitle: 'Select Location',
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: AppSpacing.pagePadding,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Where is the problem located?',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'Accurate location data helps municipal crews dispatch the nearest team.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // GPS Hardware Button Card
                    CivicCard(
                      isSelected: hasGpsLocked,
                      onTap: _isAcquiringGps ? null : _acquireGpsLocation,
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: hasGpsLocked
                                  ? AppColors.accentContainer
                                  : AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                            ),
                            child: _isAcquiringGps
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: CircularProgressIndicator(strokeWidth: 2.5),
                                  )
                                : Icon(
                                    hasGpsLocked
                                        ? Icons.gps_fixed_rounded
                                        : Icons.my_location_rounded,
                                    size: 24,
                                    color: hasGpsLocked
                                        ? AppColors.accentDark
                                        : AppColors.primary,
                                  ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasGpsLocked
                                      ? 'GPS Coordinates Captured'
                                      : (_isAcquiringGps
                                          ? 'Acquiring Satellite Lock...'
                                          : 'Use Current Device Location'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  hasGpsLocked
                                      ? 'Location source: Device Hardware GPS'
                                      : 'Tap to query device GPS sensors',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (hasGpsLocked)
                            const Icon(
                              Icons.verified_rounded,
                              color: AppColors.success,
                              size: 22,
                            ),
                        ],
                      ),
                    ),

                    // GPS Status / Error Banner
                    if (_gpsStatusMessage != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: _hasGpsError
                              ? AppColors.errorContainer
                              : AppColors.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                          border: Border.all(
                            color: _hasGpsError ? AppColors.error : AppColors.success,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              _hasGpsError
                                  ? Icons.error_outline_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 18,
                              color: _hasGpsError ? AppColors.error : AppColors.success,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                _gpsStatusMessage!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _hasGpsError
                                      ? AppColors.error
                                      : AppColors.textPrimary,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Address & Landmark (Manual Fallback)',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (_savedProfile != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          ActionChip(
                            avatar: const Icon(Icons.home_rounded, size: 14, color: AppColors.primary),
                            label: const Text('Use Saved Address', style: TextStyle(fontSize: 11)),
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              setState(() {
                                _streetController.text = _savedProfile!.address;
                                _areaController.text = _savedProfile!.ward;
                                _pincodeController.text = _savedProfile!.pincode;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Populated from your registered citizen profile'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),

                    CivicTextField(
                      label: 'Street / Road Address',
                      hint: 'e.g., Cross 4, 8th Main Road',
                      controller: _streetController,
                      isRequired: true,
                      prefixIcon: Icons.home_outlined,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Street address is required.';
                        }
                        if (value.trim().length < 3) {
                          return 'Address must be at least 3 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    CivicTextField(
                      label: 'Landmark / Nearby Spot',
                      hint: 'e.g., Opposite Metro Gate 2 / Near Water Tank',
                      controller: _landmarkController,
                      isRequired: true,
                      prefixIcon: Icons.place_outlined,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Landmark helps locate the spot quickly.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: CivicTextField(
                            label: 'Ward / Area',
                            hint: 'e.g., Ward 12, Central Zone',
                            controller: _areaController,
                            prefixIcon: Icons.location_city_outlined,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 2,
                          child: CivicTextField(
                            label: 'PIN Code',
                            hint: '6 digits',
                            controller: _pincodeController,
                            keyboardType: TextInputType.number,
                            isRequired: true,
                            maxLength: 6,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Required';
                              }
                              if (value.trim().length < 6) {
                                return '6 digits';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            padding: AppSpacing.pagePadding,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: CivicButton(
                label: 'Review Complaint',
                icon: Icons.arrow_forward_rounded,
                onPressed: _onContinue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
