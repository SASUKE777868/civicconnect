import 'dart:async';
import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../widgets/civic_button.dart';
import 'login_screen.dart';
import 'phone_auth_screen.dart';
import 'register_screen.dart';

/// Unauthenticated Gateway Landing Screen for CivicConnect.
///
/// Features:
/// - 3/4 Screen Ratio: Rotating scenic Indian civic & smart city imagery with
///   smooth automatic page transitions, Tricolor ribbon accent, and mission taglines.
/// - 1/4 Screen Ratio (Bottom): Clean, focused card presenting only two options:
///   [Login] and [Register], navigating to their respective dedicated pages.
class WelcomeAuthScreen extends StatefulWidget {
  const WelcomeAuthScreen({super.key});

  @override
  State<WelcomeAuthScreen> createState() => _WelcomeAuthScreenState();
}

class _WelcomeAuthScreenState extends State<WelcomeAuthScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _rotationTimer;

  static const List<_CivicSlide> _slides = [
    _CivicSlide(
      imagePath: 'assets/images/signin_bg_1.jpg',
      fallbackAsset: 'assets/images/signin_bg.jpg',
      tagline: 'Empowering Citizens, Transforming Cities',
      subtitle: 'Report civic issues directly to your municipal corporation with geo-location.',
    ),
    _CivicSlide(
      imagePath: 'assets/images/signin_bg_2.jpg',
      fallbackAsset: 'assets/images/signin_bg.jpg',
      tagline: 'Transparent & Accountable Governance',
      subtitle: 'Track resolution milestones in real time from dispatch to completion.',
    ),
    _CivicSlide(
      imagePath: 'assets/images/signin_bg_3.jpg',
      fallbackAsset: 'assets/images/signin_bg.jpg',
      tagline: 'Together for a Smarter, Greener India',
      subtitle: 'Join over 250,000 citizens building cleaner and safer public spaces.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _startAutoRotation();
  }

  void _startAutoRotation() {
    _rotationTimer?.cancel();
    _rotationTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final nextPage = (_currentPage + 1) % _slides.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _rotationTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _navigateToLogin() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
    );
  }

  void _navigateToRegister() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const RegisterScreen(),
      ),
    );
  }

  void _navigateToPhoneAuth() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const PhoneAuthScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Layout split: Top 3/4 Image Slider, Bottom 1/4 Action Options
          Column(
            children: [
              // Top Image Carousel
              Expanded(
                flex: 68,
                child: Stack(
                  children: [
                    // Swipeable PageView with rotating background images
                    PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) {
                        setState(() {
                          _currentPage = index;
                        });
                      },
                      itemCount: _slides.length,
                      itemBuilder: (context, index) {
                        final slide = _slides[index];
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            // Background Image
                            Image.asset(
                              slide.imagePath,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Image.asset(
                                slide.fallbackAsset,
                                fit: BoxFit.cover,
                                errorBuilder: (ctx, err, st) => Container(
                                  decoration: const BoxDecoration(
                                    gradient: AppColors.ashokaHeroGradient,
                                  ),
                                ),
                              ),
                            ),
                            // Gradient Vignette for readability and Indian Navy grounding
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.45),
                                    Colors.transparent,
                                    AppColors.chakraNavy.withValues(alpha: 0.65),
                                    AppColors.chakraNavy.withValues(alpha: 0.95),
                                  ],
                                  stops: const [0.0, 0.35, 0.75, 1.0],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    // Top Tricolor Indian National Flag Ribbon
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 4.0,
                        decoration: const BoxDecoration(
                          gradient: AppColors.tirangaRibbon,
                        ),
                      ),
                    ),

                    // Floating App Branding & Slogan
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(height: AppSpacing.md),
                            // App Icon
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16.0),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16.0),
                                child: Image.asset(
                                  'assets/images/app_logo.png',
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            const Text(
                              'CivicConnect',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -0.5,
                                shadows: [
                                  Shadow(
                                    color: Colors.black45,
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                            const Text(
                              'Citizen Portal • Municipal Services',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFFFCC80), // Soft warm saffron
                                letterSpacing: 0.2,
                              ),
                            ),
                            const Spacer(),
                            // Dynamic Slide Tagline and Subtitle
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 400),
                              child: Column(
                                key: ValueKey<int>(_currentPage),
                                children: [
                                  Text(
                                    _slides[_currentPage].tagline,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      height: 1.25,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black87,
                                          blurRadius: 12,
                                          offset: Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _slides[_currentPage].subtitle,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.white.withValues(alpha: 0.9),
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            // Page Indicators
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                _slides.length,
                                (index) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  margin: const EdgeInsets.symmetric(horizontal: 4),
                                  width: _currentPage == index ? 24 : 8,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _currentPage == index
                                        ? AppColors.primaryLight
                                        : Colors.white.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom Options Container
              Expanded(
                flex: 32,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 20,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Option 1: Login with Email
                              CivicButton(
                                label: 'Sign In with Email',
                                icon: Icons.email_outlined,
                                onPressed: _navigateToLogin,
                              ),
                              const SizedBox(height: 8),
                              // Option 2: Dedicated Separate Phone OTP Button
                              CivicButton(
                                label: 'Sign In with Phone OTP',
                                icon: Icons.phone_android_rounded,
                                variant: CivicButtonVariant.outline,
                                onPressed: _navigateToPhoneAuth,
                              ),
                              const SizedBox(height: 6),
                              // Option 3: Register
                              CivicButton(
                                label: 'Register New Account',
                                icon: Icons.person_add_outlined,
                                variant: CivicButtonVariant.secondary,
                                onPressed: _navigateToRegister,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CivicSlide {
  const _CivicSlide({
    required this.imagePath,
    required this.fallbackAsset,
    required this.tagline,
    required this.subtitle,
  });

  final String imagePath;
  final String fallbackAsset;
  final String tagline;
  final String subtitle;
}
