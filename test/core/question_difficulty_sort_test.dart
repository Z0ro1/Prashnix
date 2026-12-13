import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/core/models/question_model.dart';

void main() {
  group('QuestionModel difficulty_level & sorting', () {
    test('fromMap parses difficulty_level, defaults to 3, and clamps 1..5', () {
      final qDefault = QuestionModel.fromMap({
        'id': 'q1',
        'subject_tag': 'node_1',
        'question_text': 'Default difficulty test',
        'option_a': 'A1',
        'option_b': 'B1',
        'option_c': 'C1',
        'option_d': 'D1',
        'correct_option': 'A',
      });
      expect(qDefault.difficultyLevel, 3);

      final qLow = QuestionModel.fromMap({
        'id': 'q2',
        'subject_tag': 'node_1',
        'question_text': 'Too low difficulty test',
        'option_a': 'A1',
        'option_b': 'B1',
        'option_c': 'C1',
        'option_d': 'D1',
        'correct_option': 'B',
        'difficulty_level': 0,
      });
      expect(qLow.difficultyLevel, 1);

      final qHigh = QuestionModel.fromMap({
        'id': 'q3',
        'subject_tag': 'node_1',
        'question_text': 'Too high difficulty test',
        'option_a': 'A1',
        'option_b': 'B1',
        'option_c': 'C1',
        'option_d': 'D1',
        'correct_option': 'C',
        'difficulty_level': '9',
      });
      expect(qHigh.difficultyLevel, 5);
    });

    test('toMap includes difficulty_level and questions sort Easy (1) to Hard (5)', () {
      final items = [
        const QuestionModel(
          id: 'hard',
          displayId: '501001',
          subjectTag: 'node_1',
          questionText: 'Hard question',
          optionA: '1',
          optionB: '2',
          optionC: '3',
          optionD: '4',
          correctOption: 'A',
          difficultyLevel: 5,
        ),
        const QuestionModel(
          id: 'easy1',
          displayId: '101001',
          subjectTag: 'node_1',
          questionText: 'Easy question',
          optionA: '1',
          optionB: '2',
          optionC: '3',
          optionD: '4',
          correctOption: 'B',
          difficultyLevel: 1,
        ),
        const QuestionModel(
          id: 'medium',
          displayId: '301001',
          subjectTag: 'node_1',
          questionText: 'Medium question',
          optionA: '1',
          optionB: '2',
          optionC: '3',
          optionD: '4',
          correctOption: 'C',
          difficultyLevel: 3,
        ),
      ];

      items.sort((a, b) => a.difficultyLevel.compareTo(b.difficultyLevel));

      expect(items.map((e) => e.id).toList(), ['easy1', 'medium', 'hard']);
      expect(items.first.toMap()['difficulty_level'], 1);
      expect(items.first.displayCode, '101001');
    });
  });
}
