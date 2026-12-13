import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import 'prashnix_colors.dart';

/// Prashnix typography styling.
class PrashnixTextStyles {
  // Open-License Font Families (SIL OFL 1.1)
  static const String displayFont = AppTypography.displayFont;
  static const String bodyFont = AppTypography.bodyFont;
  static const List<String> fallbackFonts = AppTypography.fallbackFonts;

  // Headings
  static const TextStyle unitTitle = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    letterSpacing: -0.2,
    height: 1.25,
  );

  static const TextStyle unitSubtext = TextStyle(
    fontFamily: bodyFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Color(0xFF94A3B8),
    height: 1.35,
  );

  static const TextStyle unitTag = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: Color(0xFFCBD5E1),
    letterSpacing: 0.2,
  );

  // Stats Bar Text
  static const TextStyle statStreak = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: PrashnixColors.orange,
  );

  static const TextStyle statGems = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: PrashnixColors.blue,
  );

  static const TextStyle statHearts = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: PrashnixColors.red,
  );

  // Path Tooltip
  static const TextStyle pathTooltip = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: PrashnixColors.green,
    letterSpacing: 0.2,
  );

  // Bottom Navigation
  static const TextStyle navItemActive = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: PrashnixColors.green,
    letterSpacing: 0.2,
  );

  static const TextStyle navItemInactive = TextStyle(
    fontFamily: displayFont,
    fontFamilyFallback: fallbackFonts,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: PrashnixColors.textMuted,
    letterSpacing: 0.2,
  );
}
