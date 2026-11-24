import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/features/gamification/domain/services/xp_engine_service.dart';

void main() {
  late XpEngineService engine;

  setUp(() {
    engine = XpEngineService();
  });

  group('XpEngineService - Week Keys & Rollover', () {
    test('getCurrentWeekKey returns consistent YYYY_Www format', () {
      final now = DateTime.utc(2026, 11, 17, 10, 0); // Tuesday of Week 47
      final weekKey = engine.getCurrentWeekKey(now);
      expect(weekKey, '2026_W47');
    });

    test('reconcileWeeklyXp resets weekly XP to 0 on new week rollover', () {
      final result = engine.reconcileWeeklyXp(
        localWeeklyXp: 850,
        localWeekKey: '2026_W46', // Past week
        cloudWeeklyXp: 850,
        currentWeekKey: '2026_W47', // New week
      );

      expect(result.weeklyXp, 0);
      expect(result.currentWeekKey, '2026_W47');
      expect(result.weekRolloverOccurred, isTrue);
    });

    test('reconcileWeeklyXp applies high-water mark within the same week', () {
      final result = engine.reconcileWeeklyXp(
        localWeeklyXp: 350,
        localWeekKey: '2026_W47',
        cloudWeeklyXp: 200,
        currentWeekKey: '2026_W47',
      );

      // Local offline earnings ahead of cloud are preserved
      expect(result.weeklyXp, 350);
      expect(result.weekRolloverOccurred, isFalse);
    });

    test('reconcileWeeklyXp resolves higher cloud weekly XP on fresh device', () {
      final result = engine.reconcileWeeklyXp(
        localWeeklyXp: 0,
        localWeekKey: '2026_W47',
        cloudWeeklyXp: 450,
        currentWeekKey: '2026_W47',
      );

      expect(result.weeklyXp, 450);
      expect(result.weekRolloverOccurred, isFalse);
    });
  });

  group('XpEngineService - Reward Validation & Security Caps', () {
    test('validateReward rejects negative or zero XP', () {
      expect(engine.validateReward(-100), 0);
      expect(engine.validateReward(0), 0);
    });

    test('validateReward allows legitimate amounts', () {
      expect(engine.validateReward(30), 30);
      expect(engine.validateReward(100), 100);
      expect(engine.validateReward(1000), 1000);
    });

    test('validateReward clamps excessive exploit XP to max cap', () {
      expect(engine.validateReward(999999), 1500);
      expect(engine.validateReward(2000), 1500);
    });
  });

  group('XpEngineService - Lesson Completion Bonuses', () {
    test('Weekly test awards 1000 XP', () {
      final bonus = engine.calculateCompletionBonus(
        isWeeklyTest: true,
        mistakesCount: 0,
      );
      expect(bonus, 1000);
    });

    test('Perfect lesson with 0 mistakes awards 100 XP', () {
      final bonus = engine.calculateCompletionBonus(
        isWeeklyTest: false,
        mistakesCount: 0,
      );
      expect(bonus, 100);
    });

    test('Standard lesson with mistakes awards 30 XP', () {
      final bonus = engine.calculateCompletionBonus(
        isWeeklyTest: false,
        mistakesCount: 2,
      );
      expect(bonus, 30);
    });
  });

  group('XpEngineService - Question Keys Deduplication', () {
    test('Uses question id when available', () {
      final key = engine.getQuestionKey('uuid_123', 'Some Question', 0);
      expect(key, 'q_uuid_123');
    });

    test('Uses question text hash when id is null', () {
      final key1 = engine.getQuestionKey(null, 'What is the capital of Maharashtra?', 0);
      final key2 = engine.getQuestionKey(null, 'What is the capital of Maharashtra?', 5);
      // Even if fallback index changes on retry, deterministic hash matches!
      expect(key1, key2);
    });
  });

  group('XpEngineService - High-Water Mark & League Tiers', () {
    test('resolveTotalXp never downgrades', () {
      expect(engine.resolveTotalXp(1200, 800), 1200);
      expect(engine.resolveTotalXp(500, 1500), 1500);
      expect(engine.resolveTotalXp(-10, 200), 200);
    });

    test('getLeagueTier maps XP correctly', () {
      expect(engine.getLeagueTier(0).name, 'Bronze League');
      expect(engine.getLeagueTier(500).name, 'Bronze League');
      expect(engine.getLeagueTier(800).name, 'Silver League');
      expect(engine.getLeagueTier(2500).name, 'Gold League');
      expect(engine.getLeagueTier(6000).name, 'Platinum League');
      expect(engine.getLeagueTier(12500).name, 'Diamond League');
      expect(engine.getLeagueTier(25000).name, 'Champion League');
    });
  });
}
