import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/features/gamification/domain/services/heart_engine_service.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  late HeartEngineService engine;
  late tz.Location istLocation;

  setUpAll(() {
    tz_data.initializeTimeZones();
    istLocation = tz.getLocation('Asia/Kolkata');
  });

  setUp(() {
    engine = HeartEngineService();
  });

  group('HeartEngineService - Midnight IST Reset Tests', () {
    test('User with 1 heart at 11:30 PM IST yesterday gets full 5 hearts at 00:01 AM IST today', () {
      final yesterdayNightIst = tz.TZDateTime(istLocation, 2026, 11, 16, 23, 30);
      final todayMorningIst = tz.TZDateTime(istLocation, 2026, 11, 17, 0, 1);

      final result = engine.calculateRegeneratedHearts(
        1,
        yesterdayNightIst.toUtc(),
        nowTime: todayMorningIst.toUtc(),
      );

      expect(result.updatedHearts, equals(5));
      expect(result.secondsUntilNextRegen, equals(0));
    });

    test('User with 0 hearts at 6:00 PM yesterday gets full 5 hearts at 7:30 AM today', () {
      final yesterdayEvening = tz.TZDateTime(istLocation, 2026, 11, 16, 18, 0);
      final todayMorning = tz.TZDateTime(istLocation, 2026, 11, 17, 7, 30);

      final result = engine.calculateRegeneratedHearts(
        0,
        yesterdayEvening.toUtc(),
        nowTime: todayMorning.toUtc(),
      );

      expect(result.updatedHearts, equals(5));
      expect(result.secondsUntilNextRegen, equals(0));
    });

    test('User with 5 hearts already retains 5 hearts on a new day', () {
      final yesterday = tz.TZDateTime(istLocation, 2026, 11, 16, 12, 0);
      final today = tz.TZDateTime(istLocation, 2026, 11, 17, 12, 0);

      final result = engine.calculateRegeneratedHearts(
        5,
        yesterday.toUtc(),
        nowTime: today.toUtc(),
      );

      expect(result.updatedHearts, equals(5));
      expect(result.secondsUntilNextRegen, equals(0));
    });
  });

  group('HeartEngineService - 2-Hour Rolling Regeneration Tests', () {
    test('Less than 2 hours passed: retains heart count and returns accurate remaining seconds', () {
      final start = tz.TZDateTime(istLocation, 2026, 11, 17, 10, 0);
      final after90Mins = tz.TZDateTime(istLocation, 2026, 11, 17, 11, 30);

      final result = engine.calculateRegeneratedHearts(
        2,
        start.toUtc(),
        nowTime: after90Mins.toUtc(),
      );

      expect(result.updatedHearts, equals(2));
      // 120 mins - 90 mins = 30 mins = 1800 seconds
      expect(result.secondsUntilNextRegen, equals(1800));
    });

    test('Exactly 2 hours passed: credits +1 heart and resets timer to 2 hours', () {
      final start = tz.TZDateTime(istLocation, 2026, 11, 17, 10, 0);
      final after2Hours = tz.TZDateTime(istLocation, 2026, 11, 17, 12, 0);

      final result = engine.calculateRegeneratedHearts(
        2,
        start.toUtc(),
        nowTime: after2Hours.toUtc(),
      );

      expect(result.updatedHearts, equals(3));
      expect(result.secondsUntilNextRegen, equals(7200)); // 2 hours
    });

    test('4 hours passed: credits +2 hearts', () {
      final start = tz.TZDateTime(istLocation, 2026, 11, 17, 10, 0);
      final after4Hours = tz.TZDateTime(istLocation, 2026, 11, 17, 14, 0);

      final result = engine.calculateRegeneratedHearts(
        1,
        start.toUtc(),
        nowTime: after4Hours.toUtc(),
      );

      expect(result.updatedHearts, equals(3));
      expect(result.secondsUntilNextRegen, equals(7200));
    });

    test('8 hours passed on same day: credits +4 hearts and caps at max 5', () {
      final start = tz.TZDateTime(istLocation, 2026, 11, 17, 10, 0);
      final after8Hours = tz.TZDateTime(istLocation, 2026, 11, 17, 18, 0);

      final result = engine.calculateRegeneratedHearts(
        2,
        start.toUtc(),
        nowTime: after8Hours.toUtc(),
      );

      expect(result.updatedHearts, equals(5));
      expect(result.secondsUntilNextRegen, equals(0));
    });

    test('12 hours passed: strictly capped at max 5 hearts', () {
      final start = tz.TZDateTime(istLocation, 2026, 11, 17, 8, 0);
      final after12Hours = tz.TZDateTime(istLocation, 2026, 11, 17, 20, 0);

      final result = engine.calculateRegeneratedHearts(
        0,
        start.toUtc(),
        nowTime: after12Hours.toUtc(),
      );

      expect(result.updatedHearts, equals(5));
      expect(result.secondsUntilNextRegen, equals(0));
    });
  });

  group('HeartEngineService - Anti-Cheat Clock Rollback Protection', () {
    test('Clock turned backward does not grant extra hearts', () {
      final now = tz.TZDateTime(istLocation, 2026, 11, 17, 10, 0);
      final futureCheckpoint = tz.TZDateTime(istLocation, 2026, 11, 17, 12, 0); // device moved back

      final result = engine.calculateRegeneratedHearts(
        2,
        futureCheckpoint.toUtc(),
        nowTime: now.toUtc(),
      );

      expect(result.updatedHearts, equals(2));
      expect(result.secondsUntilNextRegen, equals(7200));
    });
  });

  group('HeartEngineService - Lesson Launch & Economy Validation', () {
    test('canLaunchLesson requires at least 2 hearts', () {
      expect(engine.canLaunchLesson(5), isTrue);
      expect(engine.canLaunchLesson(3), isTrue);
      expect(engine.canLaunchLesson(2), isTrue);
      expect(engine.canLaunchLesson(1), isFalse);
      expect(engine.canLaunchLesson(0), isFalse);
    });

    test('calculateStreakBonus awards +2 hearts every 5 consecutive correct answers', () {
      expect(engine.calculateStreakBonus(0), equals(0));
      expect(engine.calculateStreakBonus(3), equals(0));
      expect(engine.calculateStreakBonus(5), equals(2));
      expect(engine.calculateStreakBonus(9), equals(0));
      expect(engine.calculateStreakBonus(10), equals(2));
    });
  });

  group('HeartEngineService - calculateSecondsUntilFull Tests', () {
    test('Already full returns 0', () {
      final now = tz.TZDateTime(istLocation, 2026, 11, 17, 10, 0);
      final seconds = engine.calculateSecondsUntilFull(5, now.toUtc(), nowTime: now.toUtc());
      expect(seconds, equals(0));
    });

    test('At 11:30 PM with 1 heart, returns 1800s (30 mins to midnight reset, not 8 hours)', () {
      final nightTime = tz.TZDateTime(istLocation, 2026, 11, 17, 23, 30);
      final seconds = engine.calculateSecondsUntilFull(1, nightTime.toUtc(), nowTime: nightTime.toUtc());
      // Midnight is 30 minutes away = 1800 seconds
      expect(seconds, equals(1800));
    });

    test('At 10:00 AM with 4 hearts, returns 7200s (2 hours to passive refill)', () {
      final morningTime = tz.TZDateTime(istLocation, 2026, 11, 17, 10, 0);
      final seconds = engine.calculateSecondsUntilFull(4, morningTime.toUtc(), nowTime: morningTime.toUtc());
      // 1 missing heart = 2 hours = 7200s (midnight is 14 hours away)
      expect(seconds, equals(7200));
    });
  });
}
