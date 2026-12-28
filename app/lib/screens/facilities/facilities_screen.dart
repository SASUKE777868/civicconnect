import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../models/civic_facility.dart';
import '../../services/app_translations.dart';
import '../../services/facility_service.dart';
import '../../services/location_service.dart';
import '../../services/map_navigation_service.dart';

class FacilitiesScreen extends StatefulWidget {
  const FacilitiesScreen({super.key, this.facilityService});

  final FacilityService? facilityService;

  @override
  State<FacilitiesScreen> createState() => _FacilitiesScreenState();
}

class _FacilitiesScreenState extends State<FacilitiesScreen> {
  late final FacilityService _facilityService;
  FacilityCategory? _selectedCategory;
  final _searchController = TextEditingController();
  List<CivicFacility> _facilities = [];
  bool _isLoading = true;
  bool _isRefreshingLocation = false;
  MapTravelMode _selectedTravelMode = MapTravelMode.driving;

  @override
  void initState() {
    super.initState();
    _facilityService = widget.facilityService ?? FacilityService();
    _loadFacilities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFacilities({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      setState(() => _isLoading = true);
    }
    final results = await _facilityService.getFacilities(
      categoryFilter: _selectedCategory,
      searchQuery: _searchController.text,
      forceRefresh: forceRefresh,
    );
    if (mounted) {
      setState(() {
        _facilities = results;
        _isLoading = false;
        _isRefreshingLocation = false;
      });
    }
  }

  Future<void> _refreshLocation() async {
    setState(() => _isRefreshingLocation = true);
    await _loadFacilities(forceRefresh: true);
  }

  void _onCategorySelected(FacilityCategory? cat) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedCategory = (_selectedCategory == cat) ? null : cat;
    });
    _loadFacilities();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() => _selectedCategory = null);
    _loadFacilities();
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('$label copied: $text')),
          ],
        ),
        backgroundColor: AppColors.chakraNavy,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = _facilityService.lastKnownLocation;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refreshLocation,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            _buildHeroAppBar(loc),
            SliverToBoxAdapter(child: _buildSearchAndFilters()),
            if (!_isLoading &&
                _selectedCategory == null &&
                _searchController.text.trim().isEmpty)
              SliverToBoxAdapter(child: _buildEmergencyHelplineStrip()),
            if (_isLoading)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildSkeletonCard(),
                    childCount: 4,
                  ),
                ),
              )
            else if (_facilities.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(),
              )
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_facilities.length} ${_facilities.length == 1 ? 'Office' : 'Offices & Centres'} Nearby',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.2,
                        ),
                      ),
                      if (_selectedCategory != null ||
                          _searchController.text.trim().isNotEmpty)
                        GestureDetector(
                          onTap: _resetFilters,
                          child: Text(
                            'facilities_clear_filters'.tr,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xxs,
                  AppSpacing.md,
                  AppSpacing.xxl,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final fac = _facilities[index];
                      final isNearest = index == 0 &&
                          _selectedCategory == null &&
                          _searchController.text.trim().isEmpty;
                      return _buildFacilityCard(fac, loc, isNearest: isNearest);
                    },
                    childCount: _facilities.length,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeroAppBar(GpsLocationResult? loc) {
    final bool isDisabled = loc?.isLocationDisabled ?? false;
    final bool isDenied = loc?.isPermissionDenied ?? false;
    final bool isApprox = loc != null && (isDisabled || isDenied || loc.isMockOrFallback);

    final Color statusColor = loc == null
        ? Colors.white70
        : (isDisabled || isDenied
            ? const Color(0xFFFF8A80)
            : (isApprox ? const Color(0xFFFFD54F) : const Color(0xFF69F0AE)));

    final String statusLabel = loc == null
        ? 'LOCATING...'
        : (isDisabled
            ? 'GPS OFF'
            : (isDenied
                ? 'NO PERMISSION'
                : (isApprox ? 'APPROXIMATE' : 'GPS VERIFIED • ${loc.formattedAccuracy}')));

    final String primaryPlace = loc != null
        ? ((loc.suburb != null && loc.suburb!.isNotEmpty)
            ? '${loc.suburb}, ${loc.city ?? ""}'
            : (loc.city ?? 'Detecting Area'))
        : 'Acquiring live GPS fix...';

    final String secondaryPlace = loc == null
        ? 'Checking device GPS & OpenStreetMap'
        : (isDisabled
            ? 'Device GPS is turned off — tap Enable GPS for exact offices'
            : (isDenied
                ? 'Location permission denied — tap Settings to allow access'
                : '${loc.district ?? ""}, ${loc.state ?? ""}${(loc.pincode != null && loc.pincode!.isNotEmpty) ? " • ${loc.pincode}" : ""}'));

    return SliverAppBar(
      expandedHeight: 132,
      pinned: true,
      elevation: 0,
      backgroundColor: AppColors.chakraNavy,
      foregroundColor: Colors.white,
      title: Row(
        children: [
          const Icon(Icons.account_balance_rounded, size: 20, color: Color(0xFFFF9933)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'facilities_title'.tr,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Refresh GPS',
          onPressed: _isRefreshingLocation ? null : _refreshLocation,
          icon: _isRefreshingLocation
              ? const CupertinoActivityIndicator(color: Colors.white)
              : const Icon(Icons.my_location_rounded, color: Colors.white),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(gradient: AppColors.ashokaHeroGradient),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                48,
                AppSpacing.md,
                6,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.18),
                          Colors.white.withValues(alpha: 0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                        width: 1.1,
                      ),
                    ),
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: statusColor,
                          ),
                        ),
                        if (loc?.isGramPanchayat == true) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.accentLight.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'PANCHAYAT',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (loc != null && (isDisabled || isDenied))
                          GestureDetector(
                            onTap: () {
                              if (isDisabled) {
                                LocationService().openLocationSettings();
                              } else {
                                LocationService().openAppSettings();
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                isDisabled ? 'Enable GPS' : 'Settings',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          )
                        else if (loc != null)
                          GestureDetector(
                            onTap: () => _copyToClipboard(
                              loc.formattedCoordinates,
                              'GPS coordinates',
                            ),
                            child: Text(
                              loc.formattedCoordinates,
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.white.withValues(alpha: 0.72),
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      primaryPlace,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      secondaryPlace,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: AppColors.chakraNavy.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _loadFacilities(),
              decoration: InputDecoration(
                hintText: 'facilities_search_hint'.tr,
                hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.chakraNavy,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _loadFacilities();
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildCategoryPill(
                  label: 'facilities_all'.tr,
                  icon: Icons.apps_rounded,
                  color: AppColors.chakraNavy,
                  selected: _selectedCategory == null,
                  onTap: () => _onCategorySelected(null),
                ),
                ...FacilityCategory.values.map((cat) {
                  return _buildCategoryPill(
                    label: cat.displayName,
                    icon: cat.icon,
                    color: cat.accentColor,
                    selected: _selectedCategory == cat,
                    onTap: () => _onCategorySelected(cat),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPill({
    required String label,
    required IconData icon,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? color : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              border: Border.all(
                color: selected ? color : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: selected ? Colors.white : color,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencyHelplineStrip() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primaryContainer.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            const Icon(Icons.support_agent_rounded, size: 18, color: AppColors.primaryDark),
            const SizedBox(width: 8),
            Text(
              'facilities_quick_helplines'.tr,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildHelplineChip('Civic 1913', '1913'),
                    const SizedBox(width: 6),
                    _buildHelplineChip('Emergency 112', '112'),
                    const SizedBox(width: 6),
                    _buildHelplineChip('Health 108', '108'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHelplineChip(String label, String number) {
    return GestureDetector(
      onTap: () => _copyToClipboard(number, label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.chakraNavy,
          ),
        ),
      ),
    );
  }

  Widget _buildFacilityCard(
    CivicFacility fac,
    GpsLocationResult? loc, {
    bool isNearest = false,
  }) {
    final String? distanceText = loc != null
        ? fac.formattedDistance(loc.latitude, loc.longitude).replaceAll(' away', '')
        : null;
    final bool isOsmVerified = fac.id.startsWith('osm_');
    final previewServices = fac.servicesOffered.take(2).toList();
    final extraServicesCount = fac.servicesOffered.length - previewServices.length;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: isNearest
              ? AppColors.accent.withValues(alpha: 0.45)
              : AppColors.border,
          width: isNearest ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.chakraNavy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          onTap: () => _showFacilityDetailsSheet(fac, loc),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isNearest || isOsmVerified) ...[
                  Row(
                    children: [
                      if (isNearest)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.accentContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.near_me_rounded, size: 11, color: AppColors.accentDark),
                              const SizedBox(width: 4),
                              Text(
                                'facilities_nearest_badge'.tr,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.accentDark,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (isNearest && isOsmVerified) const SizedBox(width: 6),
                      if (isOsmVerified)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.infoContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified_rounded, size: 11, color: AppColors.chakraNavy),
                              const SizedBox(width: 4),
                              Text(
                                'facilities_verified_map'.tr,
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.chakraNavy,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: fac.category.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        fac.category.icon,
                        color: fac.category.accentColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fac.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            fac.category.displayName,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: fac.category.accentColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (distanceText != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.chakraNavy,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.navigation_rounded,
                              size: 11,
                              color: Color(0xFFFF9933),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              distanceText,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 15, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        fac.address,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 15, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        fac.timing,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (previewServices.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ...previewServices.map(
                        (s) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            s,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      if (extraServicesCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '+$extraServicesCount more',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.chakraNavy,
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.phone_in_talk_outlined, size: 16),
                        label: Text(
                          fac.phoneNumber,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () => _copyToClipboard(fac.phoneNumber, 'Helpline'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.chakraNavy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.directions_rounded, size: 16),
                        label: Text(
                          'facilities_directions'.tr,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        onPressed: () => _openGoogleMaps(fac, loc),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _buildCleanOfficeSearchQuery(CivicFacility fac, GpsLocationResult? loc) {
    final city = (loc?.city ?? '').trim();
    final suburb = (loc?.suburb ?? '').trim();
    final state = (loc?.state ?? 'India').trim();
    final place = [
      if (suburb.isNotEmpty && suburb != city) suburb,
      if (city.isNotEmpty) city,
      if (state.isNotEmpty) state,
    ].join(', ');

    switch (fac.category) {
      case FacilityCategory.municipalityHq:
        return 'Municipal Office, $place';
      case FacilityCategory.wardOffice:
        return 'Ward Secretariat, $place';
      case FacilityCategory.panchayatOffice:
        return 'Gram Panchayat Office, $place';
      case FacilityCategory.healthCentre:
        return 'Government Hospital, $place';
      case FacilityCategory.wasteManagement:
        return 'Municipal Office Sanitation, $place';
      case FacilityCategory.waterBoard:
        return 'Water Supply Office, $place';
      case FacilityCategory.emergency:
        return 'Fire Station, $place';
    }
  }

  Future<void> _openGoogleMaps(CivicFacility fac, GpsLocationResult? loc) async {
    HapticFeedback.lightImpact();
    final isVerifiedCoords = fac.id.startsWith('osm_');
    final useLiveOrigin = loc != null && !loc.isMockOrFallback && !loc.isLocationDisabled;
    final opened = await MapNavigationService.openGoogleMapsDirections(
      destinationLat: fac.latitude,
      destinationLon: fac.longitude,
      originLat: useLiveOrigin ? loc.latitude : null,
      originLon: useLiveOrigin ? loc.longitude : null,
      destinationLabel: fac.name,
      destinationQuery: isVerifiedCoords ? null : _buildCleanOfficeSearchQuery(fac, loc),
      travelMode: _selectedTravelMode,
    );
    if (!opened && mounted) {
      _copyToClipboard(
        '${fac.latitude.toStringAsFixed(5)}, ${fac.longitude.toStringAsFixed(5)}',
        'Navigation coordinates',
      );
    }
  }

  Future<void> _openGoogleMapsPin(CivicFacility fac, GpsLocationResult? loc) async {
    HapticFeedback.lightImpact();
    final isVerifiedCoords = fac.id.startsWith('osm_');
    final opened = await MapNavigationService.openGoogleMapsPin(
      latitude: fac.latitude,
      longitude: fac.longitude,
      label: fac.name,
      query: isVerifiedCoords ? null : _buildCleanOfficeSearchQuery(fac, loc),
    );
    if (!opened && mounted) {
      _copyToClipboard(
        '${fac.latitude.toStringAsFixed(5)}, ${fac.longitude.toStringAsFixed(5)}',
        'Map coordinates',
      );
    }
  }

  void _showFacilityDetailsSheet(CivicFacility fac, GpsLocationResult? loc) {
    final coords = '${fac.latitude.toStringAsFixed(5)}, ${fac.longitude.toStringAsFixed(5)}';
    final dist = loc != null ? fac.formattedDistance(loc.latitude, loc.longitude) : null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: fac.category.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        fac.category.icon,
                        color: fac.category.accentColor,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fac.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dist != null
                                ? '${fac.category.displayName} • $dist'
                                : fac.category.displayName,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: fac.category.accentColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDetailRow(
                  Icons.place_outlined,
                  'Address',
                  fac.address,
                  onCopy: () => _copyToClipboard(fac.address, 'Address'),
                ),
                const SizedBox(height: 10),
                _buildDetailRow(
                  Icons.gps_fixed_rounded,
                  'Map Coordinates',
                  coords,
                  onCopy: () => _copyToClipboard(coords, 'Coordinates'),
                ),
                const SizedBox(height: 10),
                _buildDetailRow(Icons.schedule_rounded, 'Working Hours', fac.timing),
                if (fac.officerInCharge != null) ...[
                  const SizedBox(height: 10),
                  _buildDetailRow(
                    Icons.badge_outlined,
                    'Officer in Charge',
                    fac.officerInCharge!,
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'facilities_available_services'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: fac.servicesOffered.map((service) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        service,
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                StatefulBuilder(
                  builder: (context, setSheetState) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Navigation Travel Mode',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: MapTravelMode.values.map((mode) {
                            final isSelected = _selectedTravelMode == mode;
                            return ChoiceChip(
                              avatar: Icon(
                                mode.icon,
                                size: 15,
                                color: isSelected ? Colors.white : AppColors.primaryDark,
                              ),
                              label: Text(
                                mode.label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected ? Colors.white : AppColors.primaryDark,
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: AppColors.primaryDark,
                              backgroundColor: AppColors.primaryContainer,
                              side: BorderSide.none,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setSheetState(() => _selectedTravelMode = mode);
                                setState(() => _selectedTravelMode = mode);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _openGoogleMapsPin(fac, loc);
                        },
                        icon: const Icon(Icons.pin_drop_rounded, size: 16),
                        label: const Text('View Pin'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _openGoogleMaps(fac, loc);
                        },
                        icon: const Icon(Icons.map_rounded, size: 16),
                        label: const Text('Google Maps'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value, {
    VoidCallback? onCopy,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.chakraNavy),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        if (onCopy != null)
          IconButton(
            tooltip: 'Copy $label',
            icon: const Icon(Icons.copy_rounded, size: 16, color: AppColors.primary),
            onPressed: onCopy,
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(4),
          ),
      ],
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 14,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 10,
                      width: 120,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 11,
            width: 220,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 36,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_off_rounded,
                size: 40,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'facilities_empty_title'.tr,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'facilities_empty_desc'.tr,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _resetFilters,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text('facilities_show_all'.tr),
              style: FilledButton.styleFrom(backgroundColor: AppColors.chakraNavy),
            ),
          ],
        ),
      ),
    );
  }
}
