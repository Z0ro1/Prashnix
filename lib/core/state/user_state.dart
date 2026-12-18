import 'dart:math' as math;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../config/supabase_config.dart';
import '../../features/profile/data/repositories/progress_repository.dart';
import '../../features/gamification/domain/services/heart_engine_service.dart';
import '../../features/gamification/domain/services/xp_engine_service.dart';

part 'user_state.g.dart';

class UserModel {
  final String username;
  final int heartCount;
  final int streakCount;
  final int totalXp;
  final int weeklyXp;
  final String selectedDistrict;
  final String avatarId;

  const UserModel({
    this.username = '',
    this.heartCount = 5,
    this.streakCount = 0,
    this.totalXp = 0,
    this.weeklyXp = 0,
    this.selectedDistrict = 'Beginner District',
    this.avatarId = '',
  });

  UserModel copyWith({
    String? username,
    int? heartCount,
    int? streakCount,
    int? totalXp,
    int? weeklyXp,
    String? selectedDistrict,
    String? avatarId,
  }) {
    return UserModel(
      username: username ?? this.username,
      heartCount: heartCount ?? this.heartCount,
      streakCount: streakCount ?? this.streakCount,
      totalXp: totalXp ?? this.totalXp,
      weeklyXp: weeklyXp ?? this.weeklyXp,
      selectedDistrict: selectedDistrict ?? this.selectedDistrict,
      avatarId: avatarId ?? this.avatarId,
    );
  }
}

@Riverpod(keepAlive: true)
class UserStore extends _$UserStore {
  static const String _pendingSyncKey = 'pending_cloud_sync';

  @override
  UserModel build() {
    Future.microtask(() => initFromLocal());
    return const UserModel();
  }

  /// Loads cached ground truth from local SQLite on startup or offline fallback.
  Future<void> initFromLocal() async {
    try {
      final repo = ProgressRepository();
      final engine = XpEngineService();
      final localXpStr = await repo.getLocalState('total_xp');
      final localWeeklyXpStr = await repo.getLocalState('weekly_xp');
      final localWeekKey = await repo.getLocalState('current_week_key');
      final currentWeekKey = engine.getCurrentWeekKey();
      final localStreakStr = await repo.getLocalState('streak_count');
      final localHeartsStr = await repo.getLocalState('current_hearts');

      final localXp = localXpStr != null ? int.tryParse(localXpStr) : null;
      final rawWeeklyXp = localWeeklyXpStr != null ? int.tryParse(localWeeklyXpStr) ?? 0 : 0;
      final localStreak = localStreakStr != null ? int.tryParse(localStreakStr) : null;
      final localHearts = localHeartsStr != null ? int.tryParse(localHeartsStr) : null;

      final reconciledWeek = engine.reconcileWeeklyXp(
        localWeeklyXp: rawWeeklyXp,
        localWeekKey: localWeekKey,
        cloudWeeklyXp: null,
        currentWeekKey: currentWeekKey,
      );

      if (reconciledWeek.weekRolloverOccurred) {
        await repo.saveLocalStateBatch({
          'weekly_xp': '0',
          'current_week_key': currentWeekKey,
        });
      }

      final cachedUsername = await repo.getLocalState('cached_username');
      final cachedAvatar = await repo.getLocalState('cached_avatar_id');
      final cachedDistrict = await repo.getLocalState('cached_district');

      state = state.copyWith(
        username: (cachedUsername != null && cachedUsername.isNotEmpty) ? cachedUsername : state.username,
        avatarId: (cachedAvatar != null && cachedAvatar.isNotEmpty) ? cachedAvatar : state.avatarId,
        selectedDistrict: (cachedDistrict != null && cachedDistrict.isNotEmpty) ? cachedDistrict : state.selectedDistrict,
        totalXp: localXp ?? state.totalXp,
        weeklyXp: reconciledWeek.weeklyXp,
        streakCount: localStreak ?? state.streakCount,
        heartCount: localHearts ?? state.heartCount,
      );
    } catch (_) {
      // Local DB read error fallback
    }
  }

  Future<void> incrementStreak() async {
    final newValue = state.streakCount + 1;
    state = state.copyWith(streakCount: newValue);
    try {
      await ProgressRepository().saveLocalState('streak_count', newValue.toString());
    } catch (_) {}
    await _syncToSupabase({'streak_count': newValue});
  }

