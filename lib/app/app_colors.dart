import 'package:flutter/material.dart';

/// App color palette for ToLate Bangladesh Property Marketplace.
class AppColors {
  // Primary brand: Trustworthy Emerald Green (Bangladesh national palette tone)
  static const Color primary = Color(0xFF006A4E);
  static const Color primaryDark = Color(0xFF004D38);
  static const Color primaryLight = Color(0xFFE6F3EE);

  // Secondary accent: Energetic Amber / Warm Coral
  static const Color accent = Color(0xFFF26522);
  static const Color accentLight = Color(0xFFFFF2EC);

  // Neutral tones
  static const Color background = Color(0xFFF9FAFB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF3F4F6);
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderDark = Color(0xFFD1D5DB);

  // Text colors
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF9CA3AF);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Semantic status
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Verification badge colors
  static const Color verifiedBadge = Color(0xFF0284C7);
  static const Color unverifiedBadge = Color(0xFF9CA3AF);

  // Dark mode palette (Modern Slate)
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkSurfaceVariant = Color(0xFF283548);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextMuted = Color(0xFF64748B);
}

/// Theme-aware semantic color & gradient harmony helpers on [BuildContext].
extension AppThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get brandPrimary => Theme.of(this).colorScheme.primary;

  /// Harmonious tinted scaffold background matched to the active brand hue
  /// (e.g., cool lavender-mist for Purple, mint-ivory for Emerald, ice-sky for Blue).
  Color get scaffoldBg => Theme.of(this).scaffoldBackgroundColor;
  Color get cardBg => isDark ? Theme.of(this).colorScheme.surface : AppColors.surface;
  Color get subtleBg =>
      isDark ? AppColors.darkSurfaceVariant : Color.alphaBlend(brandPrimary.withValues(alpha: 0.06), const Color(0xFFF3F4F6));
  Color get borderCol => isDark ? AppColors.darkBorder : Color.alphaBlend(brandPrimary.withValues(alpha: 0.10), AppColors.border);
  Color get textPrimary =>
      isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
  Color get textSecondary =>
      isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  Color get textMuted =>
      isDark ? AppColors.darkTextMuted : AppColors.textMuted;
  Color get primaryTint => isDark
      ? brandPrimary.withValues(alpha: 0.22)
      : Color.alphaBlend(brandPrimary.withValues(alpha: 0.11), Colors.white);
  Color get primaryLabel => isDark
      ? Theme.of(this).colorScheme.primaryContainer
      : AppColorHarmony.darken(brandPrimary, 0.12);

  /// Rich top-to-bottom brand gradient (deeper at top, smoothly lighter below).
  LinearGradient get brandGradient => AppColorHarmony.verticalGradient(brandPrimary);
}

/// Color theory & harmony engine: computes matching tinted backgrounds, dark surfaces,
/// and smooth top-to-bottom gradients for ANY chosen primary color (Emerald, Purple, Blue, Coral, etc.).
class AppColorHarmony {
  static Color darken(Color color, [double amount = 0.14]) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.06, 0.92)).toColor();
  }

  static Color lighten(Color color, [double amount = 0.14]) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.10, 0.94)).toColor();
  }

  /// Smooth top-to-bottom gradient: rich & deep at top, fading softly brighter downward.
  static LinearGradient verticalGradient(Color seed) {
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        darken(seed, 0.11),
        seed,
        lighten(seed, 0.11),
      ],
    );
  }

  /// Harmonious light-mode scaffold background (high contrast for pure white cards).
  static Color lightScaffoldFor(Color seed) {
    final hsl = HSLColor.fromColor(seed);
    // Soft low-saturation pastel mist matching the brand hue (e.g. lavender for purple, mint for green)
    return HSLColor.fromAHSL(1.0, hsl.hue, (hsl.saturation * 0.28).clamp(0.08, 0.24), 0.968).toColor();
  }

  /// Harmonious dark-mode scaffold background (deep hue-matched obsidian, never flat muddy grey).
  static Color darkScaffoldFor(Color seed) {
    final hsl = HSLColor.fromColor(seed);
    return HSLColor.fromAHSL(1.0, hsl.hue, (hsl.saturation * 0.34).clamp(0.14, 0.30), 0.085).toColor();
  }

  /// Harmonious dark-mode elevated card/sheet surface.
  static Color darkSurfaceFor(Color seed) {
    final hsl = HSLColor.fromColor(seed);
    return HSLColor.fromAHSL(1.0, hsl.hue, (hsl.saturation * 0.30).clamp(0.12, 0.26), 0.145).toColor();
  }
}

