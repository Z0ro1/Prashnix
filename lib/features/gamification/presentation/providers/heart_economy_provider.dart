import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/state/user_state.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../domain/services/heart_engine_service.dart';
import '../../../leaderboard/data/repositories/cloud_sync_repository.dart';
import '../../../profile/data/repositories/progress_repository.dart';

part 'heart_economy_provider.g.dart';

@Riverpod(keepAlive: true)
class HeartEconomy extends _$HeartEconomy {
  late final HeartEngineService _engine;
  late final CloudSyncRepository _cloudSync;
  final ProgressRepository _progressRepo = ProgressRepository();
  bool _isEvaluating = false;
  Timer? _periodicTimer;

  static const int maxDailyHeartAds = 4;

  @override
  int build() {
    _engine = HeartEngineService();
    _cloudSync = CloudSyncRepository();

    // Trigger immediate evaluation on provider construction
    Future.microtask(() => checkAndApplyRegeneration());

    // Background timer: runs every 30 seconds to catch midnight IST reset & rolling regens
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      checkAndApplyRegeneration();
    });

    ref.onDispose(() {
      _periodicTimer?.cancel();
    });

    return 0; 
  }

  String _getIstDateString([DateTime? date]) {
    final istLocation = _engine.istLocation;
    final istTime = tz.TZDateTime.from((date ?? DateTime.now()).toUtc(), istLocation);
    return '${istTime.year}-${istTime.month.toString().padLeft(2, '0')}-${istTime.day.toString().padLeft(2, '0')}';
  }

  /// Evaluates passive regeneration (1 heart every 2 hours)
  /// and midnight IST resets based on SQLite persisted checkpoints.
  Future<HeartEngineResult> checkAndApplyRegeneration() async {
    if (_isEvaluating) {
      return HeartEngineResult(
        updatedHearts: ref.read(userStoreProvider).heartCount,
        nextRegenTime: DateTime.now().toUtc(),
        secondsUntilNextRegen: state,
      );
    }
    _isEvaluating = true;

    try {
      final user = ref.read(userStoreProvider);
      final nowUtc = DateTime.now().toUtc();
      final todayIstStr = _getIstDateString(nowUtc);
      final lastRefillDate = await _progressRepo.getLocalState('last_heart_refill_date');
      final lastRegenStr = await _progressRepo.getLocalState('last_heart_regen_time');
      final localHeartsStr = await _progressRepo.getLocalState('current_hearts');
      
      // Ground truth: Use local SQLite if present, fallback to in-memory state
      final effectiveHearts = localHeartsStr != null 
          ? (int.tryParse(localHeartsStr) ?? user.heartCount) 
          : user.heartCount;

      final istLocation = _engine.istLocation;
      final nowIst = tz.TZDateTime.from(nowUtc, istLocation);
      final todayMidnightIst = tz.TZDateTime(istLocation, nowIst.year, nowIst.month, nowIst.day);

      DateTime? lastRegenTime = lastRegenStr != null ? DateTime.tryParse(lastRegenStr) : null;
      final lastRegenIst = lastRegenTime != null ? tz.TZDateTime.from(lastRegenTime.toUtc(), istLocation) : null;

      // 1. Midnight IST Daily Reset
      // Triggered if:
      // - lastRefillDate was never recorded (first launch / fresh update)
      // - OR lastRefillDate is from a previous calendar day (IST)
      // - OR lastRegenIst was before today's IST midnight
      final isNewDay = lastRefillDate == null || 
                       lastRefillDate != todayIstStr || 
                       (lastRegenIst != null && lastRegenIst.isBefore(todayMidnightIst));

      if (isNewDay) {
        debugPrint('[HeartEconomy] Midnight IST triggered! Resetting to 5 hearts and resetting ad limits.');
        await _progressRepo.saveLocalState('last_heart_refill_date', todayIstStr);
        await _progressRepo.saveLocalState('current_hearts', '${HeartEngineService.maxHearts}');
        await _progressRepo.saveLocalState('ad_hearts_date', todayIstStr);
        await _progressRepo.saveLocalState('ad_hearts_count', '0');
        await _progressRepo.saveLocalState('ad_date', todayIstStr);
        await _progressRepo.saveLocalState('ad_count', '0');
        await _progressRepo.saveLocalState('last_heart_regen_time', nowUtc.toIso8601String());

        ref.read(userStoreProvider.notifier).updateHearts(HeartEngineService.maxHearts);
        NotificationService().cancelNotification(NotificationService.idHeartsRestored);

        _cloudSync.syncProgressToCloud(
          xp: user.totalXp,
          streak: user.streakCount,
          hearts: HeartEngineService.maxHearts,
        );
        state = 0;
        return HeartEngineResult(
          updatedHearts: HeartEngineService.maxHearts,
          nextRegenTime: nowUtc,
          secondsUntilNextRegen: 0,
        );
      }

      // 2. Rolling 2-Hour Passive Regeneration
      lastRegenTime ??= nowUtc;
      final result = _engine.calculateRegeneratedHearts(effectiveHearts, lastRegenTime, nowTime: nowUtc);

      if (result.updatedHearts != user.heartCount) {
        ref.read(userStoreProvider.notifier).updateHearts(result.updatedHearts);
        await _progressRepo.saveLocalState('current_hearts', result.updatedHearts.toString());
        
        _cloudSync.syncProgressToCloud(
          xp: user.totalXp,
          streak: user.streakCount,
          hearts: result.updatedHearts,
        );
      }

      await _progressRepo.saveLocalState('last_heart_regen_time', result.nextRegenTime.toUtc().toIso8601String());
      state = result.secondsUntilNextRegen;

      // Manage Heart Restored notification (schedule if low, cancel if full)
      if (result.updatedHearts >= HeartEngineService.maxHearts) {
        NotificationService().cancelNotification(NotificationService.idHeartsRestored);
      } else {
        final totalSeconds = _engine.calculateSecondsUntilFull(result.updatedHearts, result.nextRegenTime, nowTime: nowUtc);
        NotificationService().scheduleHeartsRestoredNotification(secondsRemaining: totalSeconds);
      }

      return result;
    } catch (e) {
      debugPrint('[HeartEconomy] Error during heart regeneration check: $e');
      return HeartEngineResult(
        updatedHearts: ref.read(userStoreProvider).heartCount,
        nextRegenTime: DateTime.now().toUtc(),
        secondsUntilNextRegen: state,
      );
    } finally {
      _isEvaluating = false;
    }
  }

  void evaluateRegeneration(DateTime lastRegenTime) {
    checkAndApplyRegeneration();
  }

  /// Deducts 2 hearts when starting a lesson.
  /// If hearts drop below max, starts or maintains the regeneration timer.
  bool attemptLessonLaunch() {
    final user = ref.read(userStoreProvider);
    if (_engine.canLaunchLesson(user.heartCount)) {
      final previousHearts = user.heartCount;
      final newHearts = (previousHearts - HeartEngineService.heartCostPerLesson).clamp(0, HeartEngineService.maxHearts);
      final nowUtc = DateTime.now().toUtc();
      
      ref.read(userStoreProvider.notifier).updateHearts(newHearts);
      _progressRepo.saveLocalState('current_hearts', newHearts.toString());
      
      // If we just dropped from max hearts (or last_heart_regen_time wasn't initialized), start timer from right now
      if (previousHearts >= HeartEngineService.maxHearts) {
        _progressRepo.saveLocalState('last_heart_regen_time', nowUtc.toIso8601String());
        state = HeartEngineService.regenIntervalMinutes * 60;
      }

      // Schedule heart restored notification accurately
      final totalSeconds = _engine.calculateSecondsUntilFull(newHearts, nowUtc, nowTime: nowUtc);
      NotificationService().scheduleHeartsRestoredNotification(secondsRemaining: totalSeconds);

      _cloudSync.syncProgressToCloud(
        xp: user.totalXp,
        streak: user.streakCount,
        hearts: newHearts,
      );
      return true;
    }
    return false;
  }

  void applyMistakePenalty() {
    // Zero deduction on wrong answers as per requirements
  }

  void applyStreakBonus(int consecutiveCorrect) {
    final bonus = _engine.calculateStreakBonus(consecutiveCorrect);
    if (bonus > 0) {
      addHearts(bonus);
    }
  }

  void addHearts(int amount) {
    final user = ref.read(userStoreProvider);
    final newHearts = (user.heartCount + amount).clamp(0, HeartEngineService.maxHearts);
    final nowUtc = DateTime.now().toUtc();
    ref.read(userStoreProvider.notifier).updateHearts(newHearts);
    _progressRepo.saveLocalState('current_hearts', newHearts.toString());
    
    if (newHearts >= HeartEngineService.maxHearts) {
      state = 0;
      _progressRepo.saveLocalState('last_heart_regen_time', nowUtc.toIso8601String());
      NotificationService().cancelNotification(NotificationService.idHeartsRestored);
    } else {
      final totalSeconds = _engine.calculateSecondsUntilFull(newHearts, nowUtc, nowTime: nowUtc);
      NotificationService().scheduleHeartsRestoredNotification(secondsRemaining: totalSeconds);
    }
    
    _cloudSync.syncProgressToCloud(
      xp: user.totalXp,
      streak: user.streakCount,
      hearts: newHearts,
    );
  }

  void refillFull() {
    addHearts(HeartEngineService.maxHearts);
  }

  Future<int> getDailyHeartAdCount() async {
    final todayStr = _getIstDateString();
    final dateStr = await _progressRepo.getLocalState('ad_hearts_date') ?? await _progressRepo.getLocalState('ad_date');
    final countStr = await _progressRepo.getLocalState('ad_hearts_count') ?? await _progressRepo.getLocalState('ad_count');

    if (dateStr == todayStr) {
      return int.tryParse(countStr ?? '0') ?? 0;
    }
    return 0; // New day (midnight IST reset), return 0
  }

  Future<bool> canWatchHeartAd() async {
    final currentCount = await getDailyHeartAdCount();
    final user = ref.read(userStoreProvider);
    return currentCount < maxDailyHeartAds && user.heartCount < HeartEngineService.maxHearts;
  }

  /// Claims reward for watching an ad: grants +2 hearts up to max 5.
  Future<bool> rewardAdWatched() async {
    // Check and apply any pending regeneration / reset first
    await checkAndApplyRegeneration();

    final user = ref.read(userStoreProvider);
    final todayStr = _getIstDateString();
    final currentCount = await getDailyHeartAdCount();

    if (currentCount >= maxDailyHeartAds) {
      debugPrint('[HeartEconomy] Cannot reward: daily ad limit reached ($currentCount/$maxDailyHeartAds)');
      return false; // Limit reached: max 4 ads per day
    }

    if (user.heartCount >= HeartEngineService.maxHearts) {
      debugPrint('[HeartEconomy] Cannot reward: user already at full hearts (${user.heartCount}/5)');
      return false; // Already full
    }

    final newCount = currentCount + 1;
    await _progressRepo.saveLocalState('ad_hearts_date', todayStr);
    await _progressRepo.saveLocalState('ad_hearts_count', newCount.toString());
    await _progressRepo.saveLocalState('ad_date', todayStr);
    await _progressRepo.saveLocalState('ad_count', newCount.toString());
    
    final newHearts = (user.heartCount + 2).clamp(0, HeartEngineService.maxHearts);
    final nowUtc = DateTime.now().toUtc();
    ref.read(userStoreProvider.notifier).updateHearts(newHearts);
    await _progressRepo.saveLocalState('current_hearts', newHearts.toString());
    
    if (newHearts >= HeartEngineService.maxHearts) {
      state = 0;
      await _progressRepo.saveLocalState('last_heart_regen_time', nowUtc.toIso8601String());
      NotificationService().cancelNotification(NotificationService.idHeartsRestored);
    } else {
      final totalSeconds = _engine.calculateSecondsUntilFull(newHearts, nowUtc, nowTime: nowUtc);
      state = totalSeconds % (HeartEngineService.regenIntervalMinutes * 60);
      NotificationService().scheduleHeartsRestoredNotification(secondsRemaining: totalSeconds);
    }

    _cloudSync.syncProgressToCloud(
      xp: user.totalXp,
      streak: user.streakCount,
      hearts: newHearts,
    );
    
    debugPrint('[HeartEconomy] Successfully rewarded ad! Hearts: ${user.heartCount} -> $newHearts, Ads today: $newCount/$maxDailyHeartAds');
    return true;
  }
}
