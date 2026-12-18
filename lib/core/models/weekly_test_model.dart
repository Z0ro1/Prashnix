import 'question_model.dart';

class WeeklyTestModel {
  final String id;
  final String title;
  final String? description;
  final String examType;
  final DateTime scheduledDate;
  final String? startTime;
  final String? endTime;
  final int durationMinutes;
  final int totalMarks;
  final int totalQuestions;
  final List<QuestionModel> questions;
  final bool isActive;

  const WeeklyTestModel({
    required this.id,
    required this.title,
    this.description,
    required this.examType,
    required this.scheduledDate,
    this.startTime,
    this.endTime,
    this.durationMinutes = 90,
    this.totalMarks = 100,
    this.totalQuestions = 100,
    this.questions = const [],
    this.isActive = true,
  });

  /// Resolves the exact local [DateTime] when this test opens.
  DateTime get effectiveStartDateTime {
    final raw = startTime?.trim();
    if (raw != null && raw.isNotEmpty) {
      if (raw.contains('T') || raw.endsWith('Z') || raw.contains('+')) {
        final parsed = DateTime.tryParse(raw);
        if (parsed != null) {
          return parsed.toLocal();
        }
      }
      if (raw.contains(':')) {
        final clean = raw.split('T').last.replaceAll('Z', '');
        final parts = clean.split(':');
        final h = int.tryParse(parts[0]) ?? 12;
        final m = parts.length > 1 ? (int.tryParse(parts[1].substring(0, parts[1].length >= 2 ? 2 : parts[1].length)) ?? 0) : 0;
        return DateTime(scheduledDate.year, scheduledDate.month, scheduledDate.day, h, m);
      }
    }
    return DateTime(scheduledDate.year, scheduledDate.month, scheduledDate.day, 12, 0);
  }

