import 'package:flutter/foundation.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/database/database_service.dart';
import '../../../../core/database/db_constants.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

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
            k == 'is_onboarded' ||
            k == 'highest_unlocked_level' ||
            k == 'total_xp' ||
            k == 'streak_count' ||
            k == 'current_hearts') {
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
  Future<bool> restoreProgressFromCloud() async {
    try {
      final user = SupabaseConfig.client.auth.currentUser;
      if (user == null) return false;

      final response = await SupabaseConfig.client
          .from('profiles')
          .select('progress_data, total_xp, streak_count, current_hearts, weekly_test_level')
          .eq('id', user.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 10));

      if (response == null) return false;

      final batch = <String, String>{};

      // 1. Core numeric metrics
      if (response['total_xp'] != null) {
        batch['total_xp'] = response['total_xp'].toString();
      }
      if (response['streak_count'] != null) {
        batch['streak_count'] = response['streak_count'].toString();
      }
      if (response['current_hearts'] != null) {
        batch['current_hearts'] = response['current_hearts'].toString();
      }
      if (response['weekly_test_level'] != null) {
        batch['highest_unlocked_level'] = response['weekly_test_level'].toString();
      }

      // 2. Unpack comprehensive progress_data JSONB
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

      if (batch.isNotEmpty) {
        await saveLocalStateBatch(batch);
        debugPrint('[ProgressRepository] Successfully restored ${batch.length} progress keys from cloud!');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[ProgressRepository] restoreProgressFromCloud error: $e');
      return false;
    }
  }
}
