import 'package:flutter/foundation.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../features/profile/data/repositories/progress_repository.dart';
import '../../../../core/database/database_service.dart';
import '../../../../core/database/db_constants.dart';
import 'package:sqflite/sqflite.dart';

class SyncService {
  final ProgressRepository _progressRepo;
  
  SyncService({ProgressRepository? progressRepo}) 
      : _progressRepo = progressRepo ?? ProgressRepository();

  bool _isUuid(String value) {
    final uuidRegExp = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return uuidRegExp.hasMatch(value);
  }

  /// Pushes local node progress up to Supabase.
  /// If offline, it fails silently, but the local progress remains safe.
  Future<void> pushNodeProgress(String nodeId, int completedLessons, bool isCompleted) async {
    final userId = SupabaseConfig.client.auth.currentUser?.id;
    if (userId == null) return;

    // 1. Save to Local SQLite (Instantly updates UI & works offline)
    final batch = {
      'progress_$nodeId': completedLessons.toString(),
      'status_$nodeId': isCompleted ? '1' : '0',
      'progress_node_$nodeId': completedLessons.toString(),
      'status_node_$nodeId': isCompleted ? '1' : '0',
    };
    await _progressRepo.saveLocalStateBatch(batch);

    // 2. Fire and forget to Supabase
    try {
      if (_isUuid(nodeId)) {
        await SupabaseConfig.client.from('user_progress').upsert({
          'user_id': userId,
          'node_id': nodeId,
          'completed_lessons': completedLessons,
          'is_completed': isCompleted,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
      // Backup state into profile metadata in the background
      _progressRepo.syncAllLocalProgressToCloud();
    } catch (e) {
      debugPrint('SyncService: Failed to push $nodeId to cloud (Offline mode). $e');
    }
  }

  /// Pulls the entire progress history from Supabase and saves it locally.
  /// Used on App Startup, Login, or when logging into a fresh installation.
  Future<void> pullProgress() async {
    final userId = SupabaseConfig.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      // 1. Pull user_progress table (Skill tree nodes)
      final List<dynamic> serverProgress = await SupabaseConfig.client
          .from('user_progress')
          .select()
          .eq('user_id', userId);

      final batch = <String, String>{};
      for (final row in serverProgress) {
        final nodeId = row['node_id'] as String;
        final completedLessons = row['completed_lessons'] as int;
        final isCompleted = row['is_completed'] as bool;

        batch['progress_$nodeId'] = completedLessons.toString();
        batch['status_$nodeId'] = isCompleted ? '1' : '0';
        batch['progress_node_$nodeId'] = completedLessons.toString();
        batch['status_node_$nodeId'] = isCompleted ? '1' : '0';
      }
      if (batch.isNotEmpty) {
        await _progressRepo.saveLocalStateBatch(batch);
      }

      // 2. Restore comprehensive progress_data from profiles table (streak, tests, levels, etc.)
      await _progressRepo.restoreProgressFromCloud();

      // Pull mistakes
      final List<dynamic> serverMistakes = await SupabaseConfig.client
          .from('user_mistakes')
          .select()
          .eq('user_id', userId);
      
      final db = await DatabaseService().database;
      for (final row in serverMistakes) {
        final qId = row['question_id'] as String;
        final existing = await db.query(
          DbConstants.tableMistakes,
          where: 'question_id = ?',
          whereArgs: [qId],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          await db.update(
            DbConstants.tableMistakes,
            {
              'user_answer': row['user_answer'] ?? '',
              'mistake_count': row['mistake_count'] ?? 1,
              'is_cleared': (row['is_cleared'] == true) ? 1 : 0,
              'last_failed_at': row['last_failed_at'] ?? DateTime.now().toIso8601String(),
            },
            where: 'question_id = ?',
            whereArgs: [qId],
          );
        } else {
          await db.insert(
            DbConstants.tableMistakes,
            {
              'id': row['id'],
              'question_id': qId,
              'user_answer': row['user_answer'] ?? '',
              'mistake_count': row['mistake_count'] ?? 1,
              'is_cleared': (row['is_cleared'] == true) ? 1 : 0,
              'last_failed_at': row['last_failed_at'] ?? DateTime.now().toIso8601String(),
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      // Pull saved questions
      final List<dynamic> serverSaved = await SupabaseConfig.client
          .from('saved_questions')
          .select()
          .eq('user_id', userId);
          
      for (final row in serverSaved) {
        final qId = row['question_id'] as String;
        await db.insert(
          DbConstants.tableSavedQuestions,
          {
            'id': row['id']?.toString() ?? qId,
            'question_id': qId,
            'saved_at': row['saved_at'] ?? DateTime.now().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    } catch (e) {
      debugPrint('SyncService: Failed to pull progress (Offline mode). $e');
    }
  }
}
