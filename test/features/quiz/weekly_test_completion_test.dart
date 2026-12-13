import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/core/l10n/app_strings.dart';
import 'package:prashnix/core/models/question_model.dart';
import 'package:prashnix/core/models/weekly_test_model.dart';
import 'package:prashnix/core/widgets/prashnix_3d_action_button.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';
import 'package:prashnix/features/quiz/presentation/providers/quiz_provider.dart';
import 'package:prashnix/features/quiz/presentation/screens/weekly_test_screen.dart';

class _EnSettingsNotifier extends SettingsNotifier {
  @override
  SettingsState build() => const SettingsState(appLanguage: 'en');
}

void main() {
  group('Weekly Test Completion & Anti-Exploit Tests', () {
    test('WeeklyTestModel creates with date and unique ID per Sunday', () {
      final now = DateTime(2026, 11, 15, 12, 0);
      final model = WeeklyTestModel(
        id: 'local_weekly_test_Police_Bharti_2026_11_15',
        title: 'साप्ताहिक चाचणी',
        examType: 'Police Bharti',
        scheduledDate: now,
        questions: const [
          QuestionModel(
            id: 'q1',
            subjectTag: 'weekly_test',
            questionText: 'Test Q1',
            optionA: '1',
            optionB: '2',
            optionC: '3',
            optionD: '4',
            correctOption: 'A',
          ),
        ],
      );

      expect(model.id, equals('local_weekly_test_Police_Bharti_2026_11_15'));
      expect(model.questions.length, equals(1));
      expect(model.isActive, isTrue);
    });

    test('QuizNotifier does not complete or award bonus when questions are empty', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(quizProvider.notifier);
      notifier.resetQuiz();

      expect(container.read(quizProvider).questions, isEmpty);

      // Attempt nextQuestion on empty questions
      notifier.nextQuestion();

      expect(container.read(quizProvider).status, isNot(equals(QuizStatus.finished)));
      expect(container.read(quizProvider).baseXpEarned, equals(0));
    });

    test('QuizNotifier setQuestionsDirectly sets weekly_test nodeId properly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(quizProvider.notifier);
      final questions = [
        const QuestionModel(
          id: 'q1',
          subjectTag: 'weekly_test',
          questionText: 'Test Q1',
          optionA: '1',
          optionB: '2',
          optionC: '3',
          optionD: '4',
          correctOption: 'A',
        ),
        const QuestionModel(
          id: 'q2',
          subjectTag: 'weekly_test',
          questionText: 'Test Q2',
          optionA: 'A',
          optionB: 'B',
          optionC: 'C',
          optionD: 'D',
          correctOption: 'B',
        ),
      ];

      notifier.setQuestionsDirectly(questions, nodeId: 'weekly_test_test123');

      final state = container.read(quizProvider);
      expect(state.nodeId, equals('weekly_test_test123'));
      expect(state.questions.length, equals(2));
      expect(state.currentIndex, equals(0));
      expect(state.status, equals(QuizStatus.unanswered));
    });

    testWidgets(
      'WeeklyTestScreen docks start button 12px above floating navbar matching Mistake screen',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              settingsProvider.overrideWith(_EnSettingsNotifier.new),
            ],
            child: MaterialApp(
              home: Scaffold(
                extendBody: true,
                body: const WeeklyTestScreen(),
                bottomNavigationBar: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
                    child: Container(
                      key: const Key('mock_floating_navbar'),
                      height: 64,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        final buttonFinder = find.byType(Prashnix3DActionButton);
        final navbarFinder = find.byKey(const Key('mock_floating_navbar'));

        expect(buttonFinder, findsOneWidget);
        expect(find.text('START OFFICIAL 100-MOCK TEST'), findsOneWidget);

        // Zero Devanagari text anywhere on WeeklyTestScreen when English mode is selected
        for (final textWidget in tester.widgetList<Text>(find.byType(Text))) {
          expect(AppStrings.containsDevanagari(textWidget.data ?? ''), isFalse,
              reason: 'Unexpected Marathi text in English WeeklyTestScreen: ${textWidget.data}');
        }

        final buttonRect = tester.getRect(buttonFinder);
        final navbarRect = tester.getRect(navbarFinder);

        // Button must sit above the floating navbar with exact 12px gap matching MistakeReviewScreen
        expect(buttonRect.bottom, lessThanOrEqualTo(navbarRect.top));
        expect(navbarRect.top - buttonRect.bottom, closeTo(12.0, 0.5));
        expect(buttonRect.left, equals(20.0));

        // Dispose WeeklyTestScreen so periodic timers and animations unwind cleanly
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      },
    );
  });
}

