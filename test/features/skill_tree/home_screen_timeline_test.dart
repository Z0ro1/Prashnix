import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/core/theme/app_theme.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';
import 'package:prashnix/features/skill_tree/presentation/providers/skill_tree_provider.dart';
import 'package:prashnix/features/skill_tree/presentation/screens/home_screen.dart';

class _TestSettingsNotifier extends SettingsNotifier {
  final String lang;
  final bool isDark;
  _TestSettingsNotifier({required this.lang, this.isDark = false});

  @override
  SettingsState build() => SettingsState(
        appLanguage: lang,
        darkMode: isDark,
        soundEnabled: false,
        hapticsEnabled: false,
      );
}

class _TestUserStore extends UserStore {
  @override
  UserModel build() => const UserModel(
        username: 'CadetTest',
        heartCount: 5,
        streakCount: 7,
        totalXp: 140,
        weeklyXp: 140,
        selectedDistrict: 'Pune',
        avatarId: 'luffy.jpg',
      );
}

class _TestSkillTreeNotifier extends SkillTreeNotifier {
  @override
  FutureOr<List<SkillUnit>> build() => [
        SkillUnit(
          id: 'u1',
          unitNumber: 1,
          sectionNumber: 1,
          title: 'पोलीस भरती PYQ प्रश्नपत्रिका',
          colorHex: '#58CC02',
          nodes: [
            SkillNode(
              id: 'n1',
              title: 'Marathi Vyakaran',
              icon: 'book',
              status: NodeStatus.completed,
              type: NodeType.standard,
              completedLessons: 5,
              totalLessons: 5,
            ),
            SkillNode(
              id: 'n2',
              title: 'Maharashtra GK',
              icon: 'map',
              status: NodeStatus.active,
              type: NodeType.standard,
              completedLessons: 2,
              totalLessons: 5,
            ),
            SkillNode(
              id: 'n3',
              title: 'Indian Polity',
              icon: 'balance',
              status: NodeStatus.locked,
              type: NodeType.standard,
              completedLessons: 0,
              totalLessons: 5,
            ),
            SkillNode(
              id: 'm1',
              title: 'Unit 1 Gate',
              icon: 'trophy',
              status: NodeStatus.locked,
              type: NodeType.milestone,
              completedLessons: 0,
              totalLessons: 1,
            ),
          ],
        ),
      ];
}

void main() {
  testWidgets('HomeScreen renders Rank card, Unit pill, alternating checkpoints, and Mock Gate in English without overflow', (tester) async {
    tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _TestSettingsNotifier(lang: 'en')),
          userStoreProvider.overrideWith(() => _TestUserStore()),
          skillTreeProvider.overrideWith(() => _TestSkillTreeNotifier()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Prashnix'), findsOneWidget);
    expect(find.text('Pune'), findsOneWidget);
    expect(find.text('BHARTI RANK'), findsOneWidget);
    expect(find.text('Bronze League'), findsOneWidget);
    expect(find.text('7/16'), findsOneWidget);
    expect(find.text('Drills done'), findsOneWidget);
    expect(find.text('CP-1'), findsOneWidget);
    expect(find.text('Marathi Vyakaran'), findsOneWidget);
    expect(find.text('CP-2'), findsOneWidget);
    expect(find.text('Maharashtra GK'), findsOneWidget);
    expect(find.text('CP-3'), findsOneWidget);
    expect(find.text('Indian Polity'), findsOneWidget);
    expect(find.text('Unit 1 Mock Gate'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen renders Marathi dark mode on narrow 320px screen without overflow', (tester) async {
    tester.view.physicalSize = const Size(320 * 2.0, 640 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _TestSettingsNotifier(lang: 'mr', isDark: true)),
          userStoreProvider.overrideWith(() => _TestUserStore()),
          skillTreeProvider.overrideWith(() => _TestSkillTreeNotifier()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const HomeScreen(),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('प्रश्निक्स'), findsOneWidget);
    expect(find.text('भरती रँक'), findsOneWidget);
    expect(find.text('टप्पा-1'), findsOneWidget);
    expect(find.text('टप्पा-2'), findsOneWidget);
    expect(find.text('घटक 1 मॉक गेट'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

