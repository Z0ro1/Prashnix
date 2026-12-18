import 'dart:async';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../../core/models/question_model.dart';
import '../../../../core/models/weekly_test_model.dart';
import '../../../profile/presentation/providers/settings_provider.dart';
import '../../../quiz/data/repositories/weekly_test_repository.dart';

part 'timed_exam_provider.g.dart';

enum TimedExamStatus { notStarted, running, autoSubmitted, manuallySubmitted }

class SubjectExamStat {
  final int correct;
  final int answered;
  final int total;

  const SubjectExamStat({
    required this.correct,
    required this.answered,
    required this.total,
  });

  int get accuracyPercent => answered > 0 ? ((correct / answered) * 100).round() : 0;
}

class TimedExamState {
  final String testId;
  final String testTitle;
  final String examType;
  final List<QuestionModel> questions;
  final Map<int, String> answers; // questionIndex -> selectedOption ('A'..'D')
  final Set<int> flaggedIndices; // bookmarked / marked for review
  final int currentIndex;
  final TimedExamStatus status;
  final int totalDurationSeconds;
  final int timeRemainingSeconds;
  final bool isLoading;

  const TimedExamState({
    this.testId = '',
    this.testTitle = '',
    this.examType = 'Police Bharti',
    this.questions = const [],
    this.answers = const {},
    this.flaggedIndices = const {},
    this.currentIndex = 0,
    this.status = TimedExamStatus.notStarted,
    this.totalDurationSeconds = 90 * 60,
    this.timeRemainingSeconds = 90 * 60,
    this.isLoading = false,
  });

  QuestionModel? get currentQuestion {
    if (questions.isEmpty || currentIndex < 0 || currentIndex >= questions.length) {
      return null;
    }
    return questions[currentIndex];
  }

