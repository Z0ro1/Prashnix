import 'package:flutter/material.dart';
import 'app_typography.dart';
import 'app_colors.dart';

/// Official Prashnix typography styling & App Text Styles
class AppTextStyles {
  AppTextStyles._();

  // Open-License Font Families (SIL OFL 1.1)
  static const String displayFont = AppTypography.displayFont;
  static const String bodyFont = AppTypography.bodyFont;
  static const List<String> fallbackFonts = AppTypography.fallbackFonts;

  // -----------------------------------------------------
  // Official Prashnix Styles
  // -----------------------------------------------------
  // Headings
  static const TextStyle unitTitle = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    color: Colors.white,
    letterSpacing: -0.2,
    height: 1.2,
  );

  static const TextStyle unitSubtext = TextStyle(
    fontFamily: bodyFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: Colors.white,
    height: 1.35,
  );

  static const TextStyle unitTag = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 12,
    fontWeight: FontWeight.w800,
    color: Color(0xCCFFFFFF),
    letterSpacing: 1.2,
  );

  // Stats Bar Text
  static const TextStyle statStreak = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.orange,
  );

  static const TextStyle statGems = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.blue,
  );

  static const TextStyle statHearts = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.red,
  );

  // Path Tooltip
  static const TextStyle pathTooltip = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: AppColors.green,
    letterSpacing: 0.5,
  );

  // Bottom Navigation
  static const TextStyle navItemActive = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 12,
    fontWeight: FontWeight.w800,
    color: AppColors.green,
    letterSpacing: 0.8,
  );

  static const TextStyle navItemInactive = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.textMuted,
    letterSpacing: 0.8,
  );

  // -----------------------------------------------------
  // Legacy & General App Typography Scale
  // -----------------------------------------------------
  static TextStyle get h1 => AppTypography.headlineLarge.copyWith(color: AppColors.textPrimary);
  static TextStyle get h2 => AppTypography.headlineMedium.copyWith(color: AppColors.textPrimary);
  static TextStyle get h3 => AppTypography.headlineSmall.copyWith(color: AppColors.textPrimary);
  
  static TextStyle get body => AppTypography.bodyMedium.copyWith(color: AppColors.textPrimary);
  static TextStyle get bodySmall => AppTypography.bodySmall.copyWith(color: AppColors.textPrimary);
  
  static TextStyle get label => AppTypography.labelMedium.copyWith(color: AppColors.textPrimary);
  static TextStyle get caption => AppTypography.labelSmall.copyWith(color: AppColors.textSecondary);
  static TextStyle get button => AppTypography.labelLarge.copyWith(color: Colors.white, letterSpacing: 0.8);
  
  // Scales used in skill tree and across screens
  static TextStyle get labelSmall => AppTypography.labelSmall.copyWith(color: AppColors.textPrimary);
  static TextStyle get labelMedium => AppTypography.labelMedium.copyWith(color: AppColors.textPrimary);
  static TextStyle get labelLarge => AppTypography.labelLarge.copyWith(color: AppColors.textPrimary);
  static TextStyle get headlineSmall => AppTypography.headlineSmall.copyWith(color: AppColors.textPrimary);
  static TextStyle get headlineMedium => AppTypography.headlineMedium.copyWith(color: AppColors.textPrimary);
}
