import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../services/app_translations.dart';
import '../services/civic_ai.dart';
import '../services/connectivity_service.dart';
import '../services/language_service.dart';
import '../services/location_service.dart';
import '../widgets/liquid_glass.dart';
import 'facilities/facilities_screen.dart';
import 'home/home_screen.dart';
import 'profile/profile_screen.dart';
import 'report/register_complaint_screen.dart';
import 'reports/my_reports_screen.dart';

/// MainScaffold houses the Eco-Green Option 4 bottom navigation:
/// 0: Home | 1: Services | Center (+): Report | 2: Reports | 3: Profile
class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;
  bool _isOrbPressed = false;

  @override
  void initState() {
    super.initState();
    // Silently pre-warm high-precision GPS and the 10k-sample CivicAI ML model on startup
    LocationService.warmUp();
    CivicAI.instance.ensureReady();
  }

  void _openReportFlow() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 180),
        reverseTransitionDuration: const Duration(milliseconds: 150),
        pageBuilder: (_, _, _) => const RegisterComplaintScreen(),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.08),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _onTabTapped(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LanguageService.instance,
      builder: (context, _) {
        final currentLang = LanguageService.instance.currentLanguageCode;
        final List<Widget> pages = [
          HomeScreen(
            key: ValueKey('home_$currentLang'),
            onNavigateToReport: _openReportFlow,
            onNavigateToReports: () => _onTabTapped(2),
            onNavigateToServices: () => _onTabTapped(1),
          ),
          FacilitiesScreen(
            key: ValueKey('services_$currentLang'),
          ),
          MyReportsScreen(
            key: ValueKey('reports_$currentLang'),
            onNavigateToReport: _openReportFlow,
          ),
          ProfileScreen(
            key: ValueKey('profile_$currentLang'),
          ),
        ];

        return Scaffold(
          extendBody: true,
          body: Column(
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: ConnectivityService.instance.isOnlineNotifier,
                builder: (context, isOnline, _) {
                  if (isOnline) return const SizedBox.shrink();
                  return SafeArea(
                    bottom: false,
                    child: Container(
                      width: double.infinity,
                      color: AppColors.errorContainer,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 16,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'offline_banner'.tr,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () {
                              ConnectivityService.instance.checkReachability();
                            },
                            child: Text(
                              'retry'.tr,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.025),
                          end: Offset.zero,
                        ).animate(animation),
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.985, end: 1.0).animate(animation),
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey<int>(_currentIndex),
                    child: pages[_currentIndex],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildEcoBottomBar(),
        );
      },
    );
  }

  Widget _buildEcoBottomBar() {
    return SafeArea(
      top: false,
      child: LiquidGlassContainer(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        borderRadius: 32,
        blurSigma: 28,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              _buildNavItem(
                index: 0,
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'nav_home'.tr,
              ),
              _buildNavItem(
                index: 1,
                icon: Icons.location_city_outlined,
                activeIcon: Icons.location_city_rounded,
                label: 'Services',
              ),
              // Center Luminous Liquid Glass (+) Orb
              Expanded(
                child: Center(
                  child: GestureDetector(
                    onTapDown: (_) => setState(() => _isOrbPressed = true),
                    onTapUp: (_) => setState(() => _isOrbPressed = false),
                    onTapCancel: () => setState(() => _isOrbPressed = false),
                    onTap: _openReportFlow,
                    child: Semantics(
                      button: true,
                      label: 'nav_report'.tr,
                      child: AnimatedScale(
                        scale: _isOrbPressed ? 0.88 : 1.0,
                        duration: const Duration(milliseconds: 140),
                        curve: Curves.easeOutBack,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF4ADE80),
                                AppColors.primary,
                                AppColors.primaryDark,
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.80),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.42),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _buildNavItem(
                index: 2,
                icon: Icons.assignment_outlined,
                activeIcon: Icons.assignment_rounded,
                label: 'nav_my_reports'.tr,
              ),
              _buildNavItem(
                index: 3,
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'nav_profile'.tr,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final bool isSelected = _currentIndex == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _onTabTapped(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: isSelected
                ? AppColors.primaryContainer.withValues(alpha: 0.72)
                : Colors.transparent,
            border: isSelected
                ? Border.all(
                    color: Colors.white.withValues(alpha: 0.90),
                    width: 1.1,
                  )
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.12 : 1.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                child: Icon(
                  isSelected ? activeIcon : icon,
                  size: 22,
                  color: isSelected ? AppColors.primaryDark : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  color: isSelected ? AppColors.primaryDark : AppColors.textMuted,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
