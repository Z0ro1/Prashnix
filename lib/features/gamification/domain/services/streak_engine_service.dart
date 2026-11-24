import 'dart:math' as math;
import 'package:timezone/timezone.dart' as tz;
import 'heart_engine_service.dart';

/// Pure domain result of reconciling streak over missed days.
class StreakReconciliationResult {
  final int newStreak;
  final int newLongestStreak;
  final int newFreezes;
  final Set<String> newFrozenDates;
  final List<String> newlyConsumedFreezes;
  final bool streakBroken;
  final bool freezesUsed;

  const StreakReconciliationResult({
    required this.newStreak,
    required this.newLongestStreak,
    required this.newFreezes,
    required this.newFrozenDates,
    required this.newlyConsumedFreezes,
    required this.streakBroken,
    required this.freezesUsed,
  });
}

/// Pure domain result of evaluating a practice session (quiz / lesson completion).
class StreakPracticeEvaluation {
  final int newStreak;
  final int newLongestStreak;
  final Set<String> newActiveDates;
  final String newLastActiveDate;
  final bool streakIncremented;

  const StreakPracticeEvaluation({
    required this.newStreak,
    required this.newLongestStreak,
    required this.newActiveDates,
    required this.newLastActiveDate,
    required this.streakIncremented,
  });
}

/// High-integrity pure domain service for streak calculations in IST.
class StreakEngineService {
  final tz.Location istLocation;

  StreakEngineService({tz.Location? location})
      : istLocation = location ?? HeartEngineService().istLocation;

