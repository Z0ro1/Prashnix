import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/widget_sync_service.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/state/user_state.dart';
import '../../domain/models/streak_model.dart';
import '../../domain/services/streak_engine_service.dart';
import '../../../profile/data/repositories/progress_repository.dart';
import '../../../leaderboard/data/repositories/cloud_sync_repository.dart';

final streakProvider = NotifierProvider<StreakNotifier, StreakInfo>(StreakNotifier.new);

class StreakNotifier extends Notifier<StreakInfo> {
  final ProgressRepository _repo = ProgressRepository();
  final CloudSyncRepository _cloudSync = CloudSyncRepository();
  final StreakEngineService _engine = StreakEngineService();
  Completer<void>? _initCompleter;

  @override
  StreakInfo build() {
    _initCompleter = Completer<void>();
    Future.microtask(() => _loadStreakData());
    return const StreakInfo();
  }

  String getIstTodayString([DateTime? date]) => _engine.getIstDateString(date);

  String getIstYesterdayString() => _engine.getYesterdayString(_engine.getIstDateString());

  DateTime parseIstDate(String dateStr) => _engine.parseIstDate(dateStr);

  /// Ensures initial SQLite load completes before any state mutations run.
  Future<void> _ensureInitialized() async {
    if (_initCompleter != null && !_initCompleter!.isCompleted) {
      await _initCompleter!.future;
    }
  }

  Future<void> _loadStreakData() async {
    try {
      final currentStreakStr = await _repo.getLocalState('streak_count') ?? '0';
      final longestStreakStr = await _repo.getLocalState('streak_longest') ?? '0';
      final freezesStr = await _repo.getLocalState('streak_freezes') ?? '2';
      final isEquippedStr = await _repo.getLocalState('streak_freeze_equipped') ?? '1';
      final activeDatesStr = await _repo.getLocalState('streak_active_dates');
      final frozenDatesStr = await _repo.getLocalState('streak_frozen_dates');
      final dailyMetaStr = await _repo.getLocalState('streak_daily_activity');
      final lastActiveDate = await _repo.getLocalState('streak_last_active_date');

      int currentStreak = int.tryParse(currentStreakStr) ?? 0;
      int longestStreak = int.tryParse(longestStreakStr) ?? 0;
      int freezes = (int.tryParse(freezesStr) ?? 2).clamp(0, 2);
      bool isEquipped = isEquippedStr == '1';

      Set<String> activeDates = {};
      if (activeDatesStr != null && activeDatesStr.isNotEmpty) {
        try {
          final list = jsonDecode(activeDatesStr) as List;
          activeDates = list.map((e) => e.toString()).toSet();
        } catch (_) {}
      }

      Set<String> frozenDates = {};
      if (frozenDatesStr != null && frozenDatesStr.isNotEmpty) {
        try {
          final list = jsonDecode(frozenDatesStr) as List;
          frozenDates = list.map((e) => e.toString()).toSet();
        } catch (_) {}
      }

      Map<String, DailyActivityRecord> dailyActivity = {};
      if (dailyMetaStr != null && dailyMetaStr.isNotEmpty) {
        try {
          final map = jsonDecode(dailyMetaStr) as Map<String, dynamic>;
          dailyActivity = map.map((key, val) => MapEntry(
            key,
            DailyActivityRecord.fromMap(val as Map<String, dynamic>),
          ));
        } catch (_) {}
      }

      // Reconcile streak state against missed days using pure engine service
      final todayStr = _engine.getIstDateString();
      final recon = _engine.reconcileStreakState(
        currentStreak: currentStreak,
        longestStreak: longestStreak,
        streakFreezes: freezes,
        isFreezeEquipped: isEquipped,
        activeDates: activeDates,
        frozenDates: frozenDates,
        lastActiveDate: lastActiveDate,
        todayStr: todayStr,
      );

      currentStreak = recon.newStreak;
      longestStreak = recon.newLongestStreak;
      freezes = recon.newFreezes;
      frozenDates = recon.newFrozenDates;

      // If freezes were consumed or streak was broken, persist changes to SQLite immediately
      if (recon.freezesUsed || recon.streakBroken) {
        await _repo.saveLocalStateBatch({
          'streak_count': currentStreak.toString(),
          'streak_longest': longestStreak.toString(),
          'streak_freezes': freezes.toString(),
          'streak_frozen_dates': jsonEncode(frozenDates.toList()),
        });
        ref.read(userStoreProvider.notifier).updateStreak(currentStreak);
        _repo.syncAllLocalProgressToCloud();
      }

      state = StreakInfo(
        currentStreak: currentStreak,
        longestStreak: longestStreak,
        streakFreezes: freezes,
        isFreezeEquipped: isEquipped,
        activeDates: activeDates,
        frozenDates: frozenDates,
        dailyActivity: dailyActivity,
        lastActiveDate: lastActiveDate,
      );

      // Sync updated streak to native home screen widget
      final user = ref.read(userStoreProvider);
      final isDoneToday = activeDates.contains(todayStr);
      WidgetSyncService.syncStreakWidget(
        streakCount: currentStreak,
        isPracticedToday: isDoneToday,
        heartCount: user.heartCount,
      );

      // Evaluate streak danger notification (Scheduled at 9:00 PM if not practiced today)
      NotificationService().evaluateAndScheduleStreakReminder(completedToday: isDoneToday);
    } catch (e) {
      debugPrint('[StreakNotifier] Error loading streak data: $e');
    } finally {
      if (_initCompleter != null && !_initCompleter!.isCompleted) {
        _initCompleter!.complete();
      }
    }
  }

