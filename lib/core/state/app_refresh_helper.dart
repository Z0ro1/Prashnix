import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/gamification/presentation/providers/heart_economy_provider.dart';
import '../../features/gamification/presentation/providers/streak_provider.dart';
import '../../features/profile/presentation/providers/mistake_provider.dart';
import '../../features/profile/presentation/providers/saved_questions_provider.dart';
import '../../features/profile/presentation/providers/subject_analytics_provider.dart';
import '../../features/skill_tree/data/repositories/sync_service.dart';
import '../../features/skill_tree/presentation/providers/skill_tree_provider.dart';
import 'user_state.dart';

/// Synchronizes all user profile stats (AppBar XP, Streak, Hearts, District),
/// cloud progress, and optionally the Skill Tree curriculum in a race-free order.
Future<void> refreshAllAppData(
  WidgetRef ref, {
  bool refreshSkillTree = false,
  bool refreshMistakesAndSaved = false,
}) async {
  // 1. Pull latest server progress & profile backup into SQLite first
  try {
    await SyncService().pullProgress(preferCloud: true);
  } catch (e) {
    debugPrint('[AppRefresh] pullProgress skipped/failed: $e');
  }

  // 2. Refresh authoritative profile fields (XP, weekly XP, streak, hearts, district, avatar)
  try {
    await ref.read(userStoreProvider.notifier).refreshProfile(preferCloud: true);
  } catch (e) {
    debugPrint('[AppRefresh] refreshProfile failed: $e');
  }

  // 3. Re-evaluate rolling heart regen & streak storage against freshly synced profile
  try {
    await Future.wait([
      ref.read(heartEconomyProvider.notifier).checkAndApplyRegeneration(),
      ref.read(streakProvider.notifier).refreshFromStorage(),
    ]);
  } catch (e) {
    debugPrint('[AppRefresh] heart/streak refresh skipped: $e');
  }

  // 4. Refresh Skill Tree curriculum units/nodes/lessons when requested
  if (refreshSkillTree) {
    try {
      ref.invalidate(skillTreeProvider);
      await ref.read(skillTreeProvider.future);
    } catch (e) {
      debugPrint('[AppRefresh] skillTree refresh skipped: $e');
    }
  }

  // 5. Refresh secondary providers safely
  if (refreshMistakesAndSaved) {
    try {
      await ref.read(mistakeProvider.notifier).loadMistakes();
    } catch (_) {}
    try {
      ref.read(subjectAnalyticsProvider.notifier).refresh();
    } catch (_) {}
    try {
      ref.invalidate(savedQuestionsProvider);
    } catch (_) {}
  }
}