  String get timeFormatted {
    final safe = timeRemainingSeconds.clamp(0, 24 * 3600);
    final h = (safe ~/ 3600).toString().padLeft(2, '0');
    final m = ((safe % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  int get elapsedSeconds => (totalDurationSeconds - timeRemainingSeconds).clamp(0, totalDurationSeconds);

  bool get isTimeCritical => timeRemainingSeconds < 10 * 60;

  int get correctCount {
    int count = 0;
    for (int i = 0; i < questions.length; i++) {
      if (questions[i].isAnswerCorrect(answers[i])) {
        count++;
      }
    }
    return count;
  }

  int get answeredCount => answers.length;
  int get unansweredCount => (questions.length - answers.length).clamp(0, questions.length);
  int get flaggedCount => flaggedIndices.length;

  /// Computes accuracy & coverage across Prashnix's 4 official pillars (`marathi`, `gk`, `maths`, `reasoning`).
  Map<String, SubjectExamStat> get subjectBreakdown {
    final totals = <String, int>{'marathi': 0, 'gk': 0, 'maths': 0, 'reasoning': 0};
    final answeredMap = <String, int>{'marathi': 0, 'gk': 0, 'maths': 0, 'reasoning': 0};
    final correctMap = <String, int>{'marathi': 0, 'gk': 0, 'maths': 0, 'reasoning': 0};

    for (int i = 0; i < questions.length; i++) {
      final rawKey = WeeklyTestModel.normalizeSubjectKey(questions[i].subjectTag);
      final bucket = totals.containsKey(rawKey) ? rawKey : 'gk';
      totals[bucket] = (totals[bucket] ?? 0) + 1;
      final ans = answers[i];
      if (ans != null) {
        answeredMap[bucket] = (answeredMap[bucket] ?? 0) + 1;
        if (questions[i].isAnswerCorrect(ans)) {
          correctMap[bucket] = (correctMap[bucket] ?? 0) + 1;
        }
      }
    }

    return {
      for (final k in totals.keys)
        k: SubjectExamStat(
          correct: correctMap[k] ?? 0,
          answered: answeredMap[k] ?? 0,
          total: totals[k] ?? 0,
        ),
    };
  }

  TimedExamState copyWith({
    String? testId,
    String? testTitle,
    String? examType,
    List<QuestionModel>? questions,
    Map<int, String>? answers,
    Set<int>? flaggedIndices,
    int? currentIndex,
    TimedExamStatus? status,
    int? totalDurationSeconds,
    int? timeRemainingSeconds,
    bool? isLoading,
  }) {
    return TimedExamState(
      testId: testId ?? this.testId,
      testTitle: testTitle ?? this.testTitle,
      examType: examType ?? this.examType,
      questions: questions ?? this.questions,
      answers: answers ?? this.answers,
      flaggedIndices: flaggedIndices ?? this.flaggedIndices,
      currentIndex: currentIndex ?? this.currentIndex,
      status: status ?? this.status,
      totalDurationSeconds: totalDurationSeconds ?? this.totalDurationSeconds,
      timeRemainingSeconds: timeRemainingSeconds ?? this.timeRemainingSeconds,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

@riverpod
class TimedExamNotifier extends _$TimedExamNotifier {
  Timer? _timer;

  @override
  TimedExamState build() {
    ref.keepAlive();
    ref.onDispose(() {
      _timer?.cancel();
    });
    return const TimedExamState();
  }

  /// Loads a real [WeeklyTestModel] into the timed exam arena and resets progress cleanly.
  void configureExam(WeeklyTestModel test) {
    _timer?.cancel();
    final durationSec = (test.durationMinutes > 0 ? test.durationMinutes : 90) * 60;
    state = TimedExamState(
      testId: test.id,
      testTitle: test.title,
      examType: test.examType,
      questions: test.questions,
      answers: const {},
      flaggedIndices: const {},
      currentIndex: 0,
      status: TimedExamStatus.notStarted,
      totalDurationSeconds: durationSec,
      timeRemainingSeconds: durationSec,
      isLoading: false,
    );
  }

  /// Loads an explicit question list (e.g. from local SQLite when no Supabase test row exists).
  void configureWithQuestions({
    required String testId,
    required String title,
    required List<QuestionModel> questions,
    String examType = 'Police Bharti',
    int durationMinutes = 90,
  }) {
    _timer?.cancel();
    final durationSec = (durationMinutes > 0 ? durationMinutes : 90) * 60;
    state = TimedExamState(
      testId: testId,
      testTitle: title,
      examType: examType,
      questions: questions,
      answers: const {},
      flaggedIndices: const {},
      currentIndex: 0,
      status: TimedExamStatus.notStarted,
      totalDurationSeconds: durationSec,
      timeRemainingSeconds: durationSec,
      isLoading: false,
    );
  }

  Future<void> startExam() async {
    if (state.status == TimedExamStatus.running) return;

    if (state.questions.isEmpty) {
      state = state.copyWith(isLoading: true);
      final test = await WeeklyTestRepository().getActiveWeeklyTest(examType: 'Police Bharti');
      if (test != null && test.questions.isNotEmpty) {
        final durationSec = (test.durationMinutes > 0 ? test.durationMinutes : 90) * 60;
        state = TimedExamState(
          testId: test.id,
          testTitle: test.title,
          examType: test.examType,
          questions: test.questions,
          answers: const {},
          flaggedIndices: const {},
          currentIndex: 0,
          status: TimedExamStatus.notStarted,
          totalDurationSeconds: durationSec,
          timeRemainingSeconds: durationSec,
          isLoading: false,
        );
      } else {
        state = state.copyWith(isLoading: false);
        return;
      }
    }

    _timer?.cancel();
    state = state.copyWith(status: TimedExamStatus.running, isLoading: false);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.timeRemainingSeconds > 0) {
        state = state.copyWith(timeRemainingSeconds: state.timeRemainingSeconds - 1);
      } else {
        _timer?.cancel();
        state = state.copyWith(status: TimedExamStatus.autoSubmitted);
      }
    });
  }

  void selectOption(String optionIndex) {
    if (state.status != TimedExamStatus.running) return;

    final newAnswers = Map<int, String>.from(state.answers);
    newAnswers[state.currentIndex] = optionIndex;

    if (ref.read(settingsProvider).hapticsEnabled) {
      HapticFeedback.selectionClick();
    }

    state = state.copyWith(answers: newAnswers);
  }

  void clearCurrentOption() {
    if (state.status != TimedExamStatus.running) return;
    if (!state.answers.containsKey(state.currentIndex)) return;

    final newAnswers = Map<int, String>.from(state.answers);
    newAnswers.remove(state.currentIndex);
    state = state.copyWith(answers: newAnswers);
  }

  void toggleFlagCurrent() {
    if (state.questions.isEmpty) return;
    final nextFlags = Set<int>.from(state.flaggedIndices);
    if (nextFlags.contains(state.currentIndex)) {
      nextFlags.remove(state.currentIndex);
    } else {
      nextFlags.add(state.currentIndex);
    }
    if (ref.read(settingsProvider).hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    state = state.copyWith(flaggedIndices: nextFlags);
  }

  void jumpToQuestion(int index) {
    if (index >= 0 && index < state.questions.length) {
      state = state.copyWith(currentIndex: index);
    }
  }

  void nextQuestion() {
    jumpToQuestion(state.currentIndex + 1);
  }

  void prevQuestion() {
    jumpToQuestion(state.currentIndex - 1);
  }

  void submitExam() {
    _timer?.cancel();
    if (ref.read(settingsProvider).hapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
    state = state.copyWith(status: TimedExamStatus.manuallySubmitted);
  }
}
