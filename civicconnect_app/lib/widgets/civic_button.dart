import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import 'civic_motion.dart';

enum CivicButtonVariant { primary, secondary, outline, danger }

/// Accessible, standard button for CivicConnect with minimum 48px touch target.
class CivicButton extends StatelessWidget {
  const CivicButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = CivicButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final CivicButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onPressed != null && !isLoading;

    Color backgroundColor;
    Color foregroundColor;
    BorderSide? borderSide;

    switch (variant) {
      case CivicButtonVariant.primary:
        backgroundColor = isEnabled ? AppColors.primary : AppColors.surfaceVariant;
        foregroundColor = isEnabled ? AppColors.onPrimary : AppColors.textDisabled;
        break;
      case CivicButtonVariant.secondary:
        backgroundColor = isEnabled ? AppColors.accent : AppColors.surfaceVariant;
        foregroundColor = isEnabled ? AppColors.onAccent : AppColors.textDisabled;
        break;
      case CivicButtonVariant.outline:
        backgroundColor = Colors.transparent;
        foregroundColor = isEnabled ? AppColors.primary : AppColors.textDisabled;
        borderSide = BorderSide(
          color: isEnabled ? AppColors.border : AppColors.borderFocused,
          width: 1.2,
        );
        break;
      case CivicButtonVariant.danger:
        backgroundColor = isEnabled ? AppColors.error : AppColors.surfaceVariant;
        foregroundColor = isEnabled ? Colors.white : AppColors.textDisabled;
        break;
    }

    Widget content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: Row(
        key: ValueKey('btn_${isLoading}_$label'),
        mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading) ...[
            CupertinoActivityIndicator(
              radius: 9,
              color: foregroundColor,
            ),
            const SizedBox(width: AppSpacing.sm),
          ] else if (icon != null) ...[
            Icon(icon, size: 20, color: foregroundColor),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: TextStyle(
                color: foregroundColor,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: label,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
          minWidth: fullWidth ? double.infinity : AppSpacing.minTouchTarget,
        ),
        child: CivicScaleTap(
          enabled: isEnabled,
          child: Material(
            color: backgroundColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              side: borderSide ?? BorderSide.none,
            ),
            child: InkWell(
              onTap: isEnabled
                  ? () {
                      HapticFeedback.lightImpact();
                      onPressed?.call();
                    }
                  : null,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
