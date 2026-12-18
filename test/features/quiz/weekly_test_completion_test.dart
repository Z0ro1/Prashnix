import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/core/l10n/app_strings.dart';
import 'package:prashnix/core/models/question_model.dart';
import 'package:prashnix/core/models/weekly_test_model.dart';
import 'package:prashnix/core/widgets/prashnix_3d_action_button.dart';
import 'package:prashnix/features/leaderboard/presentation/providers/timed_exam_provider.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';
import 'package:prashnix/features/quiz/data/repositories/weekly_test_repository.dart';
import 'package:prashnix/features/quiz/presentation/providers/quiz_provider.dart';
import 'package:prashnix/features/quiz/presentation/screens/weekly_test_screen.dart';

class _EnSettingsNotifier extends SettingsNotifier {
  @override
  SettingsState build() => const SettingsState(appLanguage: 'en');
}

class _MrSettingsNotifier extends SettingsNotifier {
  @override
  SettingsState build() => const SettingsState(appLanguage: 'mr');
}

void main() {
  group('Weekly Test Completion, Domain & Anti-Exploit Tests', () {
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

    test('WeeklyTestModel preserves per-question subjectTag and computes subjectBreakdown', () {
      final model = WeeklyTestModel.fromMap({
        'id': 'wt_1',
        'title': 'Full Mock',
        'exam_type': 'Police Bharti',
        'scheduled_date': '2026-12-20',
        'start_time': '2026-12-20T12:00:00+05:30',
        'duration_minutes': 90,
        'questions': [
          {
            'id': 'q1',
            'displayId': '112233',
            'subjectTag': 'marathi',
            'questionText': 'Marathi Q',
            'optionA': 'A',
            'optionB': 'B',
            'optionC': 'C',
            'optionD': 'D',
            'correctOption': 'A',
          },
          {
            'id': 'q2',
            'subjectTag': 'gk',
            'questionText': 'GK Q',
            'optionA': 'A',
            'optionB': 'B',
            'optionC': 'C',
            'optionD': 'D',
            'correctOption': 'B',
          },
          {
            'id': 'q3',
            'subjectTag': 'maths',
            'questionText': 'Maths Q',
            'optionA': 'A',
            'optionB': 'B',
            'optionC': 'C',
            'optionD': 'D',
            'correctOption': 'C',
          },
          {
            'id': 'q4',
            'subjectTag': 'reasoning',
            'questionText': 'Reasoning Q',
            'optionA': 'A',
            'optionB': 'B',
            'optionC': 'C',
            'optionD': 'D',
            'correctOption': 'D',
          },
        ],
      });

      expect(model.questions[0].subjectTag, equals('marathi'));
      expect(model.questions[0].displayId, equals('112233'));
      expect(model.questions[2].subjectTag, equals('maths'));

      final breakdown = model.subjectBreakdown;
      expect(breakdown['marathi'], equals(1));
      expect(breakdown['gk'], equals(1));
      expect(breakdown['maths'], equals(1));
      expect(breakdown['reasoning'], equals(1));
    });

    test('WeeklyTestModel window helpers respect start and end instants accurately', () {
      final start = DateTime(2026, 12, 20, 12, 0);
      final model = WeeklyTestModel(
        id: 'wt_win',
        title: 'Window Test',
        examType: 'Police Bharti',
        scheduledDate: DateTime(2026, 12, 20),
        startTime: start.toIso8601String(),
        endTime: start.add(const Duration(hours: 24)).toIso8601String(),
      );

      expect(model.isUpcomingAt(start.subtract(const Duration(minutes: 5))), isTrue);
      expect(model.isLiveAt(start.add(const Duration(hours: 1))), isTrue);
      expect(model.isEndedAt(start.add(const Duration(hours: 25))), isTrue);
    });

    test('Only Police Bharti is unlocked and locked categories return null cleanly', () async {
      expect(WeeklyTestRepository.isExamTypeUnlocked('Police Bharti'), isTrue);
      expect(WeeklyTestRepository.isExamTypeUnlocked('MPSC Rajyaseva'), isFalse);
      expect(WeeklyTestRepository.isExamTypeUnlocked('Combine Group B & C'), isFalse);
      expect(WeeklyTestRepository.isExamTypeUnlocked('Talathi Bharti'), isFalse);

      final repo = WeeklyTestRepository();
      final mpsc = await repo.getActiveWeeklyTest(examType: 'MPSC Rajyaseva');
      expect(mpsc, isNull);
    });

    test('QuizNotifier does not complete or award bonus when questions are empty', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(quizProvider.notifier);
      notifier.resetQuiz();

      expect(container.read(quizProvider).questions, isEmpty);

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

    test('TimedExamNotifier loads WeeklyTestModel, supports review flags, clear and scoring', () async {
      final container = ProviderContainer(
        overrides: [
          settingsProvider.overrideWith(_EnSettingsNotifier.new),
        ],
      );
      addTearDown(container.dispose);

      final testModel = WeeklyTestModel(
        id: 'wt_timed_1',
        title: 'Official Mock',
        examType: 'Police Bharti',
        scheduledDate: DateTime(2026, 12, 20),
        durationMinutes: 60,
        questions: const [
          QuestionModel(
            id: 'q1',
            subjectTag: 'marathi',
            questionText: 'Q1',
            optionA: 'Right',
            optionB: 'Wrong',
            optionC: 'No',
            optionD: 'None',
            correctOption: 'A',
          ),
          QuestionModel(
            id: 'q2',
            subjectTag: 'maths',
            questionText: 'Q2',
            optionA: '10',
            optionB: '20',
            optionC: '30',
            optionD: '40',
            correctOption: 'B',
          ),
        ],
      );

      final notifier = container.read(timedExamProvider.notifier);
      notifier.configureExam(testModel);
      await notifier.startExam();

      notifier.selectOption('A');
      notifier.toggleFlagCurrent();
      notifier.nextQuestion();
      notifier.selectOption('C'); // incorrect
      notifier.clearCurrentOption();
      notifier.selectOption('B'); // corrected
      notifier.submitExam();

      final st = container.read(timedExamProvider);
      expect(st.testId, equals('wt_timed_1'));
      expect(st.totalDurationSeconds, equals(60 * 60));
      expect(st.flaggedCount, equals(1));
      expect(st.correctCount, equals(2));
      expect(st.subjectBreakdown['marathi']?.correct, equals(1));
      expect(st.subjectBreakdown['maths']?.correct, equals(1));
    });

    testWidgets(
      'WeeklyTestScreen docks start button 12px above floating navbar with zero EN Devanagari',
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
        await tester.pump(const Duration(milliseconds: 300));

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

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      },
    );

    testWidgets(
      'Locked exam categories scroll smoothly and show Coming Soon sheet without switching away',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              settingsProvider.overrideWith(_EnSettingsNotifier.new),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: WeeklyTestScreen(),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Police Bharti'), findsOneWidget);
        expect(find.text('OPEN'), findsOneWidget);

        // Tap locked MPSC Rajyaseva chip
        await tester.tap(find.text('MPSC Rajyaseva'));
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('MPSC Rajyaseva — Coming Soon'), findsOneWidget);
        expect(find.text('CONTINUE POLICE BHARTI'), findsOneWidget);

        // Ensure Coming Soon sheet is also 100% Devanagari-free in EN mode
        for (final textWidget in tester.widgetList<Text>(find.byType(Text))) {
          expect(AppStrings.containsDevanagari(textWidget.data ?? ''), isFalse,
              reason: 'Unexpected Marathi text inside EN Coming Soon sheet: ${textWidget.data}');
        }

        await tester.ensureVisible(find.text('CONTINUE POLICE BHARTI'));
        await tester.tap(find.text('CONTINUE POLICE BHARTI'));
        await tester.pump(const Duration(milliseconds: 300));

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      },
    );

    testWidgets(
      'WeeklyTestScreen renders without overflow on narrow 320px width in Marathi mode',
      (tester) async {
        tester.view.physicalSize = const Size(320, 680);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              settingsProvider.overrideWith(_MrSettingsNotifier.new),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: WeeklyTestScreen(),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        // Expand Rules accordion & verify no horizontal/vertical layout overflow on narrow 320px Marathi layout
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('परीक्षेचे नियम व आराखडा'));
        await tester.pump(const Duration(milliseconds: 250));

        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      },
    );
  });
}
