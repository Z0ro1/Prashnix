import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/report_question_repository.dart';
import '../../../../core/state/user_state.dart';

class ReportQuestionState {
  final bool isSubmitting;
  final bool isSuccess;
  final String? errorMessage;
  final int cooldownSecondsRemaining;
  final int dailyReportsCount;

  const ReportQuestionState({
    this.isSubmitting = false,
    this.isSuccess = false,
    this.errorMessage,
    this.cooldownSecondsRemaining = 0,
    this.dailyReportsCount = 0,
  });

  bool get isInCooldown => cooldownSecondsRemaining > 0;
  bool get isDailyLimitReached => dailyReportsCount >= ReportQuestionRepository.maxDailyReports;
  bool get canSubmit => !isSubmitting && !isInCooldown && !isDailyLimitReached;

  ReportQuestionState copyWith({
    bool? isSubmitting,
    bool? isSuccess,
    String? errorMessage,
    int? cooldownSecondsRemaining,
    int? dailyReportsCount,
  }) {
    return ReportQuestionState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSuccess: isSuccess ?? this.isSuccess,
      errorMessage: errorMessage,
      cooldownSecondsRemaining: cooldownSecondsRemaining ?? this.cooldownSecondsRemaining,
      dailyReportsCount: dailyReportsCount ?? this.dailyReportsCount,
    );
  }
}

class ReportQuestionNotifier extends Notifier<ReportQuestionState> {
  late final ReportQuestionRepository _repository;
  Timer? _countdownTimer;

  @override
  ReportQuestionState build() {
    _repository = ref.watch(reportQuestionRepositoryProvider);
    ref.onDispose(() {
      _countdownTimer?.cancel();
    });
    Future.microtask(() => checkRateLimit());
    return const ReportQuestionState();
  }

  Future<void> checkRateLimit() async {
    final rateLimit = await _repository.checkRateLimit();
    state = state.copyWith(
      cooldownSecondsRemaining: rateLimit.cooldownSecondsRemaining,
      dailyReportsCount: rateLimit.dailyCount,
    );

    if (rateLimit.cooldownSecondsRemaining > 0) {
      _startCountdown(rateLimit.cooldownSecondsRemaining);
    }
  }

  void _startCountdown(int seconds) {
    _countdownTimer?.cancel();
    state = state.copyWith(cooldownSecondsRemaining: seconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final current = state.cooldownSecondsRemaining;
      if (current <= 1) {
        timer.cancel();
        state = state.copyWith(cooldownSecondsRemaining: 0);
      } else {
        state = state.copyWith(cooldownSecondsRemaining: current - 1);
      }
    });
  }

  Future<bool> submitReport({
    required String questionId,
    required String reasonCategory,
    required String reasonDetails,
    required String suggestedAnswer,
  }) async {
    state = state.copyWith(isSubmitting: true, errorMessage: null, isSuccess: false);

    try {
      final userDistrict = ref.read(userStoreProvider).selectedDistrict;
      await _repository.submitReport(
        questionId: questionId,
        reasonCategory: reasonCategory,
        reasonDetails: reasonDetails,
        suggestedAnswer: suggestedAnswer,
        userDistrict: userDistrict,
      );

      state = state.copyWith(
        isSubmitting: false,
        isSuccess: true,
        errorMessage: null,
      );

      // Start 30s cooldown immediately
      _startCountdown(ReportQuestionRepository.cooldownDurationSeconds);
      // Refresh daily limit count
      await checkRateLimit();

      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        isSuccess: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      await checkRateLimit();
      return false;
    }
  }

  void resetSuccess() {
    state = state.copyWith(isSuccess: false, errorMessage: null);
  }
}

final reportQuestionRepositoryProvider = Provider<ReportQuestionRepository>((ref) {
  return ReportQuestionRepository();
});

final reportQuestionProvider = NotifierProvider.autoDispose<ReportQuestionNotifier, ReportQuestionState>(() {
  return ReportQuestionNotifier();
});
