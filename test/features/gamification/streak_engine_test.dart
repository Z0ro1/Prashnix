import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/features/gamification/domain/services/streak_engine_service.dart';

void main() {
  late StreakEngineService engine;

  setUp(() {
    engine = StreakEngineService();
  });

  group('StreakEngineService - Pure Calendar Math', () {
    test('calendarDaysBetween calculates exact calendar day difference', () {
      expect(engine.calendarDaysBetween('2026-11-10', '2026-11-10'), 0);
      expect(engine.calendarDaysBetween('2026-11-10', '2026-11-11'), 1);
      expect(engine.calendarDaysBetween('2026-11-10', '2026-11-12'), 2);
      expect(engine.calendarDaysBetween('2026-11-10', '2026-11-15'), 5);
      expect(engine.calendarDaysBetween('2026-11-15', '2026-11-10'), -5);
    });

    test('getYesterdayString and getTomorrowString', () {
      expect(engine.getYesterdayString('2026-11-17'), '2026-11-16');
      expect(engine.getYesterdayString('2026-03-01'), '2026-02-28');
      expect(engine.getTomorrowString('2026-11-17'), '2026-11-18');
      expect(engine.getTomorrowString('2026-12-31'), '2027-01-01');
    });

    test('getDatesBetween returns list of intermediate days', () {
      expect(engine.getDatesBetween('2026-11-10', '2026-11-11'), isEmpty);
      expect(
        engine.getDatesBetween('2026-11-10', '2026-11-13'),
        ['2026-11-11', '2026-11-12'],
      );
    });
  });

  group('StreakEngineService - Practice Evaluation', () {
    test('First practice ever sets streak to 1', () {
      final result = engine.evaluatePractice(
        currentStreak: 0,
        longestStreak: 0,
        activeDates: {},
        frozenDates: {},
        lastActiveDate: null,
        practiceDate: '2026-11-17',
      );

      expect(result.newStreak, 1);
      expect(result.newLongestStreak, 1);
      expect(result.newLastActiveDate, '2026-11-17');
      expect(result.streakIncremented, isTrue);
      expect(result.newActiveDates.contains('2026-11-17'), isTrue);
    });

    test('Consecutive day practice increments streak', () {
      final result = engine.evaluatePractice(
        currentStreak: 5,
        longestStreak: 5,
        activeDates: {'2026-11-16'},
        frozenDates: {},
        lastActiveDate: '2026-11-16',
        practiceDate: '2026-11-17',
      );

      expect(result.newStreak, 6);
      expect(result.newLongestStreak, 6);
      expect(result.newLastActiveDate, '2026-11-17');
      expect(result.streakIncremented, isTrue);
      expect(result.newActiveDates, containsAll(['2026-11-16', '2026-11-17']));
    });

    test('Second practice on same day does NOT increment streak', () {
      final result = engine.evaluatePractice(
        currentStreak: 5,
        longestStreak: 5,
        activeDates: {'2026-11-17'},
        frozenDates: {},
        lastActiveDate: '2026-11-17',
        practiceDate: '2026-11-17',
      );

      expect(result.newStreak, 5);
      expect(result.newLongestStreak, 5);
      expect(result.streakIncremented, isFalse);
    });

    test('Practice on frozen yesterday continues streak', () {
      // User was frozen on Nov 16, now practices on Nov 17
      final result = engine.evaluatePractice(
        currentStreak: 4,
        longestStreak: 4,
        activeDates: {'2026-11-15'},
        frozenDates: {'2026-11-16'},
        lastActiveDate: '2026-11-15',
        practiceDate: '2026-11-17',
      );

      expect(result.newStreak, 5);
      expect(result.newLongestStreak, 5);
      expect(result.streakIncremented, isTrue);
      expect(result.newLastActiveDate, '2026-11-17');
    });

    test('Restored cloud account preserves and extends streak', () {
      final result = engine.evaluatePractice(
        currentStreak: 12,
        longestStreak: 12,
        activeDates: {},
        frozenDates: {},
        lastActiveDate: null,
        practiceDate: '2026-11-17',
      );

      expect(result.newStreak, 13);
      expect(result.newLongestStreak, 13);
      expect(result.streakIncremented, isTrue);
    });

    test('Anti-Cheat: Practicing on date in past does not increment streak', () {
      final result = engine.evaluatePractice(
        currentStreak: 5,
        longestStreak: 5,
        activeDates: {'2026-11-17'},
        frozenDates: {},
        lastActiveDate: '2026-11-17',
        practiceDate: '2026-11-15', // Date before lastActiveDate
      );

      expect(result.newStreak, 5);
      expect(result.streakIncremented, isFalse);
    });
  });

  group('StreakEngineService - Missed Days & Freeze Reconciliation', () {
    test('Practiced yesterday: no change, streak active', () {
      final result = engine.reconcileStreakState(
        currentStreak: 7,
        longestStreak: 7,
        streakFreezes: 2,
        isFreezeEquipped: true,
        activeDates: {'2026-11-16'},
        frozenDates: {},
        lastActiveDate: '2026-11-16',
        todayStr: '2026-11-17',
      );

      expect(result.newStreak, 7);
      expect(result.newFreezes, 2);
      expect(result.streakBroken, isFalse);
      expect(result.freezesUsed, isFalse);
    });

    test('Missed 1 day WITH 1 freeze: freeze consumed, streak preserved', () {
      // Last active Nov 15, today is Nov 17. Missed Nov 16.
      final result = engine.reconcileStreakState(
        currentStreak: 10,
        longestStreak: 10,
        streakFreezes: 1,
        isFreezeEquipped: true,
        activeDates: {'2026-11-15'},
        frozenDates: {},
        lastActiveDate: '2026-11-15',
        todayStr: '2026-11-17',
      );

      expect(result.newStreak, 10);
      expect(result.newFreezes, 0);
      expect(result.streakBroken, isFalse);
      expect(result.freezesUsed, isTrue);
      expect(result.newlyConsumedFreezes, ['2026-11-16']);
      expect(result.newFrozenDates.contains('2026-11-16'), isTrue);
    });

    test('Missed 1 day with 0 freezes: streak breaks to 0', () {
      final result = engine.reconcileStreakState(
        currentStreak: 10,
        longestStreak: 10,
        streakFreezes: 0,
        isFreezeEquipped: true,
        activeDates: {'2026-11-15'},
        frozenDates: {},
        lastActiveDate: '2026-11-15',
        todayStr: '2026-11-17',
      );

      expect(result.newStreak, 0);
      expect(result.newLongestStreak, 10);
      expect(result.streakBroken, isTrue);
      expect(result.freezesUsed, isFalse);
    });

    test('Missed 2 consecutive days WITH 2 freezes: 2 freezes consumed, streak preserved', () {
      // Last active Nov 14, today is Nov 17. Missed Nov 15 & Nov 16.
      final result = engine.reconcileStreakState(
        currentStreak: 15,
        longestStreak: 15,
        streakFreezes: 2,
        isFreezeEquipped: true,
        activeDates: {'2026-11-14'},
        frozenDates: {},
        lastActiveDate: '2026-11-14',
        todayStr: '2026-11-17',
      );

      expect(result.newStreak, 15);
      expect(result.newFreezes, 0);
      expect(result.streakBroken, isFalse);
      expect(result.freezesUsed, isTrue);
      expect(result.newlyConsumedFreezes, ['2026-11-15', '2026-11-16']);
      expect(result.newFrozenDates, containsAll(['2026-11-15', '2026-11-16']));
    });

    test('Missed 2 consecutive days with only 1 freeze: 1 freeze consumed, streak broken', () {
      // Last active Nov 14, today is Nov 17. Missed Nov 15 & 16.
      final result = engine.reconcileStreakState(
        currentStreak: 15,
        longestStreak: 15,
        streakFreezes: 1,
        isFreezeEquipped: true,
        activeDates: {'2026-11-14'},
        frozenDates: {},
        lastActiveDate: '2026-11-14',
        todayStr: '2026-11-17',
      );

      expect(result.newStreak, 0);
      expect(result.streakBroken, isTrue);
      expect(result.newlyConsumedFreezes, ['2026-11-15']);
      expect(result.newFreezes, 0);
    });

    test('Missed 5 days: streaks breaks to 0 even with 2 freezes', () {
      final result = engine.reconcileStreakState(
        currentStreak: 20,
        longestStreak: 20,
        streakFreezes: 2,
        isFreezeEquipped: true,
        activeDates: {'2026-11-10'},
        frozenDates: {},
        lastActiveDate: '2026-11-10',
        todayStr: '2026-11-16',
      );

      expect(result.newStreak, 0);
      expect(result.streakBroken, isTrue);
      expect(result.newLongestStreak, 20);
    });

    test('Already frozen days are not re-consumed', () {
      // Nov 15 was already frozen. Nov 16 is missed today.
      final result = engine.reconcileStreakState(
        currentStreak: 10,
        longestStreak: 10,
        streakFreezes: 1,
        isFreezeEquipped: true,
        activeDates: {'2026-11-14'},
        frozenDates: {'2026-11-15'},
        lastActiveDate: '2026-11-14',
        todayStr: '2026-11-17',
      );

      expect(result.newStreak, 10);
      expect(result.newFreezes, 0);
      expect(result.newlyConsumedFreezes, ['2026-11-16']);
      expect(result.newFrozenDates, containsAll(['2026-11-15', '2026-11-16']));
    });
  });
}