  /// Public method called on app resume to reconcile streak when crossing midnight.
  Future<void> reconcileStreak() async {
    await _ensureInitialized();
    final todayStr = _engine.getIstDateString();

    final recon = _engine.reconcileStreakState(
      currentStreak: state.currentStreak,
      longestStreak: state.longestStreak,
      streakFreezes: state.streakFreezes,
      isFreezeEquipped: state.isFreezeEquipped,
      activeDates: state.activeDates,
      frozenDates: state.frozenDates,
      lastActiveDate: state.lastActiveDate,
      todayStr: todayStr,
    );

    if (recon.freezesUsed || recon.streakBroken) {
      state = state.copyWith(
        currentStreak: recon.newStreak,
        longestStreak: recon.newLongestStreak,
        streakFreezes: recon.newFreezes,
        frozenDates: recon.newFrozenDates,
      );

      await _repo.saveLocalStateBatch({
        'streak_count': recon.newStreak.toString(),
        'streak_longest': recon.newLongestStreak.toString(),
        'streak_freezes': recon.newFreezes.toString(),
        'streak_frozen_dates': jsonEncode(recon.newFrozenDates.toList()),
      });

      ref.read(userStoreProvider.notifier).updateStreak(recon.newStreak);
      _repo.syncAllLocalProgressToCloud();

      final user = ref.read(userStoreProvider);
      final isDoneToday = state.activeDates.contains(todayStr);
      WidgetSyncService.syncStreakWidget(
        streakCount: recon.newStreak,
        isPracticedToday: isDoneToday,
        heartCount: user.heartCount,
      );
      NotificationService().evaluateAndScheduleStreakReminder(completedToday: isDoneToday);
    }
  }

  /// Reloads streak metadata cleanly from SQLite after a cloud sync / manual refresh.
  Future<void> refreshFromStorage() async {
    _initCompleter ??= Completer<void>();
    await _loadStreakData();
  }

  /// Records practice activity (completing a lesson or quiz).
  /// Automatically computes streak progression, IST date, and cloud sync.
  /// Returns `true` if this practice legitimately incremented the streak count.
  Future<bool> recordDailyActivity({int xpEarned = 30}) async {
    await _ensureInitialized();

    final todayStr = _engine.getIstDateString();
    final eval = _engine.evaluatePractice(
      currentStreak: state.currentStreak,
      longestStreak: state.longestStreak,
      activeDates: state.activeDates,
      frozenDates: state.frozenDates,
      lastActiveDate: state.lastActiveDate,
      practiceDate: todayStr,
    );

    final dailyActivity = Map<String, DailyActivityRecord>.from(state.dailyActivity);
    final currentRecord = dailyActivity[todayStr] ?? const DailyActivityRecord();

    final updatedRecord = DailyActivityRecord(
      lessonsCompleted: currentRecord.lessonsCompleted + 1,
      xpEarned: currentRecord.xpEarned + xpEarned,
    );
    dailyActivity[todayStr] = updatedRecord;

    state = state.copyWith(
      currentStreak: eval.newStreak,
      longestStreak: eval.newLongestStreak,
      activeDates: eval.newActiveDates,
      dailyActivity: dailyActivity,
      lastActiveDate: eval.newLastActiveDate,
    );

    // Save ground truth to SQLite in a single batch
    await _repo.saveLocalStateBatch({
      'streak_count': eval.newStreak.toString(),
      'streak_longest': eval.newLongestStreak.toString(),
      'streak_active_dates': jsonEncode(eval.newActiveDates.toList()),
      'streak_daily_activity': jsonEncode(
        dailyActivity.map((k, v) => MapEntry(k, v.toMap())),
      ),
      'streak_last_active_date': eval.newLastActiveDate,
    });

    // Immediately persist full streak state to cloud for uninstall protection
    _repo.syncAllLocalProgressToCloud();

    // Update UserStore ground truth
    ref.read(userStoreProvider.notifier).updateStreak(eval.newStreak);

    // Sync to Supabase
    final user = ref.read(userStoreProvider);
    _cloudSync.syncProgressToCloud(
      xp: user.totalXp,
      weeklyXp: user.weeklyXp,
      streak: eval.newStreak,
      hearts: user.heartCount,
    );

    // Sync real-time streak extension to home screen widget
    WidgetSyncService.syncStreakWidget(
      streakCount: eval.newStreak,
      isPracticedToday: true,
      heartCount: user.heartCount,
    );

    // Cancel 9 PM streak alarm since daily practice is secured
    NotificationService().evaluateAndScheduleStreakReminder(completedToday: true);

    return eval.streakIncremented;
  }

  Future<void> equipOrRefillFreeze() async {
    await _ensureInitialized();

    const maxFreezes = 2;
    if (state.streakFreezes >= maxFreezes && state.isFreezeEquipped) {
      return;
    }

    final newFreezes = math.min(maxFreezes, state.streakFreezes + 1);
    state = state.copyWith(
      streakFreezes: newFreezes,
      isFreezeEquipped: true,
    );

    await _repo.saveLocalStateBatch({
      'streak_freezes': newFreezes.toString(),
      'streak_freeze_equipped': '1',
    });

    _repo.syncAllLocalProgressToCloud();
  }
}
