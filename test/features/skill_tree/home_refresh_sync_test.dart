import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/core/theme/app_theme.dart';
import 'package:prashnix/features/gamification/domain/models/streak_model.dart';
import 'package:prashnix/features/gamification/domain/services/heart_engine_service.dart';
import 'package:prashnix/features/gamification/presentation/providers/heart_economy_provider.dart';
import 'package:prashnix/features/gamification/presentation/providers/streak_provider.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';
import 'package:prashnix/features/skill_tree/presentation/providers/skill_tree_provider.dart';
import 'package:prashnix/features/skill_tree/presentation/screens/home_screen.dart';

class _TestSettingsNotifier extends SettingsNotifier {
  @override
  SettingsState build() => const SettingsState(
        appLanguage: 'en',
        darkMode: false,
        soundEnabled: false,
        hapticsEnabled: false,
      );
}

class _FakeSyncUserStore extends UserStore {
  bool preferCloudSeen = false;
  int refreshCalls = 0;

  UserModel _nextCloudSnapshot = const UserModel(
    username: 'CadetTest',
    heartCount: 2,
    streakCount: 3,
    totalXp: 150,
    weeklyXp: 150,
    selectedDistrict: 'Pune',
    avatarId: 'Shlok.webp',
  );

  void stageCloudSnapshot(UserModel snapshot) {
    _nextCloudSnapshot = snapshot;
  }

  @override
  UserModel build() => const UserModel(
        username: 'CadetTest',
        heartCount: 2,
        streakCount: 3,
        totalXp: 150,
        weeklyXp: 150,
        selectedDistrict: 'Pune',
        avatarId: 'Shlok.webp',
      );

  @override
  Future<void> refreshProfile({bool preferCloud = false}) async {
    refreshCalls++;
    preferCloudSeen = preferCloud;
    state = _nextCloudSnapshot;
  }
}

class _FakeHeartEconomy extends HeartEconomy {
  @override
  int build() => 0;

  @override
  Future<HeartEngineResult> checkAndApplyRegeneration() async {
    return HeartEngineResult(
      updatedHearts: ref.read(userStoreProvider).heartCount,
      nextRegenTime: DateTime.now().toUtc(),
      secondsUntilNextRegen: 0,
    );
  }

  @override
  Future<int> getDailyHeartAdCount() async => 1;
}

class _FakeStreakNotifier extends StreakNotifier {
  @override
  StreakInfo build() => const StreakInfo(currentStreak: 3, streakFreezes: 1);

  @override
  Future<void> reconcileStreak() async {}

  @override
  Future<void> refreshFromStorage() async {
    state = state.copyWith(currentStreak: ref.read(userStoreProvider).streakCount);
  }
}

class _FakeSkillTreeNotifier extends SkillTreeNotifier {
  int buildCalls = 0;
  String nextUnitTitle = 'Unit 1 • Initial';

  @override
  FutureOr<List<SkillUnit>> build() {
    buildCalls++;
    return [
      SkillUnit(
        id: 'u1',
        unitNumber: 1,
        sectionNumber: 1,
        title: nextUnitTitle,
        colorHex: '#58CC02',
        nodes: [
          SkillNode(
            id: 'n1',
            title: 'मराठी व्याकरण • भाग 1',
            icon: 'book',
            status: NodeStatus.active,
            type: NodeType.standard,
            completedLessons: 1,
            totalLessons: 5,
          ),
        ],
      ),
    ];
  }
}

void main() {
  testWidgets(
    'Reloading HomeScreen, Heart option, and XP option refreshes AppBar, Home timeline, and modal stats',
    (tester) async {
      final fakeStore = _FakeSyncUserStore();
      final fakeTree = _FakeSkillTreeNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith(() => _TestSettingsNotifier()),
            userStoreProvider.overrideWith(() => fakeStore),
            heartEconomyProvider.overrideWith(() => _FakeHeartEconomy()),
            streakProvider.overrideWith(() => _FakeStreakNotifier()),
            skillTreeProvider.overrideWith(() => fakeTree),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Initial AppBar + Home values
      expect(find.text('Pune'), findsOneWidget);
      expect(find.text('150'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Unit 1 • Initial'), findsOneWidget);

      // Simulate backend/Supabase updates waiting in cloud
      fakeStore.stageCloudSnapshot(const UserModel(
        username: 'CadetTest',
        heartCount: 5,
        streakCount: 9,
        totalXp: 880,
        weeklyXp: 340,
        selectedDistrict: 'Nashik',
        avatarId: 'Shlok.webp',
      ));
      fakeTree.nextUnitTitle = 'Unit 1 • Updated';

      // Pull down on HomeScreen to reload everything
      await tester.drag(find.byType(RefreshIndicator), const Offset(0, 320));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(fakeStore.preferCloudSeen, isTrue);
      expect(fakeStore.refreshCalls, greaterThanOrEqualTo(1));
      expect(fakeTree.buildCalls, greaterThanOrEqualTo(2));

      // AppBar + Home timeline both reflect refreshed state
      expect(find.text('Nashik'), findsOneWidget);
      expect(find.text('880'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
      expect(find.text('Unit 1 • Updated'), findsOneWidget);

      // ── Open Heart Option & trigger in-modal reload ──
      fakeStore.stageCloudSnapshot(const UserModel(
        username: 'CadetTest',
        heartCount: 4,
        streakCount: 9,
        totalXp: 880,
        weeklyXp: 340,
        selectedDistrict: 'Nashik',
        avatarId: 'Shlok.webp',
      ));

      await tester.tap(find.text('5'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      // Sheet opens and syncs live to Hearts: 4 / 5 + AppBar updates to 4
      expect(find.text('Hearts: 4 / 5'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);

      // Stage new heart update & press the sheet Refresh button
      fakeStore.stageCloudSnapshot(const UserModel(
        username: 'CadetTest',
        heartCount: 5,
        streakCount: 9,
        totalXp: 880,
        weeklyXp: 340,
        selectedDistrict: 'Nashik',
        avatarId: 'Shlok.webp',
      ));
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Hearts: 5 / 5'), findsOneWidget);

      // Dismiss Heart sheet
      await tester.tapAt(const Offset(20, 20));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      // ── Open XP Option & trigger in-modal reload ──
      fakeStore.stageCloudSnapshot(const UserModel(
        username: 'CadetTest',
        heartCount: 5,
        streakCount: 9,
        totalXp: 1240,
        weeklyXp: 510,
        selectedDistrict: 'Nashik',
        avatarId: 'Shlok.webp',
      ));

      await tester.tap(find.text('880'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('1240 Total XP'), findsOneWidget);
      expect(find.text('This Week: 510 XP earned'), findsOneWidget);
      expect(find.text('1240'), findsOneWidget);

      // Stage another XP bump and press Refresh inside XP modal
      fakeStore.stageCloudSnapshot(const UserModel(
        username: 'CadetTest',
        heartCount: 5,
        streakCount: 9,
        totalXp: 1500,
        weeklyXp: 770,
        selectedDistrict: 'Nashik',
        avatarId: 'Shlok.webp',
      ));
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('1500 Total XP'), findsOneWidget);
      expect(find.text('This Week: 770 XP earned'), findsOneWidget);
      expect(find.text('1500'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    },
  );
}
