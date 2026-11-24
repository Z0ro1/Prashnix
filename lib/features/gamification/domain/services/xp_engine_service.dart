import 'dart:math' as math;
import 'package:timezone/timezone.dart' as tz;
import 'heart_engine_service.dart';
import '../models/league_tier.dart';

/// Pure domain result of reconciling weekly XP across week boundaries and cloud states.
class ReconciledWeeklyXpResult {
  final int weeklyXp;
  final String currentWeekKey;
  final bool weekRolloverOccurred;

  const ReconciledWeeklyXpResult({
    required this.weeklyXp,
    required this.currentWeekKey,
    required this.weekRolloverOccurred,
  });
}

/// High-integrity pure domain service for XP and Gem economy in Indian Standard Time (IST).
class XpEngineService {
  final tz.Location istLocation;

  // Maximum single transaction XP limit to prevent hacking / overflows
  static const int maxSingleTransactionXp = 1500;

  // Question XP constants
  static const int xpPerCorrectQuestion = 2;
  static const int standardLessonCompletionBonus = 30;
  static const int perfectLessonCompletionBonus = 100;
  static const int weeklyTestCompletionBonus = 1000;
  static const int milestoneChestBonus = 100;
  static const int timedExamWeeklyBonus = 500;

  XpEngineService({tz.Location? location})
      : istLocation = location ?? HeartEngineService().istLocation;

  /// Returns 'YYYY_Www' in Indian Standard Time (IST) (e.g. '2026_W47').
  /// A week begins on Monday at 00:00:00 IST and ends on Sunday at 23:59:59 IST.
  String getCurrentWeekKey([DateTime? date]) {
    final ist = tz.TZDateTime.from((date ?? DateTime.now()).toUtc(), istLocation);
    // Calculate ISO-8601 week number
    final dayOfYear = int.parse(_getDayOfYear(ist));
    final wday = ist.weekday; // 1 = Monday, 7 = Sunday
    // Week starts on Monday
    final weekNumber = ((dayOfYear - wday + 10) / 7).floor();

    final year = ist.year;
    // Handle year boundary cases
    if (weekNumber < 1) {
      return '${year - 1}_W52';
    } else if (weekNumber > 52 && ist.month == 1) {
      return '${year}_W01';
    } else if (weekNumber > 52 && ist.month == 12 && wday < 4) {
      return '${year + 1}_W01';
    }

    final paddedWeek = weekNumber.toString().padLeft(2, '0');
    return '${year}_W$paddedWeek';
  }

  String _getDayOfYear(DateTime date) {
    final diff = date.difference(DateTime.utc(date.year, 1, 1));
    return (diff.inDays + 1).toString();
  }

  /// Calculates seconds remaining until the current week ends (Sunday 23:59:59 IST).
  int secondsUntilWeeklyReset([DateTime? now]) {
    final istNow = tz.TZDateTime.from((now ?? DateTime.now()).toUtc(), istLocation);
    // Find next Monday 00:00:00 IST
    final daysUntilMonday = 7 - (istNow.weekday - 1);
    final daysToAdd = daysUntilMonday == 0 ? 7 : daysUntilMonday;

    final nextMondayMidnight = tz.TZDateTime(
      istLocation,
      istNow.year,
      istNow.month,
      istNow.day + daysToAdd,
      0,
      0,
      0,
    );

    final diffSeconds = nextMondayMidnight.difference(istNow).inSeconds;
    return math.max(0, diffSeconds);
  }

  /// Validates and sanitizes XP amount for a transaction.
  /// Rejects negative, NaN, or zero values and caps at [maxSingleTransactionXp].
  int validateReward(int xp, {int maxCap = maxSingleTransactionXp}) {
    if (xp <= 0) return 0;
    return math.min(xp, maxCap);
  }

  /// Calculates completion bonus for lessons, tests, and sprints.
  int calculateCompletionBonus({
    required bool isWeeklyTest,
    required int mistakesCount,
  }) {
    if (isWeeklyTest) {
      return weeklyTestCompletionBonus;
    } else if (mistakesCount == 0) {
      return perfectLessonCompletionBonus;
    } else {
      return standardLessonCompletionBonus;
    }
  }

  /// Computes deterministic question key to prevent duplicate awards on retry queues.
  String getQuestionKey(String? questionId, String questionText, int fallbackIndex) {
    if (questionId != null && questionId.trim().isNotEmpty) {
      return 'q_$questionId';
    }
    final hash = questionText.trim().toLowerCase().hashCode;
    return 'q_text_$hash';
  }

  /// Reconciles weekly XP across week boundaries and cloud state.
  /// Automatically resets weekly XP to 0 when transitioning to a new week.
  ReconciledWeeklyXpResult reconcileWeeklyXp({
    required int localWeeklyXp,
    required String? localWeekKey,
    required int? cloudWeeklyXp,
    required String currentWeekKey,
  }) {
    // 1. Week Rollover Check
    if (localWeekKey != null && localWeekKey != currentWeekKey) {
      // Local progress is from a past week -> fresh week starts at 0 XP
      return ReconciledWeeklyXpResult(
        weeklyXp: 0,
        currentWeekKey: currentWeekKey,
        weekRolloverOccurred: true,
      );
    }

    // 2. High-water mark resolution within the current active week
    final safeLocal = math.max(0, localWeeklyXp);
    final safeCloud = math.max(0, cloudWeeklyXp ?? 0);
    final resolvedWeeklyXp = math.max(safeLocal, safeCloud);

    return ReconciledWeeklyXpResult(
      weeklyXp: resolvedWeeklyXp,
      currentWeekKey: currentWeekKey,
      weekRolloverOccurred: false,
    );
  }

  /// Resolves lifetime Total XP with high-water mark resolution.
  int resolveTotalXp(int localXp, int cloudXp) {
    return math.max(math.max(0, localXp), math.max(0, cloudXp));
  }

  /// Returns the League Tier for a given Total XP.
  LeagueTier getLeagueTier(int totalXp) {
    return LeagueTier.fromXp(totalXp);
  }
}
