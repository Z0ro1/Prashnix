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
        avatarId: 'Shlok.webp',
      );
}

class _TestSkillTreeNotifier extends SkillTreeNotifier {
  @override
  FutureOr<List<SkillUnit>> build() => [
        SkillUnit(
          id: 'u1',
          unitNumber: 1,
          sectionNumber: 1,
          title: 'Unit 1 • Foundation (Beginner)',
          colorHex: '#58CC02',
          nodes: [
            SkillNode(
              id: 'n1',
              title: 'मराठी व्याकरण • भाग 1',
              icon: 'book',
              status: NodeStatus.completed,
              type: NodeType.standard,
              completedLessons: 5,
              totalLessons: 5,
              isIncomplete: false,
              lessons: const [
                SkillLessonSummary(id: 'l1', title: 'Lesson 1: मराठी व्याकरण', orderIndex: 1),
                SkillLessonSummary(id: 'l2', title: 'Lesson 2: सामान्य ज्ञान व राज्यशास्त्र', orderIndex: 2),
                SkillLessonSummary(id: 'l3', title: 'Lesson 3: अंकगणित', orderIndex: 3),
                SkillLessonSummary(id: 'l4', title: 'Lesson 4: बुद्धिमत्ता चाचणी', orderIndex: 4),
                SkillLessonSummary(id: 'l5', title: 'Lesson 5: संमिश्र महासराव (Boss)', orderIndex: 5),
              ],
            ),
            SkillNode(
              id: 'n2',
              title: 'पायाभूत संच 2',
              icon: 'clock',
              status: NodeStatus.active,
              type: NodeType.standard,
              completedLessons: 1,
              totalLessons: 3,
              isIncomplete: true,
              lessons: const [
                SkillLessonSummary(id: 'l21', title: 'Lesson 1: मराठी व्याकरण', orderIndex: 1),
                SkillLessonSummary(id: 'l22', title: 'Lesson 2: सामान्य ज्ञान व राज्यशास्त्र', orderIndex: 2),
                SkillLessonSummary(id: 'l23', title: 'Lesson 3: अंकगणित', orderIndex: 3),
              ],
            ),
            SkillNode(
              id: 'n3',
              title: 'बुद्धिमत्ता चाचणी',
              icon: 'balance',
              status: NodeStatus.active,
              type: NodeType.standard,
              completedLessons: 1,
              totalLessons: 5,
              isIncomplete: false,
              lessons: const [
                SkillLessonSummary(id: 'l31', title: 'Lesson 1: मराठी व्याकरण', orderIndex: 1),
                SkillLessonSummary(id: 'l32', title: 'Lesson 2: सामान्य ज्ञान व राज्यशास्त्र', orderIndex: 2),
                SkillLessonSummary(id: 'l33', title: 'Lesson 3: अंकगणित', orderIndex: 3),
                SkillLessonSummary(id: 'l34', title: 'Lesson 4: बुद्धिमत्ता चाचणी', orderIndex: 4),
                SkillLessonSummary(id: 'l35', title: 'Lesson 5: संमिश्र महासराव (Boss)', orderIndex: 5),
              ],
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
        SkillUnit(
          id: 'u_incomplete_only',
          unitNumber: 2,
          sectionNumber: 1,
          title: 'Unit 3 • Exam Mastery',
          colorHex: '#CE82FF',
          nodes: [
            SkillNode(
              id: 'n_only_inc',
              title: 'महासराव संच 1',
              icon: 'clock',
              status: NodeStatus.active,
              type: NodeType.standard,
              completedLessons: 0,
              totalLessons: 3,
              isIncomplete: true,
            ),
          ],
        ),
      ];
}

void main() {
  testWidgets('HomeScreen renders only Complete nodes and hides Incomplete nodes and empty units', (tester) async {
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
    expect(find.byIcon(Icons.shield_rounded), findsNothing);
    expect(find.text('BHARTI RANK'), findsNothing);
    expect(find.text('Unit 1 • Foundation (Beginner)'), findsOneWidget);
    expect(find.textContaining('Unit 1 • Unit 1'), findsNothing);
    expect(find.text('CP-1'), findsOneWidget);
    expect(find.text('Marathi Grammar • Part 1'), findsOneWidget);
    // Incomplete node & Incomplete-only unit MUST NOT appear to learners
    expect(find.text('Foundation Set 2'), findsNothing);
    expect(find.text('Incomplete'), findsNothing);
    expect(find.text('Unit 3 • Exam Mastery'), findsNothing);
    expect(find.text('CP-2'), findsOneWidget);
    expect(find.text('Reasoning Ability'), findsOneWidget);
    expect(find.text('Police Bharti Practice'), findsNothing);
    expect(find.text('Ready to practice?'), findsOneWidget);
    expect(find.textContaining('🔥'), findsNothing);
    expect(find.text('Unit 1 Mock Gate'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Open active Complete node sheet and verify per-lesson 5-subject roadmap
    await tester.tap(find.text('Reasoning Ability'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('SUBJECTS IN THIS NODE'), findsOneWidget);
    expect(find.text('Lesson 1: Marathi Grammar'), findsOneWidget);
    expect(find.text('Lesson 3: Mathematics'), findsOneWidget);
    expect(find.text('Lesson 5: Mixed 4-Subject Boss'), findsOneWidget);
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
    expect(find.text('भरती रँक'), findsNothing);
    expect(find.text('टप्पा-1'), findsOneWidget);
    expect(find.text('मराठी व्याकरण • भाग 1'), findsOneWidget);
    expect(find.text('टप्पा-2'), findsOneWidget);
    expect(find.text('बुद्धिमत्ता चाचणी'), findsOneWidget);
    expect(find.text('पायाभूत संच 2'), findsNothing);
    expect(find.text('अपूर्ण'), findsNothing);
    expect(find.text('घटक 1 मॉक गेट'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

