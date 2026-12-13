import 'package:flutter/material.dart';

class AppTypography {
  AppTypography._();

  // Open-License Prashnix Font Families (SIL OFL 1.1)
  static const String displayFont = 'Outfit';
  static const String bodyFont = 'PlusJakartaSans';
  static const List<String> fallbackFonts = ['NotoSansDevanagari'];

  static TextStyle get displayHero => const TextStyle(
        fontFamily: displayFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 36,
        height: 44 / 36,
        fontWeight: FontWeight.w700,
      );

  static TextStyle get headlineLarge => const TextStyle(
        fontFamily: displayFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 26,
        height: 32 / 26,
        fontWeight: FontWeight.w700,
      );

  static TextStyle get headlineMedium => const TextStyle(
        fontFamily: displayFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get headlineSmall => const TextStyle(
        fontFamily: displayFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get bodyLarge => const TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 17,
        height: 24 / 17,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get bodyMedium => const TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get bodySmall => const TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get labelLarge => const TextStyle(
        fontFamily: displayFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w700,
      );

  static TextStyle get labelMedium => const TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
      );

  static TextStyle get labelSmall => const TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
      );

  // Legacy aliases for backward compatibility
  static TextStyle get displayBold => displayHero;
  static TextStyle get titleSemiBold => headlineMedium;
  static TextStyle get subtextCaption => labelMedium;
  static TextStyle get button => labelLarge;
}
