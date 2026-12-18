import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/core/l10n/app_strings.dart';
import 'package:prashnix/core/models/mistake_item_model.dart';
import 'package:prashnix/core/models/mistake_model.dart';
import 'package:prashnix/core/models/question_model.dart';
import 'package:prashnix/features/gamification/domain/models/league_tier.dart';
import 'package:prashnix/features/profile/presentation/providers/saved_questions_provider.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';
import 'package:prashnix/features/profile/presentation/widgets/mistake_card.dart';
import 'package:prashnix/features/quiz/presentation/providers/quiz_provider.dart';
import 'package:prashnix/features/quiz/presentation/widgets/feedback_drawer.dart';
import 'package:prashnix/features/skill_tree/presentation/components/prashnix_unit_header.dart';
import 'package:prashnix/features/skill_tree/presentation/theme/prashnix_colors.dart';

class _LangSettingsNotifier extends SettingsNotifier {
  final String lang;
  _LangSettingsNotifier(this.lang);

  @override
  SettingsState build() => SettingsState(appLanguage: lang);
}

class _EmptySavedQuestionsNotifier extends SavedQuestionsNotifier {
  @override
  FutureOr<List<QuestionModel>> build() => const [];
}

void main() {
  group('AppStrings bilingual localization', () {
    test('English mode never emits Devanagari across standard UI labels or curriculum fallback', () {
      const s = AppStrings(isMarathi: false);
      final enSamples = [
        s.navHome,
        s.navMistakes,
        s.navLeague,
        s.navWeeklyTest,
        s.navProfile,
        s.unitTag(1),
        s.unitDefaultDescription,
        s.startPractice,
        s.lessonTooltip(2, 5),
        s.startOfficialMockTest,
        s.mistakeBank,
        s.settingsTitle,
        s.appLanguageTitle,
        s.appLanguageSubtitle,
        s.appTourTitle,
        s.notifStreakTitle,
        s.notifStreakBody,
        s.widgetMorning,
        s.widgetCompleted,
        s.localizeSubject('मराठी व्याकरण'),
        s.localizeSubject('सामान्य ज्ञान'),
        s.localizeSubject('अंकगणित'),
        s.localizeCurriculumText('महाराष्ट्र पोलीस भरती साप्ताहिक महासराव चाचणी #2'),
        s.localizeCurriculumText('पोलीस भरती PYQ प्रश्नपत्रिका', unitNumber: 1),
        s.localizeCurriculumText('काहीतरी नवीन मराठी धडा'),
        s.localizeCurriculumText('पायाभूत संच 1'),
        s.localizeCurriculumText('मध्यम सराव संच 2'),
        s.localizeCurriculumText('महासराव संच 3'),
        s.localizeCurriculumText('Lesson 5: संमिश्र महासराव (Boss)'),
        s.completeNodeBadgeLabel,
        s.incompleteNodeBadgeLabel,
        s.completeNodeHint,
        s.incompleteNodeHint(3),
        s.lessonsInSetHeader,
        s.missingSubjectsLabel('Reasoning'),
        s.canonicalSlotSubjectName(1),
        s.canonicalSlotSubjectName(5),
      ];

      for (final text in enSamples) {
        expect(AppStrings.containsDevanagari(text), isFalse, reason: 'Found Devanagari in "$text"');
      }
      expect(s.localizeSubject('मराठी व्याकरण'), equals('Marathi Grammar'));
      expect(s.localizeCurriculumText('मराठी व्याकरण • भाग 1'), equals('Marathi Grammar • Part 1'));
      expect(s.localizeCurriculumText('सामान्य ज्ञान व राज्यशास्त्र • भाग 2'), equals('GK & Indian Polity • Part 2'));
      expect(s.localizeCurriculumText('अंकगणित • भाग 2'), equals('Mathematics • Part 2'));
      expect(s.localizeCurriculumText('बुद्धिमत्ता चाचणी'), equals('Reasoning Ability'));
      expect(s.localizeCurriculumText('पायाभूत संच 1'), equals('Foundation Set 1'));
      expect(s.localizeCurriculumText('मध्यम सराव संच 2'), equals('Standard Practice Set 2'));
      expect(s.localizeCurriculumText('महासराव संच 3'), equals('Mastery Drill Set 3'));
      expect(s.localizeCurriculumText('Lesson 5: संमिश्र महासराव (Boss)'), equals('Lesson 5: Mixed 4-Subject Boss'));
      expect(s.unitPillHeading(1, 'Unit 1 • Foundation (Beginner)'), equals('Unit 1 • Foundation (Beginner)'));
      expect(s.localizeCurriculumText('नागपूर शहर पोलीस पेपर'), contains('Nagpur'));
      expect(s.localizeCurriculumText('नागपूर शहर पोलीस पेपर'), contains('Police'));
    });

    test('Marathi mode returns Marathi UI strings and QuestionModel preserves formattedSubject', () {
      const s = AppStrings(isMarathi: true);
      expect(s.navHome, equals('मुख्य पृष्ठ'));
      expect(s.appLanguageSubtitle, equals('मराठी'));

      const q = QuestionModel(
        id: 'q1',
        subjectTag: 'marathi',
        questionText: 'मराठी व्याकरण प्रश्न',
        optionA: 'अ',
        optionB: 'ब',
        optionC: 'क',
        optionD: 'ड',
        correctOption: 'A',
      );
      expect(q.formattedSubject, equals('मराठी व्याकरण'));
      expect(q.formattedSubjectLocalized(false), equals('Marathi Grammar'));
      expect(LeagueTier.tiers.first.localizedName(false), equals('Bronze League'));
      expect(LeagueTier.tiers.first.localizedName(true), equals('कांस्य लीग'));
    });
  });

  group('UI chrome localization widgets keep lesson questions intact', () {
    testWidgets('PrashnixUnitHeader translates Marathi DB title in English mode', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PrashnixUnitHeader(
              unitNumber: 1,
              title: 'पोलीस भरती PYQ प्रश्नपत्रिका',
              description: 'General Knowledge • Marathi Grammar',
              color: PrashnixColors.green,
              isMarathi: false,
            ),
          ),
        ),
      );

      for (final tw in tester.widgetList<Text>(find.byType(Text))) {
        expect(AppStrings.containsDevanagari(tw.data ?? ''), isFalse,
            reason: 'Devanagari leaked in English UnitHeader: ${tw.data}');
      }
      expect(find.textContaining('UNIT 1'), findsOneWidget);
      expect(find.text('Police Bharti PYQ Papers'), findsOneWidget);
    });

    testWidgets('FeedbackDrawer uses English chrome while keeping Marathi lesson question/explanation', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith(() => _LangSettingsNotifier('en')),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: FeedbackDrawer(
                status: QuizStatus.checkedIncorrect,
                onContinue: () {},
                correctOptionText: 'पर्याय ब',
                explanation: 'हे मराठी स्पष्टीकरण जसेच्या तसे दिसावे.',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Incorrect answer'), findsOneWidget);
      expect(find.text('Correct Answer:'), findsOneWidget);
      expect(find.text('Explanation:'), findsOneWidget);
      expect(find.text('CONTINUE'), findsOneWidget);
      expect(find.text('पर्याय ब'), findsOneWidget);
      expect(find.text('हे मराठी स्पष्टीकरण जसेच्या तसे दिसावे.'), findsOneWidget);
    });

    testWidgets('MistakeCard shows English chrome while preserving Marathi question & explanation', (tester) async {
      final item = MistakeItemModel(
        question: const QuestionModel(
          id: 'm1',
          subjectTag: 'gk',
          questionText: 'महाराष्ट्राची राजधानी कोणती?',
          optionA: 'मुंबई',
          optionB: 'पुणे',
          optionC: 'नागपूर',
          optionD: 'नाशिक',
          correctOption: 'A',
          explanation: 'मुंबई ही महाराष्ट्राची राजधानी आहे.',
        ),
        mistake: MistakeModel(
          id: 'r1',
          questionId: 'm1',
          userAnswer: 'B',
          mistakeCount: 2,
          lastFailedAt: '2026-11-26T10:00:00Z',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith(() => _LangSettingsNotifier('en')),
            savedQuestionsProvider.overrideWith(() => _EmptySavedQuestionsNotifier()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: MistakeCard(item: item),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('General Knowledge'), findsOneWidget);
      expect(find.text('Your answer'), findsOneWidget);
      expect(find.text('Correct answer'), findsOneWidget);
      expect(find.text('Explanation'), findsOneWidget);
      expect(find.text('Practice question'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
      // Lesson question content stays preserved in Marathi
      expect(find.text('महाराष्ट्राची राजधानी कोणती?'), findsOneWidget);
      expect(find.text('मुंबई ही महाराष्ट्राची राजधानी आहे.'), findsOneWidget);
    });
  });
}
