import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../features/profile/data/repositories/progress_repository.dart';
import '../l10n/app_strings.dart';

/// Centralized, spam-free Notification Service for Prashnix.
/// Follows Prashnix's approach: high-value, polite, timely notifications ONLY when needed.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  final ProgressRepository _progressRepo = ProgressRepository();
  bool _isInitialized = false;

  // Channel Identifiers
  static const String channelStreakId = 'prashnix_streak';
  static const String channelHeartsId = 'prashnix_hearts';
  static const String channelExamsId = 'prashnix_exams';
  static const String channelLeaguesId = 'prashnix_leagues';

  // Notification Fixed IDs (ensures replacement rather than duplicate spam)
  static const int idStreakReminder = 1001;
  static const int idHeartsRestored = 1002;
  static const int idSundayExam = 1003;
  static const int idLeagueResults = 1004;

  static const String _istTimezone = 'Asia/Kolkata';

  /// Initializes the local notification plugin and configures notification channels.
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation(_istTimezone));

      const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notificationsPlugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Create Android Notification Channels
      if (!kIsWeb && Platform.isAndroid) {
        final androidPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

        if (androidPlugin != null) {
          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              channelStreakId,
              'Streak Reminders',
              description: 'Alerts you before midnight if your daily study streak is in danger',
              importance: Importance.high,
              enableVibration: true,
            ),
          );

          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              channelHeartsId,
              'Heart Refills',
              description: 'Notifies you when your hearts are fully replenished',
              importance: Importance.defaultImportance,
            ),
          );

          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              channelExamsId,
              'Weekly Exam Alerts',
              description: 'Sunday 100-mark full mock test announcements',
              importance: Importance.high,
              enableVibration: true,
            ),
          );

          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              channelLeaguesId,
              'League Results',
              description: 'Weekly league promotion and ranking updates',
              importance: Importance.defaultImportance,
            ),
          );
        }
      }

      _isInitialized = true;
      debugPrint('[NotificationService] Initialized successfully');
    } catch (e) {
      debugPrint('[NotificationService] Init error: $e');
    }
  }

  /// Request permissions on Android 13+ and iOS.
  Future<bool> requestPermissions() async {
    try {
      if (!kIsWeb && Platform.isAndroid) {
        final androidPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidPlugin?.requestNotificationsPermission();
        return granted ?? false;
      } else if (!kIsWeb && Platform.isIOS) {
        final iosPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      return true;
    } catch (e) {
      debugPrint('[NotificationService] Permission request error: $e');
      return false;
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('[NotificationService] Notification tapped: ${response.payload}');
    // Deep linking payload handled via app router
  }

  // ---------------------------------------------------------------------------
  // 1. 🔥 STREAK IN DANGER (Prashnix Style: Only at 9:00 PM if NOT completed)
  // ---------------------------------------------------------------------------

  /// Schedules streak reminder for 9:00 PM IST today.
  /// If user has already completed a lesson today, CANCELS the notification immediately (NO SPAM).
  Future<void> evaluateAndScheduleStreakReminder({required bool completedToday}) async {
    if (!_isInitialized) await initialize();

    // Check user setting
    final enabled = await _areNotificationsEnabled();
    if (!enabled) {
      await cancelNotification(idStreakReminder);
      return;
    }

    if (completedToday) {
      debugPrint('[NotificationService] Streak completed today. Cancelling 9 PM alarm.');
      await cancelNotification(idStreakReminder);
      return;
    }

    try {
      final now = tz.TZDateTime.now(tz.getLocation(_istTimezone));
      var scheduledDate = tz.TZDateTime(
        tz.getLocation(_istTimezone),
        now.year,
        now.month,
        now.day,
        21, // 9:00 PM IST
        0,
      );

      // If already past 9:00 PM IST today, do not schedule for today
      if (now.isAfter(scheduledDate)) {
        return;
      }

      const androidDetails = AndroidNotificationDetails(
        channelStreakId,
        'Streak Reminders',
        channelDescription: 'Alerts before midnight if your daily streak is in danger',
        importance: Importance.high,
        priority: Priority.high,
        color: Color(0xFF58CC02), // Prashnix Green
        icon: '@mipmap/launcher_icon',
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          sound: 'default',
        ),
      );

      final lang = (await _progressRepo.getLocalState('app_language')) ?? 'mr';
      final s = AppStrings.fromCode(lang);

      await _notificationsPlugin.zonedSchedule(
        id: idStreakReminder,
        title: s.notifStreakTitle,
        body: s.notifStreakBody,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '/home',
      );

      debugPrint('[NotificationService] Scheduled Streak Reminder for $scheduledDate');
    } catch (e) {
      debugPrint('[NotificationService] Error scheduling streak reminder: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // 2. ❤️ HEARTS RESTORED (Fires only once when 5 hearts are fully full)
  // ---------------------------------------------------------------------------

  /// Schedules a polite notification when 5 hearts are fully replenished.
  Future<void> scheduleHeartsRestoredNotification({required int secondsRemaining}) async {
    if (!_isInitialized) await initialize();

    final enabled = await _areNotificationsEnabled();
    if (!enabled || secondsRemaining <= 0) {
      await cancelNotification(idHeartsRestored);
      return;
    }

    try {
      var scheduledDate = tz.TZDateTime.now(tz.getLocation(_istTimezone))
          .add(Duration(seconds: secondsRemaining));

      // Quiet Hours Protection (10:30 PM - 07:30 AM IST):
      // If hearts refill overnight while the user is asleep,
      // deliver the notification at 07:30 AM next morning so it greets them cheerfully.
      if (scheduledDate.hour >= 23 || scheduledDate.hour < 7 || (scheduledDate.hour == 22 && scheduledDate.minute >= 30)) {
        final morningDay = scheduledDate.hour >= 22 ? scheduledDate.day + 1 : scheduledDate.day;
        scheduledDate = tz.TZDateTime(
          tz.getLocation(_istTimezone),
          scheduledDate.year,
          scheduledDate.month,
          morningDay,
          7,
          30,
        );
      }

      const androidDetails = AndroidNotificationDetails(
        channelHeartsId,
        'Heart Refills',
        channelDescription: 'Notifies when hearts are full',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        color: Color(0xFFFF4B4B), // Heart Red
        icon: '@mipmap/launcher_icon',
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(sound: 'default'),
      );

      final lang = (await _progressRepo.getLocalState('app_language')) ?? 'mr';
      final s = AppStrings.fromCode(lang);

      await _notificationsPlugin.zonedSchedule(
        id: idHeartsRestored,
        title: s.notifHeartsTitle,
        body: s.notifHeartsBody,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '/home',
      );

      debugPrint('[NotificationService] Scheduled Hearts Restored alert for $scheduledDate');
    } catch (e) {
      debugPrint('[NotificationService] Error scheduling hearts alert: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // 3. 📝 SUNDAY WEEKLY EXAM (Fires on Sunday 09:00 AM IST)
  // ---------------------------------------------------------------------------

  /// Schedules the Sunday Weekly Test alert.
  Future<void> scheduleSundayExamNotification() async {
    if (!_isInitialized) await initialize();

    final enabled = await _areNotificationsEnabled();
    if (!enabled) {
      await cancelNotification(idSundayExam);
      return;
    }

    try {
      final now = tz.TZDateTime.now(tz.getLocation(_istTimezone));
      int daysUntilSunday = DateTime.sunday - now.weekday;
      if (daysUntilSunday < 0 || (daysUntilSunday == 0 && now.hour >= 9)) {
        daysUntilSunday += 7;
      }

      final nextSunday = tz.TZDateTime(
        tz.getLocation(_istTimezone),
        now.year,
        now.month,
        now.day + daysUntilSunday,
        9, // 9:00 AM IST
        0,
      );

      const androidDetails = AndroidNotificationDetails(
        channelExamsId,
        'Weekly Exam Alerts',
        channelDescription: 'Sunday 100-mark mock test alerts',
        importance: Importance.high,
        priority: Priority.high,
        color: Color(0xFF6B4EFF), // Exam Purple
        icon: '@mipmap/launcher_icon',
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(sound: 'default'),
      );

      final lang = (await _progressRepo.getLocalState('app_language')) ?? 'mr';
      final s = AppStrings.fromCode(lang);

      await _notificationsPlugin.zonedSchedule(
        id: idSundayExam,
        title: s.notifExamTitle,
        body: s.notifExamBody,
        scheduledDate: nextSunday,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '/weekly',
      );

      debugPrint('[NotificationService] Scheduled Sunday Exam for $nextSunday');
    } catch (e) {
      debugPrint('[NotificationService] Error scheduling Sunday exam: $e');
    }
  }

  /// Schedules a localized reminder for a specific weekly test start timestamp (IST).
  /// Falls back cleanly to Sunday 09:00 AM if [scheduledAt] is in the past.
  Future<void> scheduleWeeklyExamAt(DateTime scheduledAt, {String? customTitle}) async {
    if (!_isInitialized) await initialize();

    final enabled = await _areNotificationsEnabled();
    if (!enabled) {
      await cancelNotification(idSundayExam);
      return;
    }

    try {
      final location = tz.getLocation(_istTimezone);
      final nowIst = tz.TZDateTime.now(location);
      // Remind 15 minutes before the scheduled start time (or fallback if too close/past)
      final reminderInstant = scheduledAt.subtract(const Duration(minutes: 15));
      final targetTz = tz.TZDateTime.from(reminderInstant.toUtc(), location);

      if (!targetTz.isAfter(nowIst)) {
        await scheduleSundayExamNotification();
        return;
      }

      const androidDetails = AndroidNotificationDetails(
        channelExamsId,
        'Weekly Exam Alerts',
        channelDescription: 'Weekly mock test reminder alerts',
        importance: Importance.high,
        priority: Priority.high,
        color: Color(0xFF58CC02),
        icon: '@mipmap/launcher_icon',
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(sound: 'default'),
      );

      final lang = (await _progressRepo.getLocalState('app_language')) ?? 'mr';
      final s = AppStrings.fromCode(lang);

      await _notificationsPlugin.zonedSchedule(
        id: idSundayExam,
        title: customTitle?.trim().isNotEmpty == true ? customTitle! : s.notifExamTitle,
        body: s.notifExamBody,
        scheduledDate: targetTz,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '/weekly',
      );

      debugPrint('[NotificationService] Scheduled Weekly Exam reminder for $targetTz');
    } catch (e) {
      debugPrint('[NotificationService] Error scheduling weekly exam reminder: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // 4. IMMEDIATE UTILITY NOTIFICATION
  // ---------------------------------------------------------------------------

  Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    Color? color,
    String? payload,
  }) async {
    if (!_isInitialized) await initialize();

    final enabled = await _areNotificationsEnabled();
    if (!enabled) return;

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      importance: Importance.high,
      priority: Priority.high,
      color: color ?? const Color(0xFF58CC02),
      icon: '@mipmap/launcher_icon',
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(sound: 'default'),
    );

    await _notificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  /// Cancels a specific notification by ID.
  Future<void> cancelNotification(int id) async {
    try {
      await _notificationsPlugin.cancel(id: id);
    } catch (e) {
      debugPrint('[NotificationService] Cancel error: $e');
    }
  }

  /// Cancels all scheduled and active notifications (e.g. when user toggles off in Settings).
  Future<void> cancelAllNotifications() async {
    try {
      await _notificationsPlugin.cancelAll();
      debugPrint('[NotificationService] All notifications cancelled.');
    } catch (e) {
      debugPrint('[NotificationService] Cancel all error: $e');
    }
  }

  Future<bool> _areNotificationsEnabled() async {
    final val = await _progressRepo.getLocalState('settings_notifications');
    return val == null || val == '1';
  }
}
