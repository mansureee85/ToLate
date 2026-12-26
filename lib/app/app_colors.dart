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

/// Theme-aware semantic color helpers on [BuildContext].
extension AppThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get scaffoldBg =>
      isDark ? AppColors.darkBackground : AppColors.background;
  Color get cardBg => isDark ? AppColors.darkSurface : AppColors.surface;
  Color get subtleBg =>
      isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant;
  Color get borderCol => isDark ? AppColors.darkBorder : AppColors.border;
  Color get textPrimary =>
      isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
  Color get textSecondary =>
      isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  Color get textMuted =>
      isDark ? AppColors.darkTextMuted : AppColors.textMuted;
  Color get primaryTint => isDark
      ? Theme.of(this).colorScheme.primary.withValues(alpha: 0.22)
      : AppColors.primaryLight;
  Color get primaryLabel => isDark
      ? Theme.of(this).colorScheme.primaryContainer
      : AppColors.primaryDark;
}

