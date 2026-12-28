import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../models/municipal_hierarchy.dart';
import '../../services/citizen_profile_service.dart';
import '../../services/location_service.dart';
import '../../services/map_navigation_service.dart';
import '../../services/municipal_hierarchy_service.dart';
import '../../widgets/civic_button.dart';

/// Screen displaying the official 5-tier Municipal Corporation Office Hierarchy
/// mapped dynamically to the citizen's secured GPS location:
///
/// 1. State Government (Municipal Administration Department)
///    ↓
/// 2. Municipal Corporation (Commissioner / Mayor)
///    ↓
/// 3. Zones / Zonal Offices
///    ↓
/// 4. Circles / Circle Offices
///    ↓
/// 5. Wards / Ward Offices
///
/// Footnote: "This is a general administrative structure; the exact levels and titles vary by state and corporation."
class MunicipalHierarchyScreen extends StatefulWidget {
  const MunicipalHierarchyScreen({
    super.key,
    this.hierarchyService,
    this.profileService,
    this.initialHierarchy,
  });

  final MunicipalHierarchyService? hierarchyService;
  final CitizenProfileService? profileService;
  final MunicipalHierarchyResult? initialHierarchy;

  @override
  State<MunicipalHierarchyScreen> createState() =>
      _MunicipalHierarchyScreenState();
}

class _MunicipalHierarchyScreenState extends State<MunicipalHierarchyScreen> {
  late final MunicipalHierarchyService _hierarchyService;
  late final CitizenProfileService _profileService;

  MunicipalHierarchyResult? _hierarchy;
  CitizenProfile? _profile;
  bool _isLoading = true;
  bool _isSecuringLocation = false;
  String? _statusMessage;
  bool _hasError = false;

  // Nearby Offices Filter & Search state
  MunicipalOfficeType? _selectedOfficeFilter;
  final _officeSearchController = TextEditingController();

  // Active View Tab: 0: 5-Tier Hierarchy, 1: How Corporation Works, 2: Municipality Levels
  int _selectedTabIndex = 0;

  // Selected level for expanded details (1..5)
  int? _expandedLevelIndex = 2; // Default expand Municipal Corporation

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
    _hierarchyService =
        widget.hierarchyService ?? MunicipalHierarchyService.instance;
    _profileService = widget.profileService ?? CitizenProfileService();

