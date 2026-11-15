import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/features/quiz/presentation/screens/quiz_summary_screen.dart';
import 'package:prashnix/features/quiz/presentation/providers/quiz_provider.dart';
import 'package:prashnix/core/models/question_model.dart';

void main() {
  testWidgets('QuizSummaryScreen renders args accurately for perfect lesson (100%)', (tester) async {
    const args = QuizSummaryArgs(
      correctAnswers: 10,
      totalQuestions: 10,
      baseXpEarned: 120,
      streakIncrement: 1,
      mistakesCount: 0,
      hasMistakes: false,
    );

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: QuizSummaryScreen(args: args),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sprint Complete!'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('10 / 10 Correct'), findsOneWidget);
    expect(find.text('+120 XP'), findsOneWidget);
    expect(find.text('+1 🔥'), findsOneWidget);
    expect(find.text('Review Mistakes'), findsNothing);
    expect(find.text('Continue to Roadmap ➔'), findsOneWidget);
  });

  testWidgets('QuizSummaryScreen retains args even if quizProvider was reset to empty', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Ensure provider is completely blank / reset
    container.read(quizProvider.notifier).resetQuiz();
    expect(container.read(quizProvider).questions, isEmpty);
    expect(container.read(quizProvider).correctAnswers, equals(0));

    const args = QuizSummaryArgs(
      correctAnswers: 9,
      totalQuestions: 10,
      baseXpEarned: 50,
      streakIncrement: 1,
      mistakesCount: 1,
      hasMistakes: true,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: QuizSummaryScreen(args: args),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Must NOT show 0% or 0/0 Correct
    expect(find.text('0%'), findsNothing);
    expect(find.text('0 / 0 Correct'), findsNothing);

    // Must show the actual earned results
    expect(find.text('90%'), findsOneWidget);
    expect(find.text('9 / 10 Correct'), findsOneWidget);
    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text('+1 🔥'), findsOneWidget);
    expect(find.text('Review Mistakes'), findsOneWidget);
  });

  testWidgets('QuizSummaryScreen falls back gracefully to quizProvider state when args is null', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(quizProvider.notifier).setQuestionsDirectly([
      const QuestionModel(
        id: 'q1',
        subjectTag: 'Math',
        questionText: 'Q1',
        optionA: 'A',
        optionB: 'B',
        optionC: 'C',
        optionD: 'D',
        correctOption: 'A',
      ),
      const QuestionModel(
        id: 'q2',
        subjectTag: 'Math',
        questionText: 'Q2',
        optionA: 'A',
        optionB: 'B',
        optionC: 'C',
        optionD: 'D',
        correctOption: 'A',
      ),
    ]);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: QuizSummaryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sprint Complete!'), findsOneWidget);
    expect(find.text('2 / 2 Correct'), findsOneWidget);
  });
}
