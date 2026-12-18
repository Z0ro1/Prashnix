import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/models/question_model.dart';
import '../../../../core/models/weekly_test_model.dart';
import 'question_repository.dart';
import '../../../profile/data/repositories/progress_repository.dart';
import '../../../../core/l10n/app_strings.dart';

class WeeklyTestRepository {
  final QuestionRepository _questionRepo;

  static const Set<String> unlockedExamTypes = {'Police Bharti'};

  static bool isExamTypeUnlocked(String examType) {
    return unlockedExamTypes.contains(examType);
  }

  WeeklyTestRepository({QuestionRepository? questionRepo})
      : _questionRepo = questionRepo ?? QuestionRepository();

  WeeklyTestModel? _pickPriorityTest(List<WeeklyTestModel> tests) {
    if (tests.isEmpty) return null;
    final now = DateTime.now();

    final live = tests.where((t) => t.isLiveAt(now)).toList()
      ..sort((a, b) => a.effectiveStartDateTime.compareTo(b.effectiveStartDateTime));
    if (live.isNotEmpty) return live.first;

    final upcoming = tests.where((t) => t.isUpcomingAt(now)).toList()
      ..sort((a, b) => a.effectiveStartDateTime.compareTo(b.effectiveStartDateTime));
    if (upcoming.isNotEmpty) return upcoming.first;

    final sortedPast = List<WeeklyTestModel>.from(tests)
      ..sort((a, b) => b.effectiveStartDateTime.compareTo(a.effectiveStartDateTime));
    return sortedPast.first;
  }

  /// Fetches all active weekly tests for [examType] ordered cleanly.
  Future<List<WeeklyTestModel>> getScheduledWeeklyTests({String examType = 'Police Bharti'}) async {
    if (!isExamTypeUnlocked(examType)) {
      return [];
    }

    // 1. Try Supabase dedicated weekly_tests table
    try {
      final response = await SupabaseConfig.client
          .from('weekly_tests')
          .select('*')
          .eq('is_active', true)
          .eq('exam_type', examType)
          .order('scheduled_date', ascending: true)
          .limit(12);

      final parsed = response
          .map((row) => WeeklyTestModel.fromMap(row))
          .where((t) => t.questions.isNotEmpty)
          .toList();

      if (parsed.isNotEmpty) {
        return parsed;
      }
    } catch (e) {
      if (kDebugMode) {
        print('[WeeklyTestRepository] weekly_tests table query failed, trying nodes: $e');
      }
    }

    // 2. Fallback: Try Supabase nodes with node_type = 'weekly_test'
    try {
      final response = await SupabaseConfig.client
          .from('nodes')
          .select('*, lessons(*, questions(*))')
          .eq('node_type', 'weekly_test')
          .limit(10);

      final List<WeeklyTestModel> nodeTests = [];
      final lang = (await ProgressRepository().getLocalState('app_language')) ?? 'mr';
      final s = AppStrings.fromCode(lang);

      for (final node in response) {
        Map<String, dynamic> meta = {};
        if (node['info_note'] != null && node['info_note'].toString().startsWith('{')) {
          try {
            meta = jsonDecode(node['info_note']);
          } catch (_) {}
        }

        final nodeExam = meta['exam_type']?.toString() ?? 'Police Bharti';
        if (nodeExam != examType) continue;
        if (meta['is_active'] == false) continue;

        final List<QuestionModel> nodeQuestions = [];
        final lessons = node['lessons'] as List? ?? [];
        for (final lesson in lessons) {
          final questions = lesson['questions'] as List? ?? [];
          for (final q in questions) {
            final content = q['content'] as Map<String, dynamic>? ?? {};
            final opts = List<String>.from(content['options'] as List? ?? []);
            final optA = opts.isNotEmpty ? opts[0] : '';
            final optB = opts.length > 1 ? opts[1] : '';
            final optC = opts.length > 2 ? opts[2] : '';
            final optD = opts.length > 3 ? opts[3] : '';
            final resolvedCorrect = QuestionModel.resolveCorrectOption(
              rawAnswer: q['correct_answer'] ?? q['correct_option'],
              optA: optA,
              optB: optB,
              optC: optC,
              optD: optD,
            );
            final rawSubj = (content['subject_tag'] ?? '').toString().trim();

            nodeQuestions.add(QuestionModel(
              id: q['id']?.toString(),
              displayId: q['display_id']?.toString(),
              subjectTag: rawSubj.isNotEmpty ? rawSubj : 'weekly_test',
              subtopicTag: nodeExam,
              questionText: content['text'] ?? '',
              optionA: optA,
              optionB: optB,
              optionC: optC,
              optionD: optD,
              correctOption: resolvedCorrect,
              explanation: content['explanation'],
              pyqYear: content['pyq_year'] is int ? content['pyq_year'] : null,
              districtTag: content['district_tag']?.toString(),
              difficultyLevel: (content['difficulty_level'] is num
                      ? (content['difficulty_level'] as num).toInt()
                      : 3)
                  .clamp(1, 5),
            ));
          }
        }

        if (nodeQuestions.isNotEmpty) {
          final scheduled = meta['scheduled_date'] != null
              ? DateTime.tryParse(meta['scheduled_date']) ?? DateTime.now()
              : DateTime.now();

          final rawNodeTitle = node['title']?.toString() ??
              s.t('Weekly 100-Question Mock Championship', 'साप्ताहिक महासराव १०० प्रश्न चाचणी');

          nodeTests.add(WeeklyTestModel(
            id: node['id'],
            title: s.localizeCurriculumText(rawNodeTitle, fallbackEn: 'Weekly 100-Question Mock Championship'),
            description: meta['description']?.toString(),
            examType: nodeExam,
            scheduledDate: scheduled,
            startTime: meta['start_time']?.toString(),
            endTime: meta['end_time']?.toString(),
            durationMinutes: (meta['duration_minutes'] as num?)?.toInt() ?? 90,
            totalMarks: (meta['total_marks'] as num?)?.toInt() ?? nodeQuestions.length,
            totalQuestions: nodeQuestions.length,
            questions: nodeQuestions,
            isActive: meta['is_active'] ?? true,
          ));
        }
      }

      if (nodeTests.isNotEmpty) {
        return nodeTests;
      }
    } catch (e) {
      if (kDebugMode) {
        print('[WeeklyTestRepository] nodes fallback failed: $e');
      }
    }

    return [];
  }

