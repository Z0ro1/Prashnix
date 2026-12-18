import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/database/database_service.dart';
import '../../../../core/database/db_constants.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../../../gamification/domain/services/heart_engine_service.dart';
import '../../../gamification/domain/services/xp_engine_service.dart';

class ProgressRepository {
  final DatabaseService _dbService;

  ProgressRepository({DatabaseService? dbService})
      : _dbService = dbService ?? DatabaseService();

  Future<void> saveLocalState(String key, String value) async {
    final db = await _dbService.database;

    await db.insert(
      DbConstants.tableProgress,
      {'key': key, 'value': value},
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  /// Batch inserts or replaces multiple key-value pairs in a single transaction.
  Future<void> saveLocalStateBatch(Map<String, String> entries) async {
    if (entries.isEmpty) return;
    final db = await _dbService.database;
    final batch = db.batch();
    for (final entry in entries.entries) {
      batch.insert(
        DbConstants.tableProgress,
        {'key': entry.key, 'value': entry.value},
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<String?> getLocalState(String key) async {
    final db = await _dbService.database;

    final List<Map<String, dynamic>> maps = await db.query(
      DbConstants.tableProgress,
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return maps.first['value'] as String;
    }
    return null;
  }

  /// Batch load all progress keys in a single instant query to avoid N+1 query lag.
  Future<Map<String, String>> getAllLocalStates() async {
    final db = await _dbService.database;
    final List<Map<String, dynamic>> maps = await db.query(DbConstants.tableProgress);
    final result = <String, String>{};
    for (final row in maps) {
      final k = row['key'] as String?;
      final v = row['value'] as String?;
      if (k != null && v != null) {
        result[k] = v;
      }
    }
    return result;
  }

  /// Checks if a weekly test has been completed locally or synced from cloud.
  Future<bool> isWeeklyTestCompleted(String testId) async {
    final cleanId = testId.replaceFirst('weekly_test_', '');
    final status = await getLocalState('weekly_test_completed_$cleanId');
    if (status == '1') return true;
    final nodeStatus = await getLocalState('status_weekly_test_$cleanId');
    if (nodeStatus == '1') return true;
    final progressStatus = await getLocalState('status_node_weekly_test_$cleanId');
    return progressStatus == '1';
  }

  /// Marks a weekly test as completed and records the final score.
  Future<void> markWeeklyTestCompleted(String testId, {int score = 0}) async {
    final cleanId = testId.replaceFirst('weekly_test_', '');
    final batch = {
      'weekly_test_completed_$cleanId': '1',
      'status_weekly_test_$cleanId': '1',
      'weekly_test_score_$cleanId': score.toString(),
      'weekly_test_completed_at_$cleanId': DateTime.now().toIso8601String(),
    };
    await saveLocalStateBatch(batch);
    // Background cloud sync
    syncAllLocalProgressToCloud();
  }

  /// Retrieves the recorded score for a completed weekly test.
  Future<int?> getWeeklyTestScore(String testId) async {
    final cleanId = testId.replaceFirst('weekly_test_', '');
    final scoreStr = await getLocalState('weekly_test_score_$cleanId');
    return scoreStr != null ? int.tryParse(scoreStr) : null;
  }

  /// Gathers all persistent user progress from SQLite and backs it up into Supabase `profiles.progress_data`.
  /// Guarantees that when a user uninstalls and reinstalls the app, their exact progress is restored!
  Future<bool> syncAllLocalProgressToCloud() async {
    try {
      final user = SupabaseConfig.client.auth.currentUser;
      if (user == null) return false;

      final allStates = await getAllLocalStates();
      if (allStates.isEmpty) return false;

      // Filter critical progress markers to save into cloud profile JSONB
      final progressData = <String, dynamic>{};
      for (final entry in allStates.entries) {
        final k = entry.key;
        // Do not upload heavy cached bulk question tables
        if (k.startsWith('cached_')) continue;

        if (k.startsWith('weekly_test_') ||
            k.startsWith('streak_') ||
            k.startsWith('status_') ||
            k.startsWith('progress_') ||
            k.startsWith('settings_') ||
            k.startsWith('ad_') ||
            k.startsWith('timed_exam_') ||
            k.startsWith('chest_claimed_') ||
            k == 'is_onboarded' ||
            k == 'highest_unlocked_level' ||
            k == 'total_xp' ||
            k == 'weekly_xp' ||
            k == 'current_week_key' ||
            k == 'streak_count' ||
            k == 'current_hearts' ||
            k == 'last_heart_refill_date' ||
            k == 'last_heart_regen_time') {
          progressData[k] = entry.value;
        }
      }

      final updates = <String, dynamic>{
        'progress_data': progressData,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (allStates.containsKey('total_xp')) {
        final xp = int.tryParse(allStates['total_xp'] ?? '');
        if (xp != null) updates['total_xp'] = xp;
      }
      if (allStates.containsKey('weekly_xp')) {
        final wxp = int.tryParse(allStates['weekly_xp'] ?? '');
        if (wxp != null) updates['weekly_xp'] = wxp;
      }
      if (allStates.containsKey('streak_count')) {
        final streak = int.tryParse(allStates['streak_count'] ?? '');
        if (streak != null) updates['streak_count'] = streak;
      }
      if (allStates.containsKey('current_hearts')) {
        final hearts = int.tryParse(allStates['current_hearts'] ?? '');
        if (hearts != null) updates['current_hearts'] = hearts;
      }

      await SupabaseConfig.client
          .from('profiles')
          .update(updates)
          .eq('id', user.id)
          .timeout(const Duration(seconds: 10));
      return true;
    } catch (e) {
      debugPrint('[ProgressRepository] syncAllLocalProgressToCloud error: $e');
      return false;
    }
  }

  /// Pulls the cloud backup from `profiles.progress_data` and writes all ground-truth keys into SQLite.
  /// Used immediately upon login or app launch to restore the user's progress.
  Future<bool> restoreProgressFromCloud({bool preferCloud = false}) async {
    try {
      final user = SupabaseConfig.client.auth.currentUser;
      if (user == null) return false;

      final response = await SupabaseConfig.client
          .from('profiles')
          .select('username, district, avatar_id, progress_data, total_xp, weekly_xp, streak_count, current_hearts, weekly_test_level, updated_at')
          .eq('id', user.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 10));

      if (response == null) return false;

      final hasPendingLocal = (await getLocalState('pending_cloud_sync')) == '1';
      final acceptCloudTruth = preferCloud && !hasPendingLocal;
      final batch = <String, String>{};

      // 1. Unpack comprehensive progress_data JSONB first
      final rawProgressData = response['progress_data'];
      if (rawProgressData != null && rawProgressData is Map) {
        for (final entry in rawProgressData.entries) {
          final k = entry.key.toString();
          final v = entry.value?.toString();
          if (v != null) {
            batch[k] = v;
          }
        }
      }

      final cloudUsername = (response['username'] as String?)?.trim();
      final cloudDistrict = (response['district'] as String?)?.trim();
      final cloudAvatar = (response['avatar_id'] as String?)?.trim();
      if (cloudUsername != null && cloudUsername.isNotEmpty) {
        batch['cached_username'] = cloudUsername;
      }
      if (cloudDistrict != null && cloudDistrict.isNotEmpty) {
        batch['cached_district'] = cloudDistrict;
      }
      if (cloudAvatar != null && cloudAvatar.isNotEmpty) {
        batch['cached_avatar_id'] = cloudAvatar;
      }

      // 2. XP Resolution
      final localXpStr = await getLocalState('total_xp');
      final localXp = int.tryParse(localXpStr ?? '0') ?? 0;
      final cloudXp = (response['total_xp'] as num?)?.toInt() ?? int.tryParse(batch['total_xp'] ?? '0') ?? 0;
      final resolvedXp = acceptCloudTruth ? cloudXp : math.max(localXp, cloudXp);
      batch['total_xp'] = resolvedXp.toString();

      // Weekly XP resolution
      final xpEngine = XpEngineService();
      final currentWeekKey = xpEngine.getCurrentWeekKey();
      final localWeeklyXpStr = await getLocalState('weekly_xp');
      final localWeekKey = await getLocalState('current_week_key');
      final localWeeklyXp = int.tryParse(localWeeklyXpStr ?? '0') ?? 0;
      final cloudWeeklyXp = (response['weekly_xp'] as num?)?.toInt() ?? int.tryParse(batch['weekly_xp'] ?? '0');
      final cloudUpdatedAtStr = response['updated_at'] as String?;
      final cloudUpdatedAt = cloudUpdatedAtStr != null ? DateTime.tryParse(cloudUpdatedAtStr) : null;

      if (acceptCloudTruth) {
        final cloudWeekIsCurrent = cloudUpdatedAt == null ||
            xpEngine.getCurrentWeekKey(cloudUpdatedAt) == currentWeekKey;
        batch['weekly_xp'] = (cloudWeekIsCurrent ? (cloudWeeklyXp ?? 0) : 0).toString();
      } else {
        final reconciledWeek = xpEngine.reconcileWeeklyXp(
          localWeeklyXp: localWeeklyXp,
          localWeekKey: localWeekKey,
          cloudWeeklyXp: cloudWeeklyXp,
          currentWeekKey: currentWeekKey,
        );
        batch['weekly_xp'] = reconciledWeek.weeklyXp.toString();
      }
      batch['current_week_key'] = currentWeekKey;

      // 3. Streak Resolution
      final localStreakStr = await getLocalState('streak_count');
      final localStreak = int.tryParse(localStreakStr ?? '0') ?? 0;
      final cloudStreak = (response['streak_count'] as num?)?.toInt() ?? int.tryParse(batch['streak_count'] ?? '0') ?? 0;
      final resolvedStreak = acceptCloudTruth ? cloudStreak : math.max(localStreak, cloudStreak);
      batch['streak_count'] = resolvedStreak.toString();

      // Longest streak high-water mark
      final localLongestStr = await getLocalState('streak_longest');
      final localLongest = int.tryParse(localLongestStr ?? '0') ?? 0;
      final cloudLongest = int.tryParse(batch['streak_longest'] ?? '0') ?? 0;
      batch['streak_longest'] = math.max(localLongest, math.max(cloudLongest, resolvedStreak)).toString();

      // Set union for streak active dates (never lose practiced days)
      final localActiveDatesStr = await getLocalState('streak_active_dates');
      Set<String> mergedActiveDates = {};
      if (localActiveDatesStr != null && localActiveDatesStr.isNotEmpty) {
        try {
          final list = jsonDecode(localActiveDatesStr) as List;
          mergedActiveDates.addAll(list.map((e) => e.toString()));
        } catch (_) {}
      }
      final cloudActiveDatesStr = batch['streak_active_dates'];
      if (cloudActiveDatesStr != null && cloudActiveDatesStr.isNotEmpty) {
        try {
          final list = jsonDecode(cloudActiveDatesStr) as List;
          mergedActiveDates.addAll(list.map((e) => e.toString()));
        } catch (_) {}
      }
      if (mergedActiveDates.isNotEmpty) {
        batch['streak_active_dates'] = jsonEncode(mergedActiveDates.toList());
      }

      // Set union for streak frozen dates
      final localFrozenDatesStr = await getLocalState('streak_frozen_dates');
      Set<String> mergedFrozenDates = {};
      if (localFrozenDatesStr != null && localFrozenDatesStr.isNotEmpty) {
        try {
          final list = jsonDecode(localFrozenDatesStr) as List;
          mergedFrozenDates.addAll(list.map((e) => e.toString()));
        } catch (_) {}
      }
      final cloudFrozenDatesStr = batch['streak_frozen_dates'];
      if (cloudFrozenDatesStr != null && cloudFrozenDatesStr.isNotEmpty) {
        try {
          final list = jsonDecode(cloudFrozenDatesStr) as List;
          mergedFrozenDates.addAll(list.map((e) => e.toString()));
        } catch (_) {}
      }
      if (mergedFrozenDates.isNotEmpty) {
        batch['streak_frozen_dates'] = jsonEncode(mergedFrozenDates.toList());
      }

      // Most recent last active date
      final localLastActive = await getLocalState('streak_last_active_date');
      final cloudLastActive = batch['streak_last_active_date'];
      if (localLastActive != null && cloudLastActive != null) {
        batch['streak_last_active_date'] = localLastActive.compareTo(cloudLastActive) >= 0 ? localLastActive : cloudLastActive;
      } else if (localLastActive != null) {
        batch['streak_last_active_date'] = localLastActive;
      }

      if (response['weekly_test_level'] != null) {
        batch['highest_unlocked_level'] = response['weekly_test_level'].toString();
      }

      // 4. Time-Aware Heart Resolution
      final cloudHearts = (response['current_hearts'] as num?)?.toInt();

      final localHeartsStr = await getLocalState('current_hearts');
      final localHearts = localHeartsStr != null ? int.tryParse(localHeartsStr) : null;

      int resolvedHearts;
      if (acceptCloudTruth && cloudHearts != null) {
        resolvedHearts = cloudHearts;
        final engine = HeartEngineService();
        if (cloudUpdatedAt != null && cloudHearts < HeartEngineService.maxHearts) {
          final cloudRegen = engine.calculateRegeneratedHearts(cloudHearts, cloudUpdatedAt);
          if (cloudRegen.updatedHearts > resolvedHearts) {
            resolvedHearts = cloudRegen.updatedHearts;
          }
        }
        final anchor = (cloudUpdatedAt ?? DateTime.now()).toUtc();
        batch['last_heart_regen_time'] = anchor.toIso8601String();
        final todayIst = engine.getIstDateString();
        if (cloudUpdatedAt == null || engine.getIstDateString(anchor) == todayIst) {
          batch['last_heart_refill_date'] = todayIst;
        }
      } else {
        resolvedHearts = localHearts ?? cloudHearts ?? HeartEngineService.maxHearts;
        if (cloudHearts != null && cloudUpdatedAt != null) {
          final engine = HeartEngineService();
          final cloudRegen = engine.calculateRegeneratedHearts(cloudHearts, cloudUpdatedAt);
          if (cloudRegen.updatedHearts > resolvedHearts) {
            resolvedHearts = cloudRegen.updatedHearts;
          }
        }
      }
      batch['current_hearts'] = resolvedHearts.clamp(0, HeartEngineService.maxHearts).toString();

      if (batch.isNotEmpty) {
        await saveLocalStateBatch(batch);
        debugPrint('[ProgressRepository] Successfully restored ${batch.length} progress keys from cloud (hearts: $resolvedHearts)!');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[ProgressRepository] restoreProgressFromCloud error: $e');
      return false;
    }
  }

  /// Purges all local user progress, mistakes, bookmarks, and attempts from local SQLite storage.
  Future<void> clearAllLocalUserData() async {
    try {
      final db = await _dbService.database;
      await db.delete(DbConstants.tableProgress);
      await db.delete(DbConstants.tableMistakes);
      await db.delete(DbConstants.tableSavedQuestions);
      await db.delete(DbConstants.tableQuestionAttempts);
      await db.delete(DbConstants.tableLessons);
      debugPrint('[ProgressRepository] Cleared all local user tables.');
    } catch (e) {
      debugPrint('[ProgressRepository] Failed to clear local tables: $e');
    }
  }
}