  Future<void> updateStreak(int streak) async {
    state = state.copyWith(streakCount: streak);
    try {
      await ProgressRepository().saveLocalState('streak_count', streak.toString());
    } catch (_) {}
    await _syncToSupabase({'streak_count': streak});
  }

  Future<void> addXp(int xp) async {
    final engine = XpEngineService();
    final validatedXp = engine.validateReward(xp);
    if (validatedXp <= 0) return;

    final repo = ProgressRepository();
    final currentWeekKey = engine.getCurrentWeekKey();
    final localWeekKey = await repo.getLocalState('current_week_key');
    int currentWeekly = state.weeklyXp;
    if (localWeekKey != null && localWeekKey != currentWeekKey) {
      currentWeekly = 0;
    }

    final newTotalXp = state.totalXp + validatedXp;
    final newWeeklyXp = currentWeekly + validatedXp;
    state = state.copyWith(
      totalXp: newTotalXp,
      weeklyXp: newWeeklyXp,
    );

    try {
      await repo.saveLocalStateBatch({
        'total_xp': newTotalXp.toString(),
        'weekly_xp': newWeeklyXp.toString(),
        'current_week_key': currentWeekKey,
      });
    } catch (_) {}

    await _syncToSupabase({
      'total_xp': newTotalXp,
      'weekly_xp': newWeeklyXp,
    });
  }

  Future<void> useHeart() async {
    if (state.heartCount > 0) {
      final newValue = state.heartCount - 1;
      state = state.copyWith(heartCount: newValue);
      try {
        await ProgressRepository().saveLocalState('current_hearts', newValue.toString());
      } catch (_) {}
      await _syncToSupabase({'current_hearts': newValue});
    }
  }

  Future<void> updateHearts(int count) async {
    final clamped = count.clamp(0, HeartEngineService.maxHearts);
    state = state.copyWith(heartCount: clamped);
    try {
      await ProgressRepository().saveLocalState('current_hearts', clamped.toString());
    } catch (_) {}
    await _syncToSupabase({'current_hearts': clamped});
  }

  Future<void> updateUsername(String username) async {
    state = state.copyWith(username: username);
    try {
      await ProgressRepository().saveLocalState('cached_username', username);
    } catch (_) {}
    await _syncToSupabase({'username': username});
  }

  Future<void> resetHearts() async {
    state = state.copyWith(heartCount: HeartEngineService.maxHearts);
    try {
      await ProgressRepository().saveLocalState(
        'current_hearts',
        '${HeartEngineService.maxHearts}',
      );
    } catch (_) {}
    await _syncToSupabase({'current_hearts': HeartEngineService.maxHearts});
  }

  Future<void> updateProfile({String? username, String? avatarId, String? selectedDistrict}) async {
    state = state.copyWith(
      username: username ?? state.username,
      avatarId: avatarId ?? state.avatarId,
      selectedDistrict: selectedDistrict ?? state.selectedDistrict,
    );

    final updates = <String, dynamic>{};
    final localBatch = <String, String>{};

    if (username != null && username.isNotEmpty) {
      updates['username'] = username;
      localBatch['cached_username'] = username;
    }
    if (avatarId != null && avatarId.isNotEmpty) {
      updates['avatar_id'] = avatarId;
      localBatch['cached_avatar_id'] = avatarId;
    }
    if (selectedDistrict != null && selectedDistrict.isNotEmpty) {
      updates['district'] = selectedDistrict;
      localBatch['cached_district'] = selectedDistrict;
    }

    if (localBatch.isNotEmpty) {
      try {
        await ProgressRepository().saveLocalStateBatch(localBatch);
      } catch (_) {}
    }

    if (updates.isNotEmpty) {
      await _syncToSupabase(updates);
    }
  }

  void setProfile({
    required String username,
    required String avatarId,
    required String selectedDistrict,
    int? streakCount,
    int? totalXp,
    int? weeklyXp,
    int? heartCount,
  }) {
    state = state.copyWith(
      username: username,
      avatarId: avatarId,
      selectedDistrict: selectedDistrict,
      streakCount: streakCount ?? state.streakCount,
      totalXp: totalXp ?? state.totalXp,
      weeklyXp: weeklyXp ?? state.weeklyXp,
      heartCount: heartCount ?? state.heartCount,
    );
  }

