import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../profile/data/repositories/progress_repository.dart';

class CloudSyncRepository {
  final SupabaseClient? _supabaseOverride;
  final ProgressRepository _progressRepository;
  final Connectivity _connectivity;

  static const String _pendingSyncKey = 'pending_cloud_sync_data';

  CloudSyncRepository({
    SupabaseClient? supabaseClient,
    ProgressRepository? progressRepository,
    Connectivity? connectivity,
  })  : _supabaseOverride = supabaseClient,
        _progressRepository = progressRepository ?? ProgressRepository(),
        _connectivity = connectivity ?? Connectivity();

  SupabaseClient get _supabase => _supabaseOverride ?? SupabaseConfig.client;

  Future<void> syncProgressToCloud({
    required int xp,
    required int streak,
    required int hearts,
    int? weeklyXp,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return; // Cannot sync without auth

    final syncData = <String, dynamic>{
      'total_xp': xp,
      'streak_count': streak,
      'current_hearts': hearts,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (weeklyXp != null) {
      syncData['weekly_xp'] = weeklyXp;
    }

    final connectivityResult = await _connectivity.checkConnectivity();
    
    // Check if network is available
    if (connectivityResult.contains(ConnectivityResult.none)) {
      // Offline: Cache the state locally to sync later
      await _progressRepository.saveLocalState(_pendingSyncKey, jsonEncode(syncData));
      return;
    }

    try {
      // Network available: Try syncing
      await _supabase
          .from('profiles')
          .upsert({'id': user.id, ...syncData})
          .timeout(const Duration(seconds: 10));
      
      // Successfully synced, clear any pending cache
      await _progressRepository.saveLocalState(_pendingSyncKey, '');
    } catch (e) {
      // Request failed (e.g. timeout): Cache the state to retry later
      await _progressRepository.saveLocalState(_pendingSyncKey, jsonEncode(syncData));
    }
  }

  Future<void> retryPendingSync() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final connectivityResult = await _connectivity.checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) return;

    final pendingDataStr = await _progressRepository.getLocalState(_pendingSyncKey);
    if (pendingDataStr == null || pendingDataStr.isEmpty) return;

    try {
      final syncData = jsonDecode(pendingDataStr) as Map<String, dynamic>;
      await _supabase
          .from('profiles')
          .upsert({'id': user.id, ...syncData})
          .timeout(const Duration(seconds: 10));
      
      // Clear cache on success
      await _progressRepository.saveLocalState(_pendingSyncKey, '');
    } catch (_) {
      // Keep pending if it fails again
    }
  }

  Future<List<Map<String, dynamic>>> getDistrictLeaderboard(String district, {int limit = 30}) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('id, username, avatar_id, district, total_xp, weekly_xp, streak_count')
          .eq('district', district)
          .order('total_xp', ascending: false)
          .limit(limit)
          .timeout(const Duration(seconds: 10));
          
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getGlobalLeaderboard({int limit = 30}) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('id, username, avatar_id, district, total_xp, weekly_xp, streak_count')
          .order('total_xp', ascending: false)
          .limit(limit)
          .timeout(const Duration(seconds: 10));
          
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getStreakLeaderboard({int limit = 10}) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('id, username, avatar_id, district, total_xp, weekly_xp, streak_count')
          .order('streak_count', ascending: false)
          .limit(limit)
          .timeout(const Duration(seconds: 10));
          
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      return [];
    }
  }
}