  /// Returns 'YYYY-MM-DD' in Indian Standard Time (IST).
  String getIstDateString([DateTime? date]) {
    final ist = tz.TZDateTime.from((date ?? DateTime.now()).toUtc(), istLocation);
    final y = ist.year.toString();
    final m = ist.month.toString().padLeft(2, '0');
    final d = ist.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses 'YYYY-MM-DD' into UTC midnight DateTime for pure calendar arithmetic.
  DateTime parseIstDate(String dateStr) {
    final parts = dateStr.split('-');
    return DateTime.utc(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Calculates exact calendar day difference between two 'YYYY-MM-DD' strings.
  /// Positive if dateStr2 is after dateStr1.
  int calendarDaysBetween(String dateStr1, String dateStr2) {
    final d1 = parseIstDate(dateStr1);
    final d2 = parseIstDate(dateStr2);
    return d2.difference(d1).inDays;
  }

  /// Returns the day immediately preceding the given date in 'YYYY-MM-DD' format.
  String getYesterdayString(String dateStr) {
    final d = parseIstDate(dateStr).subtract(const Duration(days: 1));
    final y = d.year.toString();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Returns the day immediately following the given date in 'YYYY-MM-DD' format.
  String getTomorrowString(String dateStr) {
    final d = parseIstDate(dateStr).add(const Duration(days: 1));
    final y = d.year.toString();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Returns an ordered list of calendar dates strictly between [startDateStr] and [endDateStr].
  /// Exclusive of both endpoints.
  List<String> getDatesBetween(String startDateStr, String endDateStr) {
    final start = parseIstDate(startDateStr);
    final end = parseIstDate(endDateStr);
    final days = end.difference(start).inDays;
    if (days <= 1) return [];

    final result = <String>[];
    for (int i = 1; i < days; i++) {
      final current = start.add(Duration(days: i));
      final y = current.year.toString();
      final m = current.month.toString().padLeft(2, '0');
      final d = current.day.toString().padLeft(2, '0');
      result.add('$y-$m-$d');
    }
    return result;
  }

  /// Deterministically reconciles streak state against missed calendar days.
  /// Handles 1, 2, or multiple missed days with multi-freeze protection.
  StreakReconciliationResult reconcileStreakState({
    required int currentStreak,
    required int longestStreak,
    required int streakFreezes,
    required bool isFreezeEquipped,
    required Set<String> activeDates,
    required Set<String> frozenDates,
    required String? lastActiveDate,
    required String todayStr,
  }) {
    if (currentStreak <= 0 || lastActiveDate == null || lastActiveDate == todayStr) {
      return StreakReconciliationResult(
        newStreak: currentStreak,
        newLongestStreak: math.max(longestStreak, currentStreak),
        newFreezes: streakFreezes,
        newFrozenDates: Set<String>.from(frozenDates),
        newlyConsumedFreezes: const [],
        streakBroken: false,
        freezesUsed: false,
      );
    }

    final daysDiff = calendarDaysBetween(lastActiveDate, todayStr);
    if (daysDiff <= 1) {
      // Practiced yesterday (diff == 1) or today (diff == 0) -> streak is perfectly intact
      return StreakReconciliationResult(
        newStreak: currentStreak,
        newLongestStreak: math.max(longestStreak, currentStreak),
        newFreezes: streakFreezes,
        newFrozenDates: Set<String>.from(frozenDates),
        newlyConsumedFreezes: const [],
        streakBroken: false,
        freezesUsed: false,
      );
    }

    // Missed days exist between lastActiveDate and todayStr
    final missedDays = getDatesBetween(lastActiveDate, todayStr);
    int freezesRemaining = streakFreezes;
    final updatedFrozenDates = Set<String>.from(frozenDates);
    final consumed = <String>[];
    bool streakBroken = false;
    int calculatedStreak = currentStreak;

    for (final day in missedDays) {
      // If already active or previously protected by a freeze, skip
      if (activeDates.contains(day) || updatedFrozenDates.contains(day)) {
        continue;
      }

      // Day was missed. Try consuming a streak freeze if equipped
      if (isFreezeEquipped && freezesRemaining > 0) {
        freezesRemaining--;
        updatedFrozenDates.add(day);
        consumed.add(day);
      } else {
        // No freeze available for this missed day -> Streak is broken!
        calculatedStreak = 0;
        streakBroken = true;
        break;
      }
    }

    return StreakReconciliationResult(
      newStreak: calculatedStreak,
      newLongestStreak: math.max(longestStreak, calculatedStreak),
      newFreezes: freezesRemaining,
      newFrozenDates: updatedFrozenDates,
      newlyConsumedFreezes: consumed,
      streakBroken: streakBroken,
      freezesUsed: consumed.isNotEmpty,
    );
  }

  /// Evaluates the impact of completing daily activity on the current streak.
  StreakPracticeEvaluation evaluatePractice({
    required int currentStreak,
    required int longestStreak,
    required Set<String> activeDates,
    required Set<String> frozenDates,
    required String? lastActiveDate,
    required String practiceDate,
  }) {
    // 1. Anti-Cheat: If user sets clock backwards to a date before lastActiveDate, ignore
    if (lastActiveDate != null) {
      final daysDiff = calendarDaysBetween(lastActiveDate, practiceDate);
      if (daysDiff < 0) {
        // Attempting to record practice in the past -> maintain state
        return StreakPracticeEvaluation(
          newStreak: currentStreak,
          newLongestStreak: longestStreak,
          newActiveDates: activeDates,
          newLastActiveDate: lastActiveDate,
          streakIncremented: false,
        );
      }
    }

    // 2. Already practiced on this date
    if (activeDates.contains(practiceDate)) {
      return StreakPracticeEvaluation(
        newStreak: currentStreak,
        newLongestStreak: longestStreak,
        newActiveDates: activeDates,
        newLastActiveDate: practiceDate,
        streakIncremented: false,
      );
    }

    // 3. First practice on this date: check continuity
    final updatedActiveDates = Set<String>.from(activeDates)..add(practiceDate);
    final yesterdayStr = getYesterdayString(practiceDate);
    int newStreak;

    if (lastActiveDate == yesterdayStr || frozenDates.contains(yesterdayStr)) {
      // Consecutive calendar day or protected by freeze yesterday
      newStreak = currentStreak + 1;
    } else if (lastActiveDate == null && currentStreak > 0) {
      // Restored from cloud backup on fresh install
      newStreak = currentStreak + 1;
    } else {
      // First practice ever or gap occurred
      newStreak = 1;
    }

    final newLongest = math.max(longestStreak, newStreak);

    return StreakPracticeEvaluation(
      newStreak: newStreak,
      newLongestStreak: newLongest,
      newActiveDates: updatedActiveDates,
      newLastActiveDate: practiceDate,
      streakIncremented: true,
    );
  }
}