  /// Resolves when the live exam window closes (defaults to 24 hours after start).
  DateTime get effectiveEndDateTime {
    final raw = endTime?.trim();
    if (raw != null && raw.isNotEmpty) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) {
        return parsed.toLocal();
      }
    }
    return effectiveStartDateTime.add(const Duration(hours: 24));
  }

  bool isLiveAt(DateTime now) {
    return !now.isBefore(effectiveStartDateTime) && now.isBefore(effectiveEndDateTime);
  }

  bool isUpcomingAt(DateTime now) {
    return now.isBefore(effectiveStartDateTime);
  }

  bool isEndedAt(DateTime now) {
    return !now.isBefore(effectiveEndDateTime);
  }

  /// Normalizes any subject tag into one of the 4 official Prashnix pillars (`marathi`, `gk`, `maths`, `reasoning`) or `other`.
  static String normalizeSubjectKey(String rawTag) {
    final s = rawTag.trim().toLowerCase();
    if (s.isEmpty || s == 'weekly_test' || s == 'unknown' || s.startsWith('node_')) {
      return 'other';
    }
    if (s.contains('marathi') || s.contains('मराठी')) return 'marathi';
    if (s.contains('math') || s.contains('ankganit') || s.contains('अंकगणित') || s.contains('गणित')) {
      return 'maths';
    }
    if (s.contains('reason') || s.contains('buddhimatta') || s.contains('बुद्धिमत्ता') || s.contains('mental')) {
      return 'reasoning';
    }
    if (s == 'gk' ||
        s.contains('general knowledge') ||
        s.contains('polity') ||
        s.contains('history') ||
        s.contains('geography') ||
        s.contains('science') ||
        s.contains('current') ||
        s.contains('सामान्य ज्ञान') ||
        s.contains('राज्यशास्त्र') ||
        s.contains('भूगोल') ||
        s.contains('इतिहास') ||
        s.contains('विज्ञान')) {
      return 'gk';
    }
    return 'other';
  }

  /// Returns live counts across the 4 official exam pillars, falling back cleanly
  /// when legacy/offline pools only contain untagged node IDs.
  Map<String, int> get subjectBreakdown {
    final counts = <String, int>{
      'marathi': 0,
      'gk': 0,
      'maths': 0,
      'reasoning': 0,
    };
    int taggedCount = 0;

    for (final q in questions) {
      final key = normalizeSubjectKey(q.subjectTag);
      if (key != 'other' && counts.containsKey(key)) {
        counts[key] = (counts[key] ?? 0) + 1;
        taggedCount++;
      }
    }

    if (taggedCount > 0) {
      return counts;
    }

    final targetTotal = questions.isNotEmpty ? questions.length : totalQuestions;
    final perPillar = targetTotal ~/ 4;
    final rem = targetTotal % 4;
    return {
      'marathi': perPillar + (rem > 0 ? 1 : 0),
      'gk': perPillar + (rem > 1 ? 1 : 0),
      'maths': perPillar + (rem > 2 ? 1 : 0),
      'reasoning': perPillar,
    };
  }

  factory WeeklyTestModel.fromMap(Map<String, dynamic> map) {
    List<QuestionModel> qList = [];
    if (map['questions'] != null && map['questions'] is List) {
      final rawList = map['questions'] as List;
      qList = rawList.map((q) {
        if (q is Map<String, dynamic>) {
          final optA = (q['optionA'] ?? q['option_a'] ?? '').toString();
          final optB = (q['optionB'] ?? q['option_b'] ?? '').toString();
          final optC = (q['optionC'] ?? q['option_c'] ?? '').toString();
          final optD = (q['optionD'] ?? q['option_d'] ?? '').toString();
          final rawAns = q['correctOption'] ?? q['correct_option'] ?? q['correct_answer'] ?? 'A';
          final rawSubject = (q['subjectTag'] ?? q['subject_tag'] ?? '').toString().trim();

          return QuestionModel(
            id: q['id']?.toString(),
            displayId: (q['displayId'] ?? q['display_id'])?.toString(),
            subjectTag: rawSubject.isNotEmpty ? rawSubject : 'weekly_test',
            subtopicTag: map['exam_type']?.toString(),
            questionText: q['questionText'] ?? q['question_text'] ?? '',
            optionA: optA,
            optionB: optB,
            optionC: optC,
            optionD: optD,
            correctOption: QuestionModel.resolveCorrectOption(
              rawAnswer: rawAns,
              optA: optA,
              optB: optB,
              optC: optC,
              optD: optD,
            ),
            explanation: q['explanation']?.toString(),
            pyqYear: (q['pyqYear'] ?? q['pyq_year']) is num
                ? ((q['pyqYear'] ?? q['pyq_year']) as num).toInt()
                : null,
            districtTag: (q['districtTag'] ?? q['district_tag'])?.toString(),
            difficultyLevel: ((q['difficultyLevel'] ?? q['difficulty_level']) is num
                    ? ((q['difficultyLevel'] ?? q['difficulty_level']) as num).toInt()
                    : 3)
                .clamp(1, 5),
          );
        }
        return QuestionModel.fromMap(Map<String, dynamic>.from(q as Map));
      }).toList();
    }

    DateTime parsedDate;
    if (map['scheduled_date'] != null) {
      parsedDate = DateTime.tryParse(map['scheduled_date'].toString()) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return WeeklyTestModel(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'साप्ताहिक महासराव चाचणी',
      description: map['description']?.toString(),
      examType: map['exam_type']?.toString() ?? 'Police Bharti',
      scheduledDate: parsedDate,
      startTime: map['start_time']?.toString(),
      endTime: map['end_time']?.toString(),
      durationMinutes: (map['duration_minutes'] as num?)?.toInt() ?? 90,
      totalMarks: (map['total_marks'] as num?)?.toInt() ?? (qList.isNotEmpty ? qList.length : 100),
      totalQuestions: (map['total_questions'] as num?)?.toInt() ?? (qList.isNotEmpty ? qList.length : 100),
      questions: qList,
      isActive: map['is_active'] == null ? true : (map['is_active'] as bool),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'exam_type': examType,
      'scheduled_date': scheduledDate.toIso8601String().split('T')[0],
      'start_time': startTime,
      'end_time': endTime,
      'duration_minutes': durationMinutes,
      'total_marks': totalMarks,
      'total_questions': totalQuestions,
      'is_active': isActive,
    };
  }
}