  /// Fetches the primary current or upcoming Weekly Test for the unlocked exam type.
  Future<WeeklyTestModel?> getActiveWeeklyTest({String? examType}) async {
    final targetExam = (examType == null || examType.isEmpty) ? 'Police Bharti' : examType;
    if (!isExamTypeUnlocked(targetExam)) {
      return null;
    }

    final remoteTests = await getScheduledWeeklyTests(examType: targetExam);
    final chosen = _pickPriorityTest(remoteTests);
    if (chosen != null) {
      return chosen;
    }

    // 3. Offline SQLite fallback (Police Bharti only)
    try {
      final localQuestions = await _questionRepo.getWeeklyTestQuestions(100, 10);
      if (localQuestions.isNotEmpty) {
        final now = DateTime.now();
        final diff = (DateTime.sunday - now.weekday) % 7;
        final daysToAdd = diff == 0 ? 7 : diff;
        var nextSunday = now.add(Duration(days: daysToAdd));
        nextSunday = DateTime(nextSunday.year, nextSunday.month, nextSunday.day, 12, 0, 0);

        final lang = (await ProgressRepository().getLocalState('app_language')) ?? 'mr';
        final s = AppStrings.fromCode(lang);
        return WeeklyTestModel(
          id: 'local_weekly_test_${targetExam.replaceAll(' ', '_')}_${nextSunday.year}_${nextSunday.month}_${nextSunday.day}',
          title: s.t(
            'Maharashtra Police Bharti 100-Question Weekly Test',
            'महाराष्ट्र पोलीस भरती १००-प्रश्न साप्ताहिक चाचणी',
          ),
          examType: targetExam,
          scheduledDate: nextSunday,
          startTime: '12:00',
          durationMinutes: 90,
          totalMarks: localQuestions.length,
          totalQuestions: localQuestions.length,
          questions: localQuestions,
          isActive: true,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('[WeeklyTestRepository] local fallback failed: $e');
      }
    }

    return null;
  }
}
