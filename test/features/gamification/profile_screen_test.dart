import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:prashnix/core/models/question_model.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/features/gamification/domain/models/streak_model.dart';
import 'package:prashnix/features/gamification/presentation/providers/streak_provider.dart';
import 'package:prashnix/features/gamification/presentation/screens/profile_screen.dart';
import 'package:prashnix/features/profile/presentation/providers/saved_questions_provider.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';
import 'package:prashnix/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:prashnix/features/profile/presentation/screens/settings_screen.dart';

class _TestSettingsNotifier extends SettingsNotifier {
  final SettingsState initial;
  _TestSettingsNotifier(this.initial);

  @override
  SettingsState build() => initial;
}

class _TestUserStore extends UserStore {
  final UserModel initial;
  _TestUserStore(this.initial);

  @override
  UserModel build() => initial;
}

class _TestStreakNotifier extends StreakNotifier {
  final StreakInfo initial;
  _TestStreakNotifier(this.initial);

  @override
  StreakInfo build() => initial;
}

class _TestSavedQuestionsNotifier extends SavedQuestionsNotifier {
  final List<QuestionModel> initial;
  _TestSavedQuestionsNotifier(this.initial);

  @override
  FutureOr<List<QuestionModel>> build() => initial;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('mr_IN');
    await initializeDateFormatting('en_US');
  });

  const sampleUser = UserModel(
    username: 'SAURAV',
    avatarId: 'karan.webp',
    selectedDistrict: 'Pune',
    streakCount: 5,
    totalXp: 30150,
    weeklyXp: 1200,
    heartCount: 5,
  );

  const sampleStreak = StreakInfo(
    currentStreak: 5,
    longestStreak: 12,
    streakFreezes: 1,
    isFreezeEquipped: true,
    activeDates: {'2026-12-14', '2026-12-15'},
  );

  Widget buildHarness({
    String lang = 'en',
    UserModel user = sampleUser,
    StreakInfo streak = sampleStreak,
  }) {
    return ProviderScope(
      overrides: [
        settingsProvider.overrideWith(
          () => _TestSettingsNotifier(SettingsState(appLanguage: lang)),
        ),
        userStoreProvider.overrideWith(() => _TestUserStore(user)),
        streakProvider.overrideWith(() => _TestStreakNotifier(streak)),
        savedQuestionsProvider.overrideWith(() => _TestSavedQuestionsNotifier(const [])),
      ],
      child: const MaterialApp(
        home: ProfileScreen(),
      ),
    );
  }

  testWidgets('ProfileScreen renders visible username once, bio, dynamic stats, and action buttons', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildHarness(lang: 'en'));
    await tester.pumpAndSettle();

    expect(find.text('SAURAV'), findsOneWidget);
    expect(find.byIcon(Icons.verified_rounded), findsNothing);
    expect(find.text('30,150'), findsOneWidget);
    expect(find.byTooltip('Champion League'), findsOneWidget);
    expect(find.text('Champion'), findsNothing);
    expect(find.text('Champion League'), findsNothing);
    expect(find.text('Pune · Police Bharti Aspirant'), findsOneWidget);
    expect(find.text('Best streak 12d · 2 active days'), findsOneWidget);
    expect(find.textContaining('saved'), findsNothing);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.textContaining('Instagram', findRichText: true), findsNothing);
  });

  testWidgets('ProfileScreen reflects different user data dynamically without static defaults', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const otherUser = UserModel(
      username: 'Anvi',
      avatarId: 'Anvi.webp',
      selectedDistrict: 'Satara',
      streakCount: 9,
      totalXp: 3200,
      weeklyXp: 500,
      heartCount: 4,
    );
    const otherStreak = StreakInfo(
      currentStreak: 9,
      longestStreak: 14,
      streakFreezes: 2,
      activeDates: {'2026-12-15'},
    );

    await tester.pumpWidget(buildHarness(lang: 'en', user: otherUser, streak: otherStreak));
    await tester.pumpAndSettle();

    expect(find.text('Anvi'), findsOneWidget);
    expect(find.text('SAURAV'), findsNothing);
    expect(find.text('3,200'), findsOneWidget);
    expect(find.byTooltip('Gold League'), findsOneWidget);
    expect(find.text('Satara · Police Bharti Aspirant'), findsOneWidget);
    expect(find.text('Best streak 14d · 1 active day'), findsOneWidget);
  });

  testWidgets('ProfileScreen localizes bio and buttons cleanly in Marathi', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildHarness(lang: 'mr'));
    await tester.pumpAndSettle();

    expect(find.text('SAURAV'), findsOneWidget);
    expect(find.text('Pune · पोलीस भरती विद्यार्थी'), findsOneWidget);
    expect(find.text('सर्वोत्तम स्ट्रीक 12 दिवस · 2 सक्रिय दिवस'), findsOneWidget);
    expect(find.text('प्रोफाइल संपादित करा'), findsOneWidget);
    expect(find.text('सेटिंग्ज'), findsOneWidget);
  });

  testWidgets('ProfileScreen Edit Profile and Settings buttons navigate cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildHarness(lang: 'en'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsOneWidget);

    Navigator.of(tester.element(find.byType(EditProfileScreen))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });
}
