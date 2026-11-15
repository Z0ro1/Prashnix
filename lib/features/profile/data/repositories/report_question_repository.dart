import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../../core/config/supabase_config.dart';
import 'progress_repository.dart';

class RateLimitResult {
  final bool allowed;
  final int cooldownSecondsRemaining;
  final int dailyCount;
  final String? message;

  const RateLimitResult({
    required this.allowed,
    this.cooldownSecondsRemaining = 0,
    this.dailyCount = 0,
    this.message,
  });
}

class ReportQuestionRepository {
  final ProgressRepository _progressRepo;

  ReportQuestionRepository({ProgressRepository? progressRepo})
      : _progressRepo = progressRepo ?? ProgressRepository();

  static const String keyLastReportTimestamp = 'last_question_report_timestamp';
  static const String keyDailyReportCount = 'daily_question_report_count';
  static const String keyDailyReportDate = 'daily_question_report_date';
  static const String keyOfflineReportsQueue = 'offline_reported_questions_queue';

  static const int cooldownDurationSeconds = 30;
  static const int maxDailyReports = 15;

  /// Checks if the user is allowed to submit a question report based on cooldown and daily limit.
  Future<RateLimitResult> checkRateLimit() async {
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    // 1. Check 30-second cooldown
    final lastTimestampStr = await _progressRepo.getLocalState(keyLastReportTimestamp);
    if (lastTimestampStr != null) {
      final lastTimeMs = int.tryParse(lastTimestampStr);
      if (lastTimeMs != null) {
        final elapsedSeconds = (now.millisecondsSinceEpoch - lastTimeMs) ~/ 1000;
        if (elapsedSeconds < cooldownDurationSeconds) {
          final remaining = cooldownDurationSeconds - elapsedSeconds;
          return RateLimitResult(
            allowed: false,
            cooldownSecondsRemaining: remaining,
            message: 'Please wait $remaining seconds before submitting another report.',
          );
        }
      }
    }

    // 2. Check daily quota (max 15 reports per 24h)
    final savedDate = await _progressRepo.getLocalState(keyDailyReportDate);
    int dailyCount = 0;
    if (savedDate == todayStr) {
      final countStr = await _progressRepo.getLocalState(keyDailyReportCount);
      dailyCount = int.tryParse(countStr ?? '0') ?? 0;
    } else {
      // New day, reset counter
      await _progressRepo.saveLocalState(keyDailyReportDate, todayStr);
      await _progressRepo.saveLocalState(keyDailyReportCount, '0');
    }

    if (dailyCount >= maxDailyReports) {
      return RateLimitResult(
        allowed: false,
        dailyCount: dailyCount,
        message: 'Daily report limit reached ($maxDailyReports reports). Thank you for your feedback! Please try again tomorrow.',
      );
    }

    return RateLimitResult(
      allowed: true,
      dailyCount: dailyCount,
    );
  }

  /// Sanitizes text input by removing control characters, excess whitespace, and script tags.
  String sanitizeInput(String input) {
    return input
        .replaceAll(RegExp(r'<[^>]*>'), '') // Strip HTML tags
        .replaceAll(RegExp(r'[\r\n\t]+'), ' ') // Normalize whitespace
        .trim();
  }

  /// Normalizes question ID (strips leading '#', trims, converts to uppercase alphanumeric).
  String cleanQuestionId(String rawId) {
    var cleaned = rawId.trim();
    if (cleaned.startsWith('#')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned.trim().toUpperCase();
  }

  /// Submits a reported question to Supabase with rate limiting and input validation.
  Future<void> submitReport({
    required String questionId,
    required String reasonCategory,
    required String reasonDetails,
    required String suggestedAnswer,
    String? userDistrict,
  }) async {
    // 1. Enforce Rate Limit Check
    final rateLimit = await checkRateLimit();
    if (!rateLimit.allowed) {
      throw Exception(rateLimit.message ?? 'Rate limit exceeded. Please wait before submitting.');
    }

    // 2. Input Validation
    final cleanedId = cleanQuestionId(questionId);
    if (cleanedId.length < 3 || cleanedId.length > 50) {
      throw Exception('Question ID must be between 3 and 50 characters.');
    }

    final sanitizedReason = sanitizeInput(reasonDetails);
    if (sanitizedReason.length < 10) {
      throw Exception('Please provide at least 10 characters explaining what is wrong.');
    }
    if (sanitizedReason.length > 500) {
      throw Exception('Reason details must not exceed 500 characters.');
    }

    final sanitizedAnswer = sanitizeInput(suggestedAnswer);
    if (sanitizedAnswer.length < 2) {
      throw Exception('Please provide what you think the correct answer is (at least 2 characters).');
    }
    if (sanitizedAnswer.length > 300) {
      throw Exception('Suggested answer must not exceed 300 characters.');
    }

    final user = SupabaseConfig.client.auth.currentUser;
    final now = DateTime.now();

    final payload = {
      'user_id': user?.id,
      'question_id': cleanedId,
      'display_code': cleanedId,
      'reason_category': reasonCategory,
      'reason_details': sanitizedReason,
      'suggested_correct_answer': sanitizedAnswer,
      'status': 'pending',
      'user_email': user?.email,
      'metadata': {
        'reported_at': now.toIso8601String(),
        'platform': defaultTargetPlatform.name,
        'district': userDistrict,
        'source': 'app_report_screen',
      },
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    };

    // 3. Post to Supabase (with offline resilient fallback)
    try {
      await SupabaseConfig.client.from('reported_questions').insert(payload);
    } catch (e) {
      debugPrint('Supabase insert failed, queueing offline: $e');
      await _queueReportOffline(payload);
    }

    // 4. Update Rate Limit Timestamps & Daily Counter
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final currentCount = rateLimit.dailyCount + 1;
    await _progressRepo.saveLocalState(keyLastReportTimestamp, now.millisecondsSinceEpoch.toString());
    await _progressRepo.saveLocalState(keyDailyReportDate, todayStr);
    await _progressRepo.saveLocalState(keyDailyReportCount, currentCount.toString());
  }

  /// Saves report in offline local queue so it's not lost on connection drops.
  Future<void> _queueReportOffline(Map<String, dynamic> payload) async {
    try {
      final queueJson = await _progressRepo.getLocalState(keyOfflineReportsQueue);
      List<dynamic> queue = [];
      if (queueJson != null) {
        queue = jsonDecode(queueJson) as List<dynamic>;
      }
      queue.add(payload);
      await _progressRepo.saveLocalState(keyOfflineReportsQueue, jsonEncode(queue));
    } catch (e) {
      debugPrint('Error saving offline report: $e');
    }
  }

  /// Flushes any queued offline reports when connectivity is restored.
  Future<void> flushOfflineReports() async {
    try {
      final queueJson = await _progressRepo.getLocalState(keyOfflineReportsQueue);
      if (queueJson == null) return;
      final queue = jsonDecode(queueJson) as List<dynamic>;
      if (queue.isEmpty) return;

      final remaining = <dynamic>[];
      for (final item in queue) {
        try {
          await SupabaseConfig.client.from('reported_questions').insert(item);
        } catch (_) {
          remaining.add(item);
        }
      }

      if (remaining.isEmpty) {
        await _progressRepo.saveLocalState(keyOfflineReportsQueue, '[]');
      } else {
        await _progressRepo.saveLocalState(keyOfflineReportsQueue, jsonEncode(remaining));
      }
    } catch (e) {
      debugPrint('Error flushing offline reports: $e');
    }
  }
}