  /// Refreshes profile, XP, weekly XP, streak, district, avatar, and hearts.
  /// When [preferCloud] is true and no failed offline edits are pending,
  /// fresh values from Supabase `profiles` take precedence over stale SQLite cache.
  Future<void> refreshProfile({bool preferCloud = false}) async {
    await initFromLocal();

    try {
      final user = SupabaseConfig.client.auth.currentUser;
      if (user == null) return;

      final response = await SupabaseConfig.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (response == null) return;

      final repo = ProgressRepository();
      final xpEngine = XpEngineService();
      final engine = HeartEngineService();

      final hasPendingLocal = (await repo.getLocalState(_pendingSyncKey)) == '1';
      final cloudUsername = (response['username'] as String?)?.trim();
      final cloudAvatar = (response['avatar_id'] as String?)?.trim();
      final cloudDistrict = (response['district'] as String?)?.trim();
      final cloudXp = (response['total_xp'] as num?)?.toInt() ?? 0;
      final cloudWeeklyXp = (response['weekly_xp'] as num?)?.toInt();
      final cloudStreak = (response['streak_count'] as num?)?.toInt() ?? 0;
      final cloudHearts = (response['current_hearts'] as num?)?.toInt();
      final cloudUpdatedAtStr = response['updated_at'] as String?;
      final cloudUpdatedAt = cloudUpdatedAtStr != null ? DateTime.tryParse(cloudUpdatedAtStr) : null;

      final currentWeekKey = xpEngine.getCurrentWeekKey();
      final localWeekKey = await repo.getLocalState('current_week_key');
      final localHeartsStr = await repo.getLocalState('current_hearts');
      final localHearts = localHeartsStr != null ? int.tryParse(localHeartsStr) : null;
      final lastRegenStr = await repo.getLocalState('last_heart_regen_time');
      final lastRegenTime = lastRegenStr != null ? DateTime.tryParse(lastRegenStr) : null;

      final bool acceptCloudTruth = preferCloud && !hasPendingLocal;

      final int resolvedXp = acceptCloudTruth
          ? cloudXp
          : math.max(state.totalXp, cloudXp);
      final int resolvedStreak = acceptCloudTruth
          ? cloudStreak
          : math.max(state.streakCount, cloudStreak);

      int resolvedWeeklyXp;
      if (acceptCloudTruth) {
        final cloudWeekIsCurrent = cloudUpdatedAt == null ||
            xpEngine.getCurrentWeekKey(cloudUpdatedAt) == currentWeekKey;
        resolvedWeeklyXp = cloudWeekIsCurrent ? (cloudWeeklyXp ?? 0) : 0;
      } else {
        final reconciledWeek = xpEngine.reconcileWeeklyXp(
          localWeeklyXp: state.weeklyXp,
          localWeekKey: localWeekKey,
          cloudWeeklyXp: cloudWeeklyXp,
          currentWeekKey: currentWeekKey,
        );
        resolvedWeeklyXp = reconciledWeek.weeklyXp;
      }

      int resolvedHearts;
      bool shouldUpdateRegenAnchor = false;
      if (acceptCloudTruth && cloudHearts != null) {
        resolvedHearts = cloudHearts;
        if (cloudHearts != localHearts ||
            lastRegenTime == null ||
            (cloudUpdatedAt != null && cloudUpdatedAt.isAfter(lastRegenTime))) {
          shouldUpdateRegenAnchor = true;
          if (cloudUpdatedAt != null && cloudHearts < HeartEngineService.maxHearts) {
            final cloudEval = engine.calculateRegeneratedHearts(cloudHearts, cloudUpdatedAt);
            if (cloudEval.updatedHearts > resolvedHearts) {
              resolvedHearts = cloudEval.updatedHearts;
            }
          }
        } else if (cloudHearts < HeartEngineService.maxHearts) {
          final localEval = engine.calculateRegeneratedHearts(resolvedHearts, lastRegenTime);
          if (localEval.updatedHearts > resolvedHearts) {
            resolvedHearts = localEval.updatedHearts;
          }
        }
      } else {
        resolvedHearts = localHearts ?? cloudHearts ?? state.heartCount;
        if (lastRegenTime != null) {
          final localEval = engine.calculateRegeneratedHearts(resolvedHearts, lastRegenTime);
          if (localEval.updatedHearts > resolvedHearts) {
            resolvedHearts = localEval.updatedHearts;
          }
        } else if (cloudHearts != null && cloudUpdatedAt != null) {
          final cloudEval = engine.calculateRegeneratedHearts(cloudHearts, cloudUpdatedAt);
          if (cloudEval.updatedHearts > resolvedHearts) {
            resolvedHearts = cloudEval.updatedHearts;
          }
        }
      }
      resolvedHearts = resolvedHearts.clamp(0, HeartEngineService.maxHearts);

      final resolvedUsername = (cloudUsername != null && cloudUsername.isNotEmpty)
          ? cloudUsername
          : state.username;
      final resolvedAvatar = (cloudAvatar != null && cloudAvatar.isNotEmpty)
          ? cloudAvatar
          : state.avatarId;
      final resolvedDistrict = (cloudDistrict != null && cloudDistrict.isNotEmpty)
          ? cloudDistrict
          : state.selectedDistrict;

      state = state.copyWith(
        username: resolvedUsername,
        avatarId: resolvedAvatar,
        selectedDistrict: resolvedDistrict,
        streakCount: resolvedStreak,
        totalXp: resolvedXp,
        weeklyXp: resolvedWeeklyXp,
        heartCount: resolvedHearts,
      );

      final localSaveBatch = <String, String>{
        'total_xp': resolvedXp.toString(),
        'weekly_xp': resolvedWeeklyXp.toString(),
        'current_week_key': currentWeekKey,
        'streak_count': resolvedStreak.toString(),
        'current_hearts': resolvedHearts.toString(),
        if (resolvedUsername.isNotEmpty) 'cached_username': resolvedUsername,
        if (resolvedAvatar.isNotEmpty) 'cached_avatar_id': resolvedAvatar,
        if (resolvedDistrict.isNotEmpty) 'cached_district': resolvedDistrict,
      };
      if (shouldUpdateRegenAnchor) {
        final anchor = (cloudUpdatedAt ?? DateTime.now()).toUtc();
        localSaveBatch['last_heart_regen_time'] = anchor.toIso8601String();
        final todayIst = engine.getIstDateString();
        if (cloudUpdatedAt == null || engine.getIstDateString(anchor) == todayIst) {
          localSaveBatch['last_heart_refill_date'] = todayIst;
        }
      }
      await repo.saveLocalStateBatch(localSaveBatch);

      if (!acceptCloudTruth &&
          (resolvedXp > cloudXp ||
              resolvedStreak > cloudStreak ||
              resolvedWeeklyXp > (cloudWeeklyXp ?? 0))) {
        await _syncToSupabase({
          'total_xp': resolvedXp,
          'weekly_xp': resolvedWeeklyXp,
          'streak_count': resolvedStreak,
          'current_hearts': resolvedHearts,
        });
      } else if (hasPendingLocal) {
        await repo.saveLocalState(_pendingSyncKey, '0');
      }

      if (response['weekly_test_level'] != null) {
        await repo.saveLocalState(
          'highest_unlocked_level',
          response['weekly_test_level'].toString(),
        );
      }

      // Restore non-profile progress_data keys (preserve freshly resolved top-level profile metrics)
      final progressData = response['progress_data'];
      if (progressData != null && progressData is Map) {
        const topLevelManagedKeys = {
          'total_xp',
          'weekly_xp',
          'current_week_key',
          'streak_count',
          'current_hearts',
          'cached_username',
          'cached_avatar_id',
          'cached_district',
          'last_heart_regen_time',
          'pending_cloud_sync',
        };
        final batch = <String, String>{};
        for (final entry in progressData.entries) {
          final k = entry.key.toString();
          if (topLevelManagedKeys.contains(k)) continue;
          final v = entry.value?.toString();
          if (v != null) {
            batch[k] = v;
          }
        }
        if (batch.isNotEmpty) {
          await repo.saveLocalStateBatch(batch);
        }
      }
    } catch (_) {
      // Offline fallback: State remains safely loaded from local SQLite
    }
  }

  Future<void> _syncToSupabase(Map<String, dynamic> updates) async {
    try {
      final userId = SupabaseConfig.client.auth.currentUser?.id;
      if (userId == null) return;

      updates['updated_at'] = DateTime.now().toIso8601String();

      await SupabaseConfig.client
          .from('profiles')
          .update(updates)
          .eq('id', userId);

      await ProgressRepository().saveLocalState(_pendingSyncKey, '0');
      ProgressRepository().syncAllLocalProgressToCloud();
    } catch (_) {
      try {
        await ProgressRepository().saveLocalState(_pendingSyncKey, '1');
      } catch (_) {}
    }
  }
}
