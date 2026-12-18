import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/core/l10n/app_strings.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/features/community/presentation/widgets/user_profile_bottom_sheet.dart';
import 'package:prashnix/features/profile/domain/models/subject_stat_model.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';
import 'package:prashnix/features/profile/presentation/providers/subject_analytics_provider.dart';

class _TestSettingsNotifier extends SettingsNotifier {
  final String lang;
  _TestSettingsNotifier(this.lang);

  @override
  SettingsState build() => SettingsState(appLanguage: lang);
}

class _MockUserStore extends UserStore {
  final UserModel _initial;
  _MockUserStore(this._initial);

  @override
  UserModel build() => _initial;
}

class _MockAnalyticsNotifier extends SubjectAnalyticsNotifier {
  final SubjectAnalyticsState _initial;
  _MockAnalyticsNotifier(this._initial);

  @override
  SubjectAnalyticsState build() => _initial;
}

void main() {
  testWidgets('UserProfileBottomSheet renders clean verified cadet profile in English without emojis or fake subjects', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _TestSettingsNotifier('en')),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: UserProfileBottomSheet(
              username: 'Rohan Patil',
              userId: '11111111-1111-1111-1111-111111111111',
              district: 'Pune',
              leagueTier: 'gold',
              streakDays: 14,
              totalXp: 3500,
              accuracyPercentage: 85,
              rank: 2,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify clean English chrome with zero Devanagari
    for (final tw in tester.widgetList<Text>(find.byType(Text))) {
      expect(AppStrings.containsDevanagari(tw.data ?? ''), isFalse,
          reason: 'Unexpected Devanagari in English Cadet Profile: ${tw.data}');
    }

    expect(find.text('CADET PROFILE'), findsOneWidget);
    expect(find.text('Rohan Patil'), findsOneWidget);
    expect(find.text('Pune · Police Bharti Aspirant'), findsOneWidget);
    expect(find.text('Gold League'), findsOneWidget);
    expect(find.text('Rank #2 · Tier 3/6'), findsOneWidget);
    expect(find.text('2500 XP to Platinum League'), findsOneWidget);
    expect(find.text('14 Days'), findsOneWidget);
    expect(find.text('3500 XP'), findsOneWidget);
    expect(find.text('85%'), findsOneWidget);

    // Real milestones unlocked by 3500 XP, 14 day streak, rank #2
    expect(find.text('Milestones'), findsOneWidget);
    expect(find.text('Rank #2'), findsOneWidget);
    expect(find.text('1K+ XP'), findsOneWidget);
    expect(find.text('7+ Day Streak'), findsOneWidget);

    // Fake AI-slop hardcodes & emojis must NOT be present
    expect(find.text('Marathi Grammar & Vocabulary'), findsNothing);
    expect(find.text('Mastery Level 5 • Elite'), findsNothing);
    expect(find.text('Earned Badges'), findsNothing);
    expect(find.text('94%'), findsNothing);
    expect(find.text('🔥'), findsNothing);
    expect(find.text('🏆'), findsNothing);

    // Verify strict constraint: NO CHAT OPTION
    expect(find.text('Chat'), findsNothing);
    expect(find.text('Message'), findsNothing);
    expect(find.text('DM'), findsNothing);
    expect(find.text('Send Message'), findsNothing);

    // Like & Cheer present
    expect(find.textContaining('Send Cheers'), findsOneWidget);
  });

  testWidgets('UserProfileBottomSheet displays real subject analytics and edit CTA for logged-in user', (tester) async {
    const analytics = SubjectAnalyticsState(
      summary: OverallAnalyticsSummary(
        totalAttempts: 20,
        totalCorrect: 16,
        totalIncorrect: 4,
        overallAccuracyPct: 80.0,
        subjectStats: [
          SubjectStatModel(
            rawSubjectTag: 'gk',
            formattedSubjectName: 'सामान्य ज्ञान',
            totalAttempts: 12,
            correctCount: 9,
            incorrectCount: 3,
            accuracyPct: 75.0,
            masteryLevel: SubjectMasteryLevel.moderate,
          ),
          SubjectStatModel(
            rawSubjectTag: 'general',
            formattedSubjectName: 'सामान्य अभ्यास',
            totalAttempts: 4,
            correctCount: 4,
            incorrectCount: 0,
            accuracyPct: 100.0,
            masteryLevel: SubjectMasteryLevel.calibrating,
          ),
          SubjectStatModel(
            rawSubjectTag: 'unknown',
            formattedSubjectName: 'सामान्य अभ्यास',
            totalAttempts: 4,
            correctCount: 3,
            incorrectCount: 1,
            accuracyPct: 75.0,
            masteryLevel: SubjectMasteryLevel.calibrating,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _TestSettingsNotifier('en')),
          userStoreProvider.overrideWith(() => _MockUserStore(
                const UserModel(
                  username: 'CurrentCadet',
                  avatarId: 'Shlok.webp',
                  selectedDistrict: 'Satara',
                  streakCount: 10,
                  totalXp: 2500,
                ),
              )),
          subjectAnalyticsProvider.overrideWith(() => _MockAnalyticsNotifier(analytics)),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: UserProfileBottomSheet(
              username: 'CurrentCadet',
              district: 'Satara',
              leagueTier: 'gold',
              streakDays: 10,
              totalXp: 2500,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('YOUR CADET PROFILE'), findsOneWidget);
    expect(find.text('Subject Performance'), findsOneWidget);
    expect(find.text('General Knowledge'), findsOneWidget);
    expect(find.text('9 of 12 correct'), findsOneWidget);
    expect(find.text('General Studies'), findsOneWidget);
    expect(find.text('7 of 8 correct'), findsOneWidget);
    expect(find.text('88%'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget); // real overall accuracy in col 3
    expect(find.text('Edit Profile & Avatar'), findsOneWidget);

    // Like and Cheer buttons should NOT be shown to self
    expect(find.textContaining('Send Cheers'), findsNothing);
  });

  testWidgets('UserProfileBottomSheet renders honestly when logged-in cadet has zero practice attempts', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _TestSettingsNotifier('en')),
          userStoreProvider.overrideWith(() => _MockUserStore(
                const UserModel(
                  username: 'FreshCadet',
                  selectedDistrict: 'Nashik',
                  streakCount: 0,
                  totalXp: 0,
                ),
              )),
          subjectAnalyticsProvider.overrideWith(() => _MockAnalyticsNotifier(const SubjectAnalyticsState())),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: UserProfileBottomSheet(
              username: 'FreshCadet',
              district: 'Nashik',
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('0 Days'), findsOneWidget);
    expect(find.text('0 XP'), findsNWidgets(2)); // Total XP + Weekly XP (0), not fake accuracy
    expect(find.text('Complete a practice lesson to see your subject breakdown.'), findsOneWidget);
  });

  testWidgets('UserProfileBottomSheet sends cheer and handles repeat cheer gracefully', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _TestSettingsNotifier('en')),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: UserProfileBottomSheet(
              username: 'CadetAkash',
              district: 'Nashik',
              leagueTier: 'platinum',
              streakDays: 20,
              totalXp: 5000,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final cheerFinder = find.textContaining('Send Cheers');
    final scrollableFinder = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(cheerFinder, 50, scrollable: scrollableFinder);
    expect(cheerFinder, findsOneWidget);

    await tester.tap(cheerFinder);
    await tester.pumpAndSettle();

    expect(find.textContaining('Cheered!'), findsOneWidget);

    await tester.tap(find.textContaining('Cheered!'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cheered!'), findsOneWidget);
  });

  testWidgets('UserProfileBottomSheet switches UI copy to Marathi when appLanguage is mr', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _TestSettingsNotifier('mr')),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: UserProfileBottomSheet(
              username: 'CadetVikram',
              district: 'Kolhapur',
              leagueTier: 'gold',
              streakDays: 7,
              totalXp: 3000,
              accuracyPercentage: 82,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('कॅडेट माहिती'), findsOneWidget);
    expect(find.text('सुवर्ण लीग'), findsOneWidget);
    expect(find.text('7 दिवस'), findsOneWidget);
    expect(find.text('82%'), findsOneWidget);
  });
}
