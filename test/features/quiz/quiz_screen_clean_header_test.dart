import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/core/models/question_model.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/features/profile/presentation/providers/saved_questions_provider.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';
import 'package:prashnix/features/quiz/presentation/providers/quiz_provider.dart';
import 'package:prashnix/features/quiz/presentation/screens/quiz_screen.dart';

class _TestSettingsNotifier extends SettingsNotifier {
  @override
  SettingsState build() => const SettingsState(
        appLanguage: 'mr',
        soundEnabled: false,
        hapticsEnabled: false,
      );
}

class _TestUserStore extends UserStore {
  @override
  UserModel build() => const UserModel(username: 'Tester', heartCount: 5);
}

class _TestSavedQuestionsNotifier extends SavedQuestionsNotifier {
  @override
  FutureOr<List<QuestionModel>> build() => const [];
}

class _TestQuizNotifier extends QuizNotifier {
  @override
  QuizState build() => QuizState(
        isLoading: false,
        nodeId: 'b7edfd3a-9ffc-43c9-92e3-230af81c9c2e',
        questions: const [
          QuestionModel(
            id: 'q-uuid-1',
            displayId: '598559',
            subjectTag: 'b7edfd3a-9ffc-43c9-92e3-230af81c9c2e',
            questionText: 'उताऱ्यात खालीलपैकी कोणत्या पक्षाचे वर्णन आलेले नाही?',
            optionA: 'कोकीळ',
            optionB: 'साळुंकी',
            optionC: 'पोपट',
            optionD: 'कावळे',
            correctOption: 'D',
          ),
        ],
      );
}

void main() {
  testWidgets('QuizScreen hides raw node UUID pill while keeping clean question 6-digit ID chip', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _TestSettingsNotifier()),
          userStoreProvider.overrideWith(() => _TestUserStore()),
          savedQuestionsProvider.overrideWith(() => _TestSavedQuestionsNotifier()),
          quizProvider.overrideWith(() => _TestQuizNotifier()),
        ],
        child: const MaterialApp(home: QuizScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('b7edfd3a'), findsNothing);
    expect(find.text('उताऱ्यात खालीलपैकी कोणत्या पक्षाचे वर्णन आलेले नाही?'), findsOneWidget);
    expect(find.text('ID: #598559'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
