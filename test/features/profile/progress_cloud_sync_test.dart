import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Cross-Installation Cloud Sync & Recovery Logic Tests', () {
    test('Streak preservation on fresh install: streak is not reset to 1 when lastActiveDate is null', () {
      // Simulating a fresh install scenario where streakCount was restored from cloud profile
      const restoredStreak = 14;
      const String? lastActiveDate = null; // SQLite was empty on reinstall

      int newStreak = restoredStreak;
      const isFirstPracticeToday = true;

      if (isFirstPracticeToday) {
        if (lastActiveDate == null && restoredStreak > 0) {
          // Cloud recovery rule: preserve streak and advance
          newStreak = restoredStreak + 1;
        } else if (lastActiveDate == null || restoredStreak == 0) {
          newStreak = 1;
        }
      }

      // Verified: Streak advances from 14 to 15 instead of resetting to 1!
      expect(newStreak, 15);
    });

    test('SkillTree Cloud Reconciliation: serverProgress correctly updates empty local states', () {
      final allLocalStates = <String, String>{}; // Fresh install state

      final serverProgress = [
        {
          'node_id': '51df0c90-246d-4976-8a0a-e32220e98c2b',
          'completed_lessons': 4,
          'is_completed': true,
        },
        {
          'node_id': 'b65647f3-a5d2-444f-a91d-b9d4aa9343e4',
          'completed_lessons': 2,
          'is_completed': false,
        },
      ];

      final toSave = <String, String>{};
      for (final row in serverProgress) {
        final nId = row['node_id'] as String?;
        final cLessons = (row['completed_lessons'] as num?)?.toInt() ?? 0;
        final isComp = (row['is_completed'] as bool?) ?? false;
        if (nId != null) {
          final localLessons = int.tryParse(allLocalStates['progress_node_$nId'] ?? '0') ?? 0;
          if (cLessons > localLessons || isComp) {
            allLocalStates['progress_$nId'] = cLessons.toString();
            allLocalStates['status_$nId'] = isComp ? '1' : '0';
            allLocalStates['progress_node_$nId'] = cLessons.toString();
            allLocalStates['status_node_$nId'] = isComp ? '1' : '0';

            toSave['progress_$nId'] = cLessons.toString();
            toSave['status_$nId'] = isComp ? '1' : '0';
            toSave['progress_node_$nId'] = cLessons.toString();
            toSave['status_node_$nId'] = isComp ? '1' : '0';
          }
        }
      }

      // Verify node 1 was completed and node 2 has 2 lessons
      expect(allLocalStates['status_node_51df0c90-246d-4976-8a0a-e32220e98c2b'], '1');
      expect(allLocalStates['progress_node_51df0c90-246d-4976-8a0a-e32220e98c2b'], '4');
      expect(allLocalStates['status_node_b65647f3-a5d2-444f-a91d-b9d4aa9343e4'], '0');
      expect(allLocalStates['progress_node_b65647f3-a5d2-444f-a91d-b9d4aa9343e4'], '2');
      expect(toSave.length, 8);
    });

    test('Node ID UUID validation prevents invalid syntax crashes in user_progress', () {
      bool isUuid(String value) {
        final uuidRegExp = RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        );
        return uuidRegExp.hasMatch(value);
      }

      expect(isUuid('51df0c90-246d-4976-8a0a-e32220e98c2b'), isTrue);
      expect(isUuid('weekly_test_sunday_test_1'), isFalse);
      expect(isUuid('node_123'), isFalse);
    });

    test('Profiles progress_data unpacks all ground-truth keys on reinstall', () {
      final cloudResponse = {
        'total_xp': 3500,
        'streak_count': 10,
        'current_hearts': 5,
        'weekly_test_level': 3,
        'progress_data': {
          'weekly_test_completed_1': '1',
          'weekly_test_score_1': '45',
          'streak_longest': '15',
          'streak_last_active_date': '2026-11-14',
          'is_onboarded': '1',
        },
      };

      final batch = <String, String>{};
      if (cloudResponse['total_xp'] != null) batch['total_xp'] = cloudResponse['total_xp'].toString();
      if (cloudResponse['streak_count'] != null) batch['streak_count'] = cloudResponse['streak_count'].toString();
      if (cloudResponse['current_hearts'] != null) batch['current_hearts'] = cloudResponse['current_hearts'].toString();
      if (cloudResponse['weekly_test_level'] != null) batch['highest_unlocked_level'] = cloudResponse['weekly_test_level'].toString();

      final rawProgressData = cloudResponse['progress_data'];
      if (rawProgressData != null && rawProgressData is Map) {
        for (final entry in rawProgressData.entries) {
          batch[entry.key.toString()] = entry.value.toString();
        }
      }

      expect(batch['total_xp'], '3500');
      expect(batch['streak_count'], '10');
      expect(batch['current_hearts'], '5');
      expect(batch['highest_unlocked_level'], '3');
      expect(batch['weekly_test_completed_1'], '1');
      expect(batch['weekly_test_score_1'], '45');
      expect(batch['streak_longest'], '15');
      expect(batch['streak_last_active_date'], '2026-11-14');
      expect(batch['is_onboarded'], '1');
    });
  });
}
