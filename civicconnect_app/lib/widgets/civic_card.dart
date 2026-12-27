import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';

/// Fast, zero-jank Apple Liquid Glass rounded card with translucent specular gradient,
/// top meniscus sheen, and tactile tap feedback (avoids per-card BackdropFilter blur
/// inside scroll views for smooth 60/120fps scrolling).
class CivicCard extends StatelessWidget {
  const CivicCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.isSelected = false,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final bool isSelected;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final cardBg = isSelected
        ? AppColors.accentContainer.withValues(alpha: 0.50)
        : backgroundColor;

    final card = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.08),
            blurRadius: 24,
            spreadRadius: -2,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : Colors.white.withValues(alpha: 0.90),
              width: isSelected ? 2.0 : 1.4,
            ),
            gradient: isSelected || backgroundColor != null
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: const [0.0, 0.5, 1.0],
                    colors: [
                      Colors.white.withValues(alpha: 0.92),
                      Colors.white.withValues(alpha: 0.78),
                      AppColors.primaryContainer.withValues(alpha: 0.30),
                    ],
                  ),
          ),
          child: Stack(
            children: [
              // Subtle top meniscus highlight
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 18,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(22),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.48),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap == null
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          onTap!();
                        },
                  borderRadius: BorderRadius.circular(22),
                  child: Padding(
                    padding: padding ?? AppSpacing.cardPadding,
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return card;
  }
}
