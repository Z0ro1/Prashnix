import 'package:flutter/material.dart';

class AppTypography {
  AppTypography._();

  // Official Prashnix Font Families
  static const String prashnixSans = 'PrashnixSans';
  static const String dinNext = 'DINNext';

  static TextStyle get displayHero => const TextStyle(
        fontFamily: prashnixSans,
        fontSize: 36,
        height: 44 / 36,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get headlineLarge => const TextStyle(
        fontFamily: prashnixSans,
        fontSize: 26,
        height: 32 / 26,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get headlineMedium => const TextStyle(
        fontFamily: prashnixSans,
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w500,
      );

  static TextStyle get headlineSmall => const TextStyle(
        fontFamily: dinNext,
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w500,
      );

  static TextStyle get bodyLarge => const TextStyle(
        fontFamily: dinNext,
        fontSize: 17,
        height: 24 / 17,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get bodyMedium => const TextStyle(
        fontFamily: dinNext,
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get bodySmall => const TextStyle(
        fontFamily: dinNext,
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w400,
      );

  static TextStyle get labelLarge => const TextStyle(
        fontFamily: dinNext,
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get labelMedium => const TextStyle(
        fontFamily: dinNext,
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
      );

  static TextStyle get labelSmall => const TextStyle(
        fontFamily: dinNext,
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
