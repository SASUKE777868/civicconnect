import 'dart:ui';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Apple Liquid Glass surface container featuring:
/// - High-diffusion optical backdrop blur (sigma 26-30)
/// - Translucent tinted glass body allowing underlying colors to refract through
/// - Top meniscus specular sheen
/// - Directional specular rim highlight (bright top-left & bottom-right bounce)
class LiquidGlassContainer extends StatelessWidget {
  const LiquidGlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.blurSigma = 8,
    this.padding,
    this.margin,
    this.tintColor,
    this.showSpeculaRim = true,
    this.boxShadow,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? tintColor;
  final bool showSpeculaRim;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final baseTint = tintColor ?? Colors.white;
    final radius = BorderRadius.circular(borderRadius);

    final effectiveSigma = blurSigma.clamp(0.0, 10.0);

    return RepaintBoundary(
      child: Container(
        margin: margin,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: boxShadow ??
              [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.08),
                  blurRadius: 14,
                  spreadRadius: -2,
                  offset: const Offset(0, 6),
                ),
              ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: effectiveSigma > 0
              ? BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: effectiveSigma, sigmaY: effectiveSigma),
                  child: _buildGlassBody(radius, baseTint),
                )
              : _buildGlassBody(radius, baseTint),
        ),
      ),
    );
  }

  Widget _buildGlassBody(BorderRadius radius, Color baseTint) {
    return CustomPaint(
      foregroundPainter: showSpeculaRim
          ? _LiquidGlassRimPainter(borderRadius: borderRadius)
          : null,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0.0, 0.45, 1.0],
            colors: [
              baseTint.withValues(alpha: 0.82),
              baseTint.withValues(alpha: 0.60),
              AppColors.primaryContainer.withValues(alpha: 0.44),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Top curved-lens meniscus sheen
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 20,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(borderRadius),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.42),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Paints a directional specular glass edge rim (bright top-left catchlight,
/// subtle mid-fade, and secondary bottom-right optical bounce).
class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({required this.borderRadius});

  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular(borderRadius),
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.38, 0.68, 1.0],
        colors: [
          Colors.white.withValues(alpha: 0.96),
          Colors.white.withValues(alpha: 0.28),
          AppColors.primary.withValues(alpha: 0.20),
          Colors.white.withValues(alpha: 0.72),
        ],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius;
}
