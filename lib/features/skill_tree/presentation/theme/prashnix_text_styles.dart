import 'package:flutter/material.dart';
import 'prashnix_colors.dart';

/// Prashnix typography styling.
class PrashnixTextStyles {
  // Font Families
  static const String prashnixSans = 'PrashnixSans';
  static const String dinNext = 'DINNext';

  // Headings
  static const TextStyle unitTitle = TextStyle(
    fontFamily: prashnixSans,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: Colors.white,
    letterSpacing: -0.2,
    height: 1.25,
  );

  static const TextStyle unitSubtext = TextStyle(
    fontFamily: prashnixSans,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: Color(0xFF94A3B8),
    height: 1.35,
  );

  static const TextStyle unitTag = TextStyle(
    fontFamily: prashnixSans,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: Color(0xFFCBD5E1),
    letterSpacing: 0.2,
  );

  // Stats Bar Text
  static const TextStyle statStreak = TextStyle(
    fontFamily: dinNext,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: PrashnixColors.orange,
  );

  static const TextStyle statGems = TextStyle(
    fontFamily: dinNext,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: PrashnixColors.blue,
  );

  static const TextStyle statHearts = TextStyle(
    fontFamily: dinNext,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: PrashnixColors.red,
  );

  // Path Tooltip
  static const TextStyle pathTooltip = TextStyle(
    fontFamily: dinNext,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: PrashnixColors.green,
    letterSpacing: 0.2,
  );

  // Bottom Navigation
  static const TextStyle navItemActive = TextStyle(
    fontFamily: dinNext,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: PrashnixColors.green,
    letterSpacing: 0.2,
  );

  static const TextStyle navItemInactive = TextStyle(
    fontFamily: dinNext,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: PrashnixColors.textMuted,
    letterSpacing: 0.2,
  );
}
