import 'package:flutter/material.dart';

/// Semantic, Eco-Green sustainable & modern color palette (Option 4) for CivicConnect.
/// - Forest Green (#065F46): Deep urban civic authority & hero headers.
/// - Leaf Green (#22C55E / #16A34A): Vibrant sustainable primary actions & active states.
/// - Mint (#DCFCE7): Fresh eco-friendly surface tints & icon badges.
/// - Pure White (#FFFFFF): Crisp cards, inputs, and navigation surfaces.
/// - Slate (#1F2937): High-contrast, modern typography.
class AppColors {
  AppColors._();

  // 1. Leaf Green (Primary Brand & Interactive Highlights)
  static const Color primary = Color(0xFF16A34A); // Accessible Leaf Green
  static const Color primaryDark = Color(0xFF065F46); // Forest Green #065F46
  static const Color primaryLight = Color(0xFF22C55E); // Leaf Green #22C55E
  static const Color primaryContainer = Color(0xFFDCFCE7); // Mint #DCFCE7
  static const Color onPrimary = Color(0xFFFFFFFF);

  // 2. Forest Green (Deep Civic Headers & Trust)
  static const Color chakraNavy = Color(0xFF065F46); // Forest Green #065F46
  static const Color chakraNavyLight = Color(0xFF047857);
  static const Color chakraNavyDark = Color(0xFF022C22);

  // 3. Leaf / Emerald Accent (Secondary Accent & Verified States)
  static const Color accent = Color(0xFF22C55E); // Leaf Green #22C55E
  static const Color accentDark = Color(0xFF065F46); // Forest Green #065F46
  static const Color accentLight = Color(0xFF4ADE80);
  static const Color accentContainer = Color(0xFFDCFCE7); // Mint #DCFCE7
  static const Color onAccent = Color(0xFFFFFFFF);

  // 4. Eco Mint & Pure White Neutral Surfaces
  static const Color background = Color(0xFFF3FAF5); // Soft Eco Mint-White
  static const Color surface = Color(0xFFFFFFFF); // Pure White #FFFFFF
  static const Color surfaceVariant = Color(0xFFEAF7EE);
  static const Color border = Color(0xFFD1FAE5);
  static const Color borderFocused = Color(0xFF22C55E);
  static const Color divider = Color(0xFFE2F2E7);

  // 5. Typography (Slate #1F2937)
  static const Color textPrimary = Color(0xFF1F2937); // Slate #1F2937
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textDisabled = Color(0xFF9CA3AF);

  // 6. Status & Feedback Colors
  static const Color success = Color(0xFF16A34A);
  static const Color successContainer = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFD97706);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorContainer = Color(0xFFFEF2F2);
  static const Color info = Color(0xFF065F46);
  static const Color infoContainer = Color(0xFFDCFCE7);

  // 7. Eco Green Gradients
  static const LinearGradient tirangaRibbon = LinearGradient(
    colors: [
      Color(0xFF22C55E),
      Color(0xFFDCFCE7),
      Color(0xFF065F46),
    ],
    stops: [0.25, 0.5, 0.85],
  );

  static const LinearGradient saffronGradient = LinearGradient(
    colors: [
      Color(0xFF22C55E),
      Color(0xFF16A34A),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient ashokaHeroGradient = LinearGradient(
    colors: [
      Color(0xFF065F46),
      Color(0xFF047857),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