    if (widget.initialHierarchy != null) {
      if (widget.initialHierarchy!.nearbyOffices.isEmpty) {
        final offices = _hierarchyService.buildNearbyOffices(
          corporation: widget.initialHierarchy!.corporation,
          userLat: widget.initialHierarchy!.userLatitude,
          userLon: widget.initialHierarchy!.userLongitude,
          assignedZone: widget.initialHierarchy!.assignedZone,
          assignedCircle: widget.initialHierarchy!.assignedCircle,
          assignedWard: widget.initialHierarchy!.assignedWard,
        );
        _hierarchy = MunicipalHierarchyResult(
          corporation: widget.initialHierarchy!.corporation,
          userLatitude: widget.initialHierarchy!.userLatitude,
          userLongitude: widget.initialHierarchy!.userLongitude,
          distanceKm: widget.initialHierarchy!.distanceKm,
          assignedZone: widget.initialHierarchy!.assignedZone,
          assignedCircle: widget.initialHierarchy!.assignedCircle,
          assignedWard: widget.initialHierarchy!.assignedWard,
          levels: widget.initialHierarchy!.levels,
          securedAt: widget.initialHierarchy!.securedAt,
          formattedAddress: widget.initialHierarchy!.formattedAddress,
          nearbyOffices: offices,
        );
      } else {
        _hierarchy = widget.initialHierarchy;
      }
      _isLoading = false;
    } else {
      _loadProfileAndHierarchy();
    }
  }

  @override
  void dispose() {
    _officeSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileAndHierarchy() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final user = _getCurrentUser();
      final profile = await _profileService.getProfile(uid: user?.uid);
      _profile = profile;

      if (profile != null &&
          profile.isLocationSecured &&
          profile.latitude != null &&
          profile.longitude != null) {
        _hierarchy = _hierarchyService.resolveHierarchyFromProfile(profile);
      } else {
        // Automatically attempt to acquire live location and connect to nearest Municipal Corporation
        try {
          final result = await _hierarchyService.secureUserLocation(
            currentProfile: profile,
            uid: user?.uid,
          );
          _profile = result.profile;
          _hierarchy = result.hierarchy;
        } catch (_) {
          // Fall back gracefully if GPS hardware is turned off or permissions pending
          if (profile != null) {
            _hierarchy = _hierarchyService.resolveHierarchyFromProfile(profile);
          } else {
            final loc = await LocationService().getCurrentGpsLocation();
            _hierarchy = _hierarchyService.resolveHierarchyFromGps(
              latitude: loc.latitude,
              longitude: loc.longitude,
              detectedCity: loc.city,
              detectedDistrict: loc.district,
              detectedState: loc.state,
              detectedSuburb: loc.suburb,
            );
          }
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _statusMessage = 'Could not load hierarchy: $e';
        });
      }
    }
  }

  /// Triggers live GPS detection, locates the nearby Municipal Corporation,
  /// secures the coordinates in the citizen's profile, and refreshes the hierarchy.
  Future<void> _secureCurrentLocation() async {
    setState(() {
      _isSecuringLocation = true;
      _statusMessage = null;
      _hasError = false;
    });

    try {
      final user = _getCurrentUser();
      final result = await _hierarchyService.secureUserLocation(
        currentProfile: _profile,
        uid: user?.uid,
      );

      if (mounted) {
        setState(() {
          _profile = result.profile;
          _hierarchy = result.hierarchy;
          _isSecuringLocation = false;
          _statusMessage =
              'Location secured! Connected to ${result.hierarchy.corporation.shortName} (${result.hierarchy.formattedDistance})';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.verified_user_rounded,
                    color: Colors.white, size: 20),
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
        final errText = e.toString().replaceAll('Exception:', '').trim();
        setState(() {
          _isSecuringLocation = false;
          _hasError = true;
          _statusMessage = 'Could not secure location: $errText';
        });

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
                    : SnackBarAction(
                        label: 'Set City',
                        textColor: Colors.white,
                        onPressed: () => _showChangeLocationDialog(),
                      )),
          ),
        );
      }
    }
  }

  /// Quickly switches the active municipal governance model to another Indian state.
  Future<void> _switchToState(String stateName) async {
    setState(() {
      _isLoading = true;
      _statusMessage = null;
      _hasError = false;
    });

    try {
      final user = _getCurrentUser();
      String defaultCity = 'Chennai';
      String defaultWard = 'Ward 114 (T. Nagar)';

      final s = stateName.toLowerCase();
      if (s.contains('tamil')) {
        defaultCity = 'Chennai';
        defaultWard = 'Ward 114 (T. Nagar)';
      } else if (s.contains('andhra')) {
        defaultCity = 'Visakhapatnam';
        defaultWard = 'Ward 14 (Dwaraka Nagar)';
      } else if (s.contains('telangana')) {
        defaultCity = 'Hyderabad';
        defaultWard = 'Ward 98 (Somajiguda)';
      } else if (s.contains('karnataka')) {
        defaultCity = 'Bengaluru';
        defaultWard = 'Ward 150 (Bellandur)';
      } else if (s.contains('maharashtra')) {
        defaultCity = 'Mumbai';
        defaultWard = 'Ward A (Colaba / Fort)';
      } else if (s.contains('delhi')) {
        defaultCity = 'New Delhi';
        defaultWard = 'Ward 142 (Connaught Place)';
      } else if (s.contains('kerala')) {
        defaultCity = 'Kochi';
        defaultWard = 'Ward 18 (Marine Drive)';
      } else if (s.contains('gujarat')) {
        defaultCity = 'Ahmedabad';
        defaultWard = 'Ward 12 (Navrangpura)';
      } else if (s.contains('bengal')) {
        defaultCity = 'Kolkata';
        defaultWard = 'Ward 63 (Park Street)';
      } else if (s.contains('uttar')) {
        defaultCity = 'Lucknow';
        defaultWard = 'Ward 22 (Hazratganj)';
      } else if (s.contains('rajasthan')) {
        defaultCity = 'Jaipur';
        defaultWard = 'Ward 10 (Hawa Mahal)';
      } else if (s.contains('madhya')) {
        defaultCity = 'Indore';
        defaultWard = 'Ward 15 (Palasia)';
      } else if (s.contains('punjab')) {
        defaultCity = 'Chandigarh';
        defaultWard = 'Sector 17 Central';
      } else if (s.contains('odisha')) {
        defaultCity = 'Bhubaneswar';
        defaultWard = 'Ward 30 (Saheed Nagar)';
      } else if (s.contains('bihar')) {
        defaultCity = 'Patna';
        defaultWard = 'Ward 21 (Boring Road)';
      }

      final result = await _hierarchyService.setCustomUserLocation(
        city: defaultCity,
        state: stateName,
        ward: defaultWard,
        currentProfile: _profile,
        uid: user?.uid,
      );

      if (mounted) {
        setState(() {
          _profile = result.profile;
          _hierarchy = result.hierarchy;
          _isLoading = false;
          _statusMessage =
              'Connected to ${result.hierarchy.corporation.state} • ${result.hierarchy.corporation.name}';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _statusMessage = 'Could not switch state: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1115), // Sleek obsidian dark canvas
      appBar: AppBar(
        title: const Text(
          'Municipal Hierarchy',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF161920),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: 'Secure / Refresh GPS Location',
            icon: _isSecuringLocation
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.my_location_rounded),
            onPressed: _isSecuringLocation ? null : _secureCurrentLocation,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Title Heading matching the image
                    const Center(
                      child: Text(
                        'Municipal Corporation office hierarchy',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),

                    // Secured Location Sub-banner
                    _buildSecuredLocationBadge(),
                    const SizedBox(height: AppSpacing.md),

                    // Interactive State Selector Bar
                    _buildStateSelectorBar(),
                    const SizedBox(height: AppSpacing.md),

                    // 3 Feature Tabs: Hierarchy | How It Works | Municipality Levels
                    _buildSectionTabs(),
                    const SizedBox(height: AppSpacing.lg),

                    // Feedback / Status Banner
                    if (_statusMessage != null) ...[
                      _buildStatusNotice(),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    // Active Tab Content with Smooth Animated Switcher
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        return FadeTransition(opacity: animation, child: child);
                      },
                      child: KeyedSubtree(
                        key: ValueKey<int>(_selectedTabIndex),
                        child: _buildCurrentTabContent(),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Location-based Services Action Buttons
                    CivicButton(
                      label: _isSecuringLocation
                          ? 'Securing Live Location...'
                          : 'Secure Live Location & Corporation',
                      icon: Icons.gps_fixed_rounded,
                      variant: CivicButtonVariant.primary,
                      isLoading: _isSecuringLocation,
                      onPressed:
                          _isSecuringLocation ? null : _secureCurrentLocation,
                    ),

                    const SizedBox(height: AppSpacing.sm),

                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.25)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusSm),
                        ),
                      ),
                      onPressed: _showChangeLocationDialog,
                      icon: const Icon(Icons.edit_location_alt_rounded,
                          size: 18, color: AppColors.accent),
                      label: const Text(
                        'Change / Select Living City & Ward',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.sm),

                    // Helpline & Portal Info
                    if (_hierarchy != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.2)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppSpacing.radiusSm),
                                ),
                              ),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Municipal Helpline: ${_hierarchy!.corporation.helpline}',
                                    ),
                                    backgroundColor: AppColors.chakraNavy,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.phone_in_talk_rounded,
                                  size: 16),
                              label: const Text(
                                'Helpline 1913',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.2)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppSpacing.radiusSm),
                                ),
                              ),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Official Portal: ${_hierarchy!.corporation.website}',
                                    ),
                                    backgroundColor: AppColors.chakraNavy,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.public_rounded, size: 16),
                              label: Text(
                                '${_hierarchy!.corporation.shortName} Portal',
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            ),
    );
  }

  /// Builds the content of the currently selected tab.
  Widget _buildCurrentTabContent() {
    if (_selectedTabIndex == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_hierarchy != null) ...[
            for (int i = 0; i < _hierarchy!.levels.length; i++) ...[
              _buildHierarchyCard(_hierarchy!.levels[i]),
              if (i < _hierarchy!.levels.length - 1)
                _buildConnectingArrow(),
            ],
          ],
          const SizedBox(height: AppSpacing.xl),
          _buildDisclaimerFootnote(),
          if (_hierarchy != null && _hierarchy!.nearbyOffices.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Divider(color: Colors.white.withValues(alpha: 0.12), height: 1),
            const SizedBox(height: AppSpacing.lg),
            _buildNearbyOfficesSection(),
          ],
        ],
      );
    } else if (_selectedTabIndex == 1) {
      return _buildHowItWorksTab();
    } else {
      return _buildMunicipalityLevelsTab();
    }
  }

  /// Disclaimer footnote for general administrative structure.
  Widget _buildDisclaimerFootnote() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: Colors.white.withValues(alpha: 0.6),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Expanded(
            child: Text(
              'This is a general administrative structure; the exact levels and titles vary by state and corporation.',
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Color(0xFFC5C9D3),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Interactive horizontal state switcher bar allowing quick exploration across Indian states.
  Widget _buildStateSelectorBar() {
    final activeState =
        _hierarchy?.corporation.state ?? _profile?.state ?? 'Tamil Nadu';
    final states = [
      'Tamil Nadu',
      'Andhra Pradesh',
      'Telangana',
      'Karnataka',
      'Maharashtra',
      'Delhi',
      'Kerala',
      'Gujarat',
      'West Bengal',
      'Uttar Pradesh',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  const Icon(Icons.public_rounded, size: 14, color: AppColors.accent),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Explore State Municipal Governance',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.8),
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _showChangeLocationDialog,
              child: const Text(
                'More Cities',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              // GPS Auto-detect pill
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Material(
                  color: AppColors.success.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: _isSecuringLocation ? null : _secureCurrentLocation,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isSecuringLocation)
                            const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: Colors.white,
                              ),
                            )
                          else
                            const Icon(
                              Icons.my_location_rounded,
                              size: 13,
                              color: Color(0xFF69F0AE),
                            ),
                          const SizedBox(width: 5),
                          const Text(
                            'Live GPS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ...states.map((st) {
                final isSelected = activeState.toLowerCase() ==
                        st.toLowerCase() ||
                    activeState.toLowerCase().contains(st.toLowerCase()) ||
                    st.toLowerCase().contains(activeState.toLowerCase());
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Material(
                    color: isSelected
                        ? AppColors.primary
                        : Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _switchToState(st),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            st,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  /// 3-tab segmented control for switching between Hierarchy, Working, and Municipality Levels.
  Widget _buildSectionTabs() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF161A22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton(
              index: 0,
              icon: Icons.account_tree_rounded,
              label: 'Hierarchy',
            ),
          ),
          Expanded(
            child: _buildTabButton(
              index: 1,
              icon: Icons.alt_route_rounded,
              label: 'How It Works',
            ),
          ),
          Expanded(
            child: _buildTabButton(
              index: 2,
              icon: Icons.layers_rounded,
              label: 'Levels',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTabIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: isSelected ? Colors.white : Colors.white60,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? Colors.white : Colors.white70,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// TAB 1: How Municipal Corporation Works (Governance, Dual Wing, 5-Step Resolution & SLA).
  Widget _buildHowItWorksTab() {
    final gov = _hierarchy?.governance ??
        MunicipalHierarchyService.getStateGovernance(
            _hierarchy?.corporation.state ?? 'Tamil Nadu');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Governance Overview Card
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF132038), Color(0xFF0C1527)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: const Color(0xFF263C65)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.gavel_rounded,
                        color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${gov.stateName} Urban Governance Model',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          gov.governingAct,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                gov.workingOverview,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Color(0xFFD4D8E2),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Divider(color: Colors.white.withValues(alpha: 0.1)),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  const Icon(Icons.shield_outlined,
                      size: 14, color: Colors.white70),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Department: ${gov.departmentName}',
                      style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        // Dual Wing Executive vs Council Breakdown
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: const Color(0xFF161A22),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.balance_rounded, size: 18, color: AppColors.accent),
                  SizedBox(width: 8),
                  Text(
                    'Dual-Wing Municipal Command Structure',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Legislative Wing
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Legislative Wing',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '• Mayor & Deputy Mayor\n• Municipal Council\n• Standing Committees\n• Ward Councillors',
                            style: TextStyle(
                                fontSize: 11, height: 1.4, color: Colors.white70),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Enacts bylaws, approves civic budgets, and shapes public policies.',
                            style: TextStyle(
                                fontSize: 10,
                                color: Colors.white54,
                                fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  // Executive Wing
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Executive Wing',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.success),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '• Commissioner (IAS)\n• Zonal Officers\n• Executive Engineers\n• Assistant Engineers & SIs',
                            style: TextStyle(
                                fontSize: 11, height: 1.4, color: Colors.white70),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Executes council decisions, manages engineering tenders & day-to-day operations.',
                            style: TextStyle(
                                fontSize: 10,
                                color: Colors.white54,
                                fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        // 5-Step Workflow Steps
        const Text(
          'Grievance Redressal Workflow & SLA',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'How civic grievances move from reporting to mandatory photographic sign-off:',
          style: TextStyle(fontSize: 12, color: Colors.white60),
        ),
        const SizedBox(height: AppSpacing.sm),

        ...gov.howItWorksSteps.map((step) => _buildWorkingStepCard(step)),
      ],
    );
  }

  Widget _buildWorkingStepCard(MunicipalWorkingStep step) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFF161A22),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF671F), Color(0xFFE0530C)],
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Center(
              child: Text(
                '${step.stepNumber}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        step.title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Icon(step.icon, size: 16, color: AppColors.accent),
                  ],
                ),
                const SizedBox(height: 3),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Actor: ${step.actor}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  step.description,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: Color(0xFFCBD0DD),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// TAB 2: State Municipality Levels & Tiers.
  Widget _buildMunicipalityLevelsTab() {
    final gov = _hierarchy?.governance ??
        MunicipalHierarchyService.getStateGovernance(
            _hierarchy?.corporation.state ?? 'Tamil Nadu');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Intro Banner
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF132038), Color(0xFF0C1527)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: const Color(0xFF263C65)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.layers_rounded,
                      color: AppColors.accent, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      '${gov.stateName} Urban Local Body Tiers',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'In accordance with the 74th Constitutional Amendment Act, local bodies in this state are tiered into statutory levels based on population, urbanization, and annual municipal revenue:',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: Color(0xFFCBD0DD),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        ...gov.municipalityLevels.map((lvl) => _buildMunicipalityLevelCard(lvl)),
      ],
    );
  }

  Widget _buildMunicipalityLevelCard(MunicipalityLevelInfo level) {
    Color tierColor;
    if (level.tierLevel == 1) {
      tierColor = const Color(0xFF1B3B6F); // Deep Chakra Navy
    } else if (level.tierLevel == 2) {
      tierColor = const Color(0xFF1E5A8A); // Civic Blue
    } else if (level.tierLevel == 3) {
      tierColor = const Color(0xFF0D9488); // Teal
    } else if (level.tierLevel == 4) {
      tierColor = const Color(0xFFEA580C); // Saffron Amber
    } else {
      tierColor = const Color(0xFF15803D); // Forest Green
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFF161A22),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: 10),
            decoration: BoxDecoration(
              color: tierColor,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppSpacing.radiusMd - 1)),
            ),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Tier ${level.tierLevel}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        level.levelName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        level.localName,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFFD1B3),
                        ),
                      ),
                    ],
                  ),
                ),
                if (level.countInState != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      level.countInState!,
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),

          // Details Body
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Criteria
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.straighten_rounded,
                        size: 14, color: AppColors.accent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Criteria: ${level.criteria}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Administrative & Elected Heads
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Administrative Head',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.white54,
                                  fontWeight: FontWeight.w600),
                            ),
                            Text(
                              level.administrativeHead,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 26, color: Colors.white12),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Elected Head',
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.white54,
                                  fontWeight: FontWeight.w600),
                            ),
                            Text(
                              level.electedHead,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.sm),

                // Core Responsibilities
                const Text(
                  'Core Municipal Functions:',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white70),
                ),
                const SizedBox(height: 4),
                ...level.responsibilities.map(
                  (resp) => Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ',
                            style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold)),
                        Expanded(
                          child: Text(
                            resp,
                            style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFCBD0DD),
                                height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Secured Location & Assigned Corporation Status Strip.
  Widget _buildSecuredLocationBadge() {
    final hasSecuredGps =
        _profile?.isLocationSecured == true || _profile?.latitude != null;

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: hasSecuredGps
              ? AppColors.success.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasSecuredGps
                ? AppColors.success.withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasSecuredGps
                  ? Icons.location_on_rounded
                  : Icons.location_searching_rounded,
              color: hasSecuredGps ? AppColors.success : Colors.white70,
              size: 16,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _hierarchy != null
                    ? '${_hierarchy!.corporation.shortName} • ${_hierarchy!.assignedWard} (${_hierarchy!.formattedDistance})'
                    : 'Locating nearby Municipal Corporation...',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: hasSecuredGps ? Colors.white : Colors.white70,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Transient status or error banner.
  Widget _buildStatusNotice() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _hasError
            ? AppColors.error.withValues(alpha: 0.15)
            : AppColors.success.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(
          color: _hasError
              ? AppColors.error.withValues(alpha: 0.5)
              : AppColors.success.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _hasError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            color: _hasError ? AppColors.error : AppColors.success,
            size: 18,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              _statusMessage!,
              style: TextStyle(
                fontSize: 12,
                color: _hasError ? const Color(0xFFFF8A80) : const Color(0xFFB9F6CA),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Card representing each tier in the hierarchy, styled after the provided reference.
  Widget _buildHierarchyCard(HierarchyLevel level) {
    final isExpanded = _expandedLevelIndex == level.levelIndex;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _expandedLevelIndex = isExpanded ? null : level.levelIndex;
          });
        },
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: level.cardColor,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: isExpanded
                  ? AppColors.primaryLight
                  : Colors.white.withValues(alpha: 0.12),
              width: isExpanded ? 1.6 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Main Card Header matching the layout in image
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md + 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Main Title (e.g. State Government, Municipal Corporation)
                    Text(
                      level.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Subtitle / Standard Role (e.g. Municipal Administration Department)
                    Text(
                      level.standardRole,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),

              // Expandable Detail Drawer for Citizen's Assigned Jurisdiction
              if (isExpanded) ...[
                Divider(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.15),
                ),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(AppSpacing.radiusMd),
                      bottomRight: Radius.circular(AppSpacing.radiusMd),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow(
                        icon: Icons.verified_rounded,
                        label: 'Assigned Entity',
                        value: level.assignedEntity,
                        accentColor: AppColors.primaryLight,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _buildDetailRow(
                        icon: Icons.person_pin_rounded,
                        label: 'Authority / Officers',
                        value: level.officerInCharge,
                      ),
                      if (level.jurisdictionScope != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        _buildDetailRow(
                          icon: Icons.map_rounded,
                          label: 'Jurisdiction Scope',
                          value: level.jurisdictionScope!,
                        ),
                      ],
                      if (level.contactInfo != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        _buildDetailRow(
                          icon: Icons.contact_phone_rounded,
                          label: 'Official Contact',
                          value: level.contactInfo!,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Informational row inside the expanded card view.
  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? accentColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 15,
          color: accentColor ?? Colors.white70,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 12, height: 1.4),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: TextStyle(
                    color: accentColor ?? Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Centered connecting arrow ↓ matching the image diagram.
  Widget _buildConnectingArrow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Center(
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Text(
              '↓',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white70,
                height: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Section displaying all authentic nearby municipal offices and ward secretariats.
  Widget _buildNearbyOfficesSection() {
    if (_hierarchy == null || _hierarchy!.nearbyOffices.isEmpty) {
      return const SizedBox.shrink();
    }

    final query = _officeSearchController.text.trim().toLowerCase();
    final allOffices = _hierarchy!.nearbyOffices;
    final filtered = allOffices.where((office) {
      if (_selectedOfficeFilter != null && office.type != _selectedOfficeFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchesName = office.name.toLowerCase().contains(query);
        final matchesAddress = office.address.toLowerCase().contains(query);
        final matchesOfficer = office.officerInCharge.toLowerCase().contains(query);
        final matchesServices = office.services.any((s) => s.toLowerCase().contains(query));
        return matchesName || matchesAddress || matchesOfficer || matchesServices;
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section Header
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.account_balance_rounded, size: 18, color: AppColors.primaryLight),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Expanded(
              child: Text(
                'Nearby Municipal Offices & Secretariats',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Physical municipal administrative offices, ward secretariats, and public grievance desks near your secured living location (${_hierarchy!.corporation.city}).',
          style: TextStyle(
            fontSize: 12,
            height: 1.35,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Search Field
        TextField(
          controller: _officeSearchController,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 13, color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search by office, ward, officer, or service...',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 13),
            prefixIcon: Icon(Icons.search_rounded, size: 18, color: Colors.white.withValues(alpha: 0.6)),
            suffixIcon: _officeSearchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 16, color: Colors.white70),
                    onPressed: () {
                      _officeSearchController.clear();
                      setState(() {});
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: const BorderSide(color: AppColors.primaryLight),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        // Filter Pills
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Material(
                color: _selectedOfficeFilter == null
                    ? AppColors.primaryLight.withValues(alpha: 0.25)
                    : Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => _selectedOfficeFilter = null),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _selectedOfficeFilter == null
                            ? AppColors.primaryLight
                            : Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_selectedOfficeFilter == null) ...[
                          const Icon(Icons.check_rounded, size: 14, color: AppColors.primaryLight),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          'All Offices (${allOffices.length})',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _selectedOfficeFilter == null
                                ? AppColors.primaryLight
                                : Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ...MunicipalOfficeType.values.map((type) {
                final isSelected = _selectedOfficeFilter == type;
                final count = allOffices.where((o) => o.type == type).length;
                if (count == 0) return const SizedBox.shrink();

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Material(
                    color: isSelected
                        ? type.accentColor.withValues(alpha: 0.32)
                        : Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => setState(() {
                        _selectedOfficeFilter = isSelected ? null : type;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? type.accentColor
                                : Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              type.icon,
                              size: 14,
                              color: isSelected ? Colors.white : type.accentColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${type.displayName} ($count)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Office Cards
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: const Center(
              child: Text(
                'No matching municipal offices found.',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
          )
        else
          for (final office in filtered) ...[
            _buildNearbyOfficeCard(office),
            const SizedBox(height: AppSpacing.sm + 2),
          ],
      ],
    );
  }

  /// Interactive card for an individual nearby municipal office.
  Widget _buildNearbyOfficeCard(NearbyMunicipalOffice office) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF161922),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with Office Title & Distance Pill
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: office.type.accentColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    border: Border.all(color: office.type.accentColor.withValues(alpha: 0.4)),
                  ),
                  child: Icon(office.type.icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        office.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        office.type.displayName,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: office.type.accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.navigation_rounded, size: 11, color: AppColors.success),
                      const SizedBox(width: 4),
                      Text(
                        office.formattedDistance,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),

          // Body with Address, Officer & Timings
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Address Row with Copy Button
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.place_outlined, size: 16, color: Colors.white70),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        office.address,
                        style: const TextStyle(fontSize: 12, color: Color(0xFFE2E8F0), height: 1.35),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 14, color: Colors.white60),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Copy address',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: office.address));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Address copied: ${office.name}'),
                            backgroundColor: AppColors.success,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Officer In Charge
                Row(
                  children: [
                    const Icon(Icons.person_pin_circle_outlined, size: 16, color: Colors.white70),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        office.officerInCharge,
                        style: const TextStyle(fontSize: 12, color: Color(0xFFCBD5E1), fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Timings
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 16, color: Colors.white70),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        office.timing,
                        style: const TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // Key Services Chips
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: office.services.map((service) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: Text(
                        service,
                        style: const TextStyle(fontSize: 10, color: Color(0xFFCBD5E1)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),

                // Action Buttons: Directions & Call Helpline
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusSm)),
                        ),
                        icon: const Icon(Icons.phone_in_talk_rounded, size: 15),
                        label: const Text('Call Office', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        onPressed: () => _showCallDialog(office),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusSm)),
                        ),
                        icon: const Icon(Icons.directions_rounded, size: 16),
                        label: const Text('Get Directions', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        onPressed: () => _launchOfficeDirections(office),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _buildCleanHierarchyOfficeQuery(NearbyMunicipalOffice office) {
    final city = _hierarchy?.corporation.city ?? '';
    final state = _hierarchy?.corporation.state ?? 'India';
    final place = [
      if (city.isNotEmpty) city,
      if (state.isNotEmpty) state,
    ].join(', ');

    switch (office.type) {
      case MunicipalOfficeType.headquarters:
        return '${_hierarchy?.corporation.name ?? "Municipal Office"}, $place';
      case MunicipalOfficeType.zonalOffice:
        return (_hierarchy?.corporation.id.startsWith('panchayat_') == true)
            ? 'Mandal Parishad Tahsildar Office, $place'
            : 'Zonal Municipal Office, $place';
      case MunicipalOfficeType.circleOffice:
        return 'Municipal Circle Office, $place';
      case MunicipalOfficeType.wardOffice:
        return 'Ward Secretariat, $place';
      case MunicipalOfficeType.panchayatOffice:
        return 'Gram Panchayat Office, $place';
    }
  }

  Future<void> _launchOfficeDirections(NearbyMunicipalOffice office) async {
    final corp = _hierarchy?.corporation;
    final isKnownCorpHq = office.id == 'office_corp_hq' &&
        corp != null &&
        !corp.id.startsWith('muni_') &&
        !corp.id.startsWith('panchayat_');
    final useCoords = office.hasVerifiedCoordinates || isKnownCorpHq;
    final opened = await MapNavigationService.openGoogleMapsDirections(
      destinationLat: office.latitude,
      destinationLon: office.longitude,
      destinationLabel: office.name,
      destinationQuery: useCoords ? null : _buildCleanHierarchyOfficeQuery(office),
    );
    if (!opened && mounted) {
      _showDirectionsDialog(office);
    }
  }

  void _showDirectionsDialog(NearbyMunicipalOffice office) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E222D),
        title: Row(
          children: [
            const Icon(Icons.navigation_rounded, color: AppColors.primaryLight, size: 22),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Directions & Map Info',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              office.name,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text(
              '${office.type.displayName} • ${office.formattedDistance}',
              style: const TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.place_rounded, size: 16, color: Colors.white70),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          office.address,
                          style: const TextStyle(fontSize: 12, color: Color(0xFFE2E8F0)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.my_location_rounded, size: 16, color: Colors.white70),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'GPS: ${office.latitude.toStringAsFixed(4)}° N, ${office.longitude.toStringAsFixed(4)}° E',
                          style: const TextStyle(fontSize: 11, color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(
                text: '${office.name}\n${office.address}\nGPS: ${office.latitude}, ${office.longitude}',
              ));
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Coordinates and address copied to clipboard!'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            child: const Text('Copy Info', style: TextStyle(color: Colors.white70)),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            icon: const Icon(Icons.map_rounded, size: 16),
            label: const Text('Open Google Maps'),
            onPressed: () {
              Navigator.of(context).pop();
              _launchOfficeDirections(office);
            },
          ),
        ],
      ),
    );
  }

  void _showCallDialog(NearbyMunicipalOffice office) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E222D),
        title: Row(
          children: [
            const Icon(Icons.phone_in_talk_rounded, color: AppColors.primaryLight, size: 22),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Contact Municipal Office',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              office.name,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 2),
            Text(
              office.officerInCharge,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.phone_android_rounded, size: 18, color: AppColors.success),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          office.phoneNumber,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.schedule_rounded, size: 14, color: Colors.white60),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          office.timing,
                          style: const TextStyle(fontSize: 11, color: Colors.white60),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.success),
            icon: const Icon(Icons.call_rounded, size: 16),
            label: const Text('Call Now'),
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Calling ${office.name}: ${office.phoneNumber}'),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showChangeLocationDialog() {
    final cityCtrl = TextEditingController(
      text: _hierarchy?.corporation.city ?? _profile?.city ?? '',
    );
    final wardCtrl = TextEditingController(
      text: _hierarchy?.assignedWard ?? _profile?.ward ?? '',
    );
    bool isSaving = false;

    final popularCities = [
      'Chennai',
      'Coimbatore',
      'Madurai',
      'Tiruchirappalli',
      'Salem',
      'Tirunelveli',
      'Bengaluru',
      'Hyderabad',
      'Vijayawada',
      'Visakhapatnam',
      'Mumbai',
      'Pune',
      'Delhi',
      'Kolkata',
      'Lucknow',
      'Jaipur',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF16191E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: AppSpacing.lg,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.lg,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.location_city_rounded,
                            color: AppColors.accent, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Select Living City & Ward',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded,
                          color: Colors.white70),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Set your authentic living city or municipality to attach your local municipal corporation, ward secretariat, and zonal grievance desk.',
                  style: TextStyle(
                      fontSize: 12, color: Colors.white60, height: 1.4),
                ),
                const SizedBox(height: AppSpacing.md),

                // Quick City Chips
                const Text(
                  'Quick Select Popular Cities',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: popularCities.map((c) {
                    final isSelected =
                        cityCtrl.text.trim().toLowerCase() == c.toLowerCase();
                    return Material(
                      color: isSelected
                          ? AppColors.primary
                          : Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          setModalState(() {
                            cityCtrl.text = c;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            c,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: AppSpacing.md),

                // Custom City Input
                TextField(
                  controller: cityCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'City, Town, or Municipality Name',
                    labelStyle:
                        const TextStyle(color: Colors.white60, fontSize: 13),
                    hintText: 'e.g. Vijayawada, Tirupati, Pune',
                    hintStyle:
                        const TextStyle(color: Colors.white30, fontSize: 12),
                    prefixIcon: const Icon(Icons.apartment_rounded,
                        color: AppColors.primary, size: 20),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    enabledBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),

                const SizedBox(height: AppSpacing.sm),

                // Ward / Locality Input
                TextField(
                  controller: wardCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'Ward / Locality / Neighborhood',
                    labelStyle:
                        const TextStyle(color: Colors.white60, fontSize: 13),
                    hintText: 'e.g. Ward 14, MVP Colony, Benz Circle',
                    hintStyle:
                        const TextStyle(color: Colors.white30, fontSize: 12),
                    prefixIcon: const Icon(Icons.pin_drop_rounded,
                        color: AppColors.accent, size: 20),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    enabledBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm),
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm),
                      borderSide: const BorderSide(color: AppColors.accent),
                    ),
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),

                // Save button
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusSm),
                      ),
                    ),
                    icon: isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_rounded, size: 18),
                    label: Text(
                      isSaving
                          ? 'Updating...'
                          : 'Set Living City & Update Jurisdiction',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            final chosenCity = cityCtrl.text.trim();
                            if (chosenCity.isEmpty) return;

                            setModalState(() => isSaving = true);
                            final messenger = ScaffoldMessenger.of(context);
                            final navigator = Navigator.of(ctx);
                            try {
                              final user = _getCurrentUser();
                              final result = await _hierarchyService
                                  .setCustomUserLocation(
                                city: chosenCity,
                                ward: wardCtrl.text.trim().isNotEmpty
                                    ? wardCtrl.text.trim()
                                    : null,
                                currentProfile: _profile,
                                uid: user?.uid,
                              );

                              if (mounted) {
                                setState(() {
                                  _profile = result.profile;
                                  _hierarchy = result.hierarchy;
                                  _statusMessage =
                                      'Location set to ${result.hierarchy.corporation.name} (${result.hierarchy.assignedWard})';
                                  _hasError = false;
                                });
                                navigator.pop();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Connected to ${result.hierarchy.corporation.name} (${result.hierarchy.assignedWard})',
                                    ),
                                    backgroundColor: AppColors.success,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            } catch (_) {
                              setModalState(() => isSaving = false);
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
