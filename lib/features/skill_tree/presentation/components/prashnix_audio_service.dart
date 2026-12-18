import 'package:flutter/services.dart';

/// Haptic feedback helper for Prashnix UI interactions (bundled audio removed).
class PrashnixAudioService {
  static Future<void> playSound(String _) async {
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {}
  }

  static Future<void> playTap() => playSound('tap');

  static Future<void> playStarChime() => playSound('star');

  static Future<void> playNodeComplete() => playSound('node_complete');

  static Future<void> playGemsReward() => playSound('gems_reward');

  static Future<void> playStreakFlame() => playSound('streak_flame');
}
