import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/features/profile/data/repositories/report_question_repository.dart';
import 'package:prashnix/features/profile/presentation/screens/report_question_screen.dart';
import 'package:prashnix/features/profile/presentation/providers/report_question_provider.dart';
import 'package:prashnix/features/profile/data/repositories/progress_repository.dart';

class MockProgressRepository extends ProgressRepository {
  final Map<String, String> _store = {};

  @override
  Future<void> saveLocalState(String key, String value) async {
    _store[key] = value;
  }

  @override
  Future<String?> getLocalState(String key) async {
    return _store[key];
  }
}

void main() {
  group('ReportQuestionRepository Unit & Security Tests', () {
    late MockProgressRepository mockProgressRepo;
    late ReportQuestionRepository repository;

    setUp(() {
      mockProgressRepo = MockProgressRepository();
      repository = ReportQuestionRepository(progressRepo: mockProgressRepo);
    });

    test('cleanQuestionId correctly strips hash and normalizes code', () {
      expect(repository.cleanQuestionId('#618482'), '618482');
      expect(repository.cleanQuestionId('  #abc-123  '), 'ABC-123');
      expect(repository.cleanQuestionId('999999'), '999999');
    });

    test('sanitizeInput strips malicious html/script tags and collapses spaces', () {
      const input = 'This answer is wrong <script>alert("xss")</script> please fix it.';
      final sanitized = repository.sanitizeInput(input);
      expect(sanitized.contains('<script>'), isFalse);
      expect(sanitized.contains('alert("xss")'), isTrue);
      expect(sanitized, 'This answer is wrong alert("xss") please fix it.');
    });

    test('Rate Limiter allows submission initially', () async {
      final result = await repository.checkRateLimit();
      expect(result.allowed, isTrue);
      expect(result.cooldownSecondsRemaining, 0);
      expect(result.dailyCount, 0);
    });

    test('Rate Limiter blocks submissions within 30-second cooldown', () async {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await mockProgressRepo.saveLocalState(
        ReportQuestionRepository.keyLastReportTimestamp,
        nowMs.toString(),
      );

      final result = await repository.checkRateLimit();
      expect(result.allowed, isFalse);
      expect(result.cooldownSecondsRemaining, inInclusiveRange(28, 30));
      expect(result.message, contains('Please wait'));
    });

    test('Rate Limiter blocks submissions when daily limit of 15 is reached', () async {
      final now = DateTime.now();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      
      // Set cooldown expired (e.g. 5 minutes ago)
      final pastMs = now.millisecondsSinceEpoch - 300000;
      await mockProgressRepo.saveLocalState(ReportQuestionRepository.keyLastReportTimestamp, pastMs.toString());
      await mockProgressRepo.saveLocalState(ReportQuestionRepository.keyDailyReportDate, todayStr);
      await mockProgressRepo.saveLocalState(ReportQuestionRepository.keyDailyReportCount, '15');

      final result = await repository.checkRateLimit();
      expect(result.allowed, isFalse);
      expect(result.dailyCount, 15);
      expect(result.message, contains('Daily report limit reached'));
    });

    test('submitReport validates character lengths strictly', () async {
      // 1. Question ID too short (< 3)
      expect(
        () => repository.submitReport(
          questionId: 'ab',
          reasonCategory: 'wrong_answer',
          reasonDetails: 'Valid detailed explanation for test',
          suggestedAnswer: 'Option B',
        ),
        throwsA(predicate((e) => e.toString().contains('Question ID must be between 3 and 50'))),
      );

      // 2. Reason details too short (< 10)
      expect(
        () => repository.submitReport(
          questionId: '618482',
          reasonCategory: 'wrong_answer',
          reasonDetails: 'Short',
          suggestedAnswer: 'Option B',
        ),
        throwsA(predicate((e) => e.toString().contains('at least 10 characters'))),
      );

      // 3. Suggested answer too short (< 2)
      expect(
        () => repository.submitReport(
          questionId: '618482',
          reasonCategory: 'wrong_answer',
          reasonDetails: 'Valid explanation over ten chars',
          suggestedAnswer: 'A',
        ),
        throwsA(predicate((e) => e.toString().contains('at least 2 characters'))),
      );
    });
  });

  group('ReportQuestionScreen Widget & UI Tests', () {
    testWidgets('Renders all fields in English with initialQuestionId prefilled', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportQuestionRepositoryProvider.overrideWithValue(
              ReportQuestionRepository(progressRepo: MockProgressRepository()),
            ),
          ],
          child: const MaterialApp(
            home: ReportQuestionScreen(initialQuestionId: '618482'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Check English Title & Section Headers visible at top
      expect(find.text('Report a Question'), findsOneWidget);
      expect(find.text('1. QUESTION IDENTIFIER'), findsOneWidget);
      expect(find.text('2. REASON FOR REPORTING'), findsOneWidget);

      // Check Prefilled ID
      expect(find.text('618482'), findsOneWidget);

      // Check categories in English
      expect(find.text('Wrong Answer Marked'), findsOneWidget);
      expect(find.text('Factual / Content Error'), findsOneWidget);
      expect(find.text('Typo or Grammar Issue'), findsOneWidget);

      // Print all text widgets to see what is currently rendered
      for (final widget in tester.widgetList<Text>(find.byType(Text))) {
        debugPrint('Found Text: "${widget.data}"');
      }
    });
  });
}
