import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/models/weekly_test_model.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/notifications/prashnix_in_app_notification.dart';
import '../../../../core/state/user_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/widgets/prashnix_3d_action_button.dart';
import '../../../leaderboard/presentation/providers/timed_exam_provider.dart';
import '../../../leaderboard/presentation/screens/leaderboard_screen.dart';
import '../../../leaderboard/presentation/screens/timed_exam_screen.dart';
import '../../../profile/data/repositories/progress_repository.dart';
import '../../../profile/presentation/providers/settings_provider.dart';
import '../../../../core/state/app_refresh_helper.dart';
import '../../data/repositories/weekly_test_repository.dart';

class WeeklyTestScreen extends ConsumerStatefulWidget {
  const WeeklyTestScreen({super.key});

  @override
  ConsumerState<WeeklyTestScreen> createState() => _WeeklyTestScreenState();
}

class _WeeklyTestScreenState extends ConsumerState<WeeklyTestScreen> {
  static const String _reminderPrefKey = 'weekly_test_reminder_set';
  static const String _unlockedCategory = 'Police Bharti';

  static const List<({String id, IconData icon})> _examCategories = [
    (id: 'Police Bharti', icon: Icons.local_police_outlined),
    (id: 'MPSC Rajyaseva', icon: Icons.account_balance_outlined),
    (id: 'Combine Group B & C', icon: Icons.assignment_ind_outlined),
    (id: 'Talathi Bharti', icon: Icons.menu_book_outlined),
  ];

  late Timer _timer;
  Duration _timeLeft = Duration.zero;
  Duration _windowRemaining = Duration.zero;
  bool _isReminderSet = false;
  bool _isLoadingTest = true;
  WeeklyTestModel? _activeTest;
  bool _isTestCompleted = false;
  int? _completedScore;
  String? _selectedSubjectKey;
  bool _showRules = false;
  bool _startingExam = false;
  final Set<String> _waitlistJoined = {};

  @override
  void initState() {
    super.initState();
    _loadInitialState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _recomputeCountdowns();
    });
  }

  Future<void> _loadInitialState() async {
    await Future.wait([
      _loadSavedPreferences(),
      _loadActiveTest(),
    ]);
  }

  Future<void> _loadSavedPreferences() async {
    try {
      final repo = ProgressRepository();
      final rem = await repo.getLocalState(_reminderPrefKey);
      final joined = <String>{};
      for (final cat in _examCategories) {
        if (cat.id == _unlockedCategory) continue;
        final slug = cat.id.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
        final val = await repo.getLocalState('weekly_waitlist_$slug');
        if (val == '1') joined.add(cat.id);
      }
      if (mounted) {
        setState(() {
          _isReminderSet = rem == '1';
          _waitlistJoined
            ..clear()
            ..addAll(joined);
        });
      }
    } catch (_) {}
  }

  Future<void> _loadActiveTest() async {
    if (mounted) {
      setState(() => _isLoadingTest = true);
    }
    try {
      final repo = WeeklyTestRepository();
      final test = await repo.getActiveWeeklyTest(examType: _unlockedCategory);

      bool isCompleted = false;
      int? score;
      if (test != null) {
        final progressRepo = ProgressRepository();
        isCompleted = await progressRepo.isWeeklyTestCompleted(test.id);
        score = await progressRepo.getWeeklyTestScore(test.id);
      }

      if (mounted) {
        setState(() {
          _activeTest = test;
          _isTestCompleted = isCompleted;
          _completedScore = score;
          _isLoadingTest = false;
        });
        _recomputeCountdowns();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingTest = false);
        _recomputeCountdowns();
      }
    }
  }

  DateTime _nextDefaultSundayStart(DateTime now) {
    final diff = (DateTime.sunday - now.weekday) % 7;
    var candidate = DateTime(now.year, now.month, now.day, 12, 0).add(Duration(days: diff));
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 7));
    }
    return candidate;
  }

  void _recomputeCountdowns() {
    final now = DateTime.now();
    DateTime startTarget;
    DateTime endTarget;

    if (_activeTest != null) {
      startTarget = _activeTest!.effectiveStartDateTime;
      endTarget = _activeTest!.effectiveEndDateTime;
    } else {
      startTarget = _nextDefaultSundayStart(now);
      endTarget = startTarget.add(const Duration(hours: 24));
    }

    if (mounted) {
      setState(() {
        _timeLeft = startTarget.difference(now);
        _windowRemaining = endTarget.difference(now);
      });
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatDurationCompact(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final days = safe.inDays.toString().padLeft(2, '0');
    final hours = (safe.inHours % 24).toString().padLeft(2, '0');
    final minutes = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return '${days}d ${hours}h ${minutes}m ${seconds}s';
  }

  String _formatLocalTime(DateTime dt) {
    final hour24 = dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    return '$hour12:$minute $period';
  }

  Future<void> _toggleReminder(String testTitle) async {
    final s = ref.read(appStringsProvider);
    final haptics = ref.read(settingsProvider).hapticsEnabled;
    if (haptics) HapticFeedback.selectionClick();

    final nextState = !_isReminderSet;
    setState(() => _isReminderSet = nextState);

    try {
      await ProgressRepository().saveLocalState(_reminderPrefKey, nextState ? '1' : '0');
    } catch (_) {}

    if (nextState) {
      await NotificationService().requestPermissions();
      final scheduledAt = _activeTest?.effectiveStartDateTime ?? _nextDefaultSundayStart(DateTime.now());
      await NotificationService().scheduleWeeklyExamAt(scheduledAt, customTitle: testTitle);
      if (mounted) {
        PrashnixToast.show(
          context,
          title: s.sundayReminderSet,
          message: s.sundayReminderSetDesc,
          icon: Icons.notifications_active_rounded,
          accentColor: AppColors.green,
        );
      }
    } else {
      await NotificationService().cancelNotification(NotificationService.idSundayExam);
      if (mounted) {
        PrashnixToast.show(
          context,
          title: s.sundayReminderCancelled,
          message: s.sundayReminderCancelledDesc,
          icon: Icons.notifications_off_rounded,
          accentColor: AppColors.textMuted,
        );
      }
    }
  }

  void _showComingSoonSheet(String categoryId, IconData categoryIcon) {
    final s = ref.read(appStringsProvider);
    final haptics = ref.read(settingsProvider).hapticsEnabled;
    if (haptics) HapticFeedback.lightImpact();

    final displayName = s.examCategoryLabel(categoryId);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final cardBg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
            final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
            final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
            final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
            final isJoined = _waitlistJoined.contains(categoryId);

            return Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: borderColor, width: 1.5),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: borderColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.orange.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.orange.withValues(alpha: 0.4)),
                          ),
                          child: Icon(categoryIcon, color: AppColors.orangeShadow, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.orange.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  s.comingSoonBadge,
                                  style: const TextStyle(
                                    color: AppColors.orangeShadow,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.comingSoonSheetTitle(displayName),
                                style: AppTextStyles.h3.copyWith(
                                  color: textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.comingSoonSheetDesc(displayName),
                      style: AppTextStyles.body.copyWith(
                        color: textSecondary,
                        height: 1.45,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDimDark : AppColors.surfaceDimLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome_outlined, size: 17, color: AppColors.blue),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.comingSoonHighlights,
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        final slug = categoryId.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
                        final nextJoined = !isJoined;
                        if (mounted) {
                          setState(() {
                            if (nextJoined) {
                              _waitlistJoined.add(categoryId);
                            } else {
                              _waitlistJoined.remove(categoryId);
                            }
                          });
                        }
                        setModalState(() {});
                        try {
                          await ProgressRepository().saveLocalState(
                            'weekly_waitlist_$slug',
                            nextJoined ? '1' : '0',
                          );
                        } catch (_) {}

                        if (nextJoined && sheetCtx.mounted) {
                          PrashnixToast.show(
                            sheetCtx,
                            title: displayName,
                            message: s.waitlistSavedSnack(displayName),
                            icon: Icons.notifications_active_outlined,
                            accentColor: AppColors.green,
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isJoined
                              ? AppColors.green.withValues(alpha: 0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isJoined ? AppColors.green : borderColor,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isJoined ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
                              size: 20,
                              color: isJoined ? AppColors.greenDarkBevel : textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                isJoined ? s.notifyWaitlistJoined : s.notifyWhenOpen,
                                style: TextStyle(
                                  color: isJoined ? AppColors.greenDarkBevel : textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Icon(
                              isJoined ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                              size: 20,
                              color: isJoined ? AppColors.green : textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Prashnix3DActionButton(
                      text: s.continuePoliceBharti,
                      icon: Icons.arrow_forward_rounded,
                      onTap: () => Navigator.of(sheetCtx).pop(),
                    ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _startTest() async {
    if (_startingExam) return;
    final s = ref.read(appStringsProvider);
    final haptics = ref.read(settingsProvider).hapticsEnabled;

    if (_isTestCompleted) {
      if (haptics) HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.alreadyCompletedTestSnack),
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (haptics) HapticFeedback.heavyImpact();
    setState(() => _startingExam = true);

    try {
      WeeklyTestModel? readyTest = _activeTest;
      if (readyTest == null || readyTest.questions.isEmpty) {
        readyTest = await WeeklyTestRepository().getActiveWeeklyTest(examType: _unlockedCategory);
      }

      if (!mounted) return;

      if (readyTest != null && readyTest.questions.isNotEmpty) {
        ref.read(timedExamProvider.notifier).configureExam(readyTest);
      } else {
        // Trigger lazy load inside TimedExamNotifier when running offline without local DB seed
        ref.read(timedExamProvider.notifier).configureWithQuestions(
              testId: 'local_police_bharti_mock',
              title: s.t(
                'Maharashtra Police Bharti 100-Question Weekly Test',
                'महाराष्ट्र पोलीस भरती १००-प्रश्न साप्ताहिक चाचणी',
              ),
              questions: const [],
            );
      }

      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TimedExamScreen()),
      );

      if (mounted) {
        await Future.wait([
          _loadActiveTest(),
          ref.read(userStoreProvider.notifier).refreshProfile(),
        ]);
      }
    } finally {
      if (mounted) {
        setState(() => _startingExam = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = ref.watch(appStringsProvider);

    final bgColor = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final dimBg = isDark ? AppColors.surfaceDimDark : AppColors.surfaceDimLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    final bool isLiveNow = _activeTest != null
        ? _activeTest!.isLiveAt(DateTime.now())
        : (!_timeLeft.isNegative && _timeLeft.inSeconds == 0);
    final int questionCount = _activeTest?.questions.isNotEmpty == true
        ? _activeTest!.questions.length
        : (_activeTest?.totalQuestions ?? 100);
    final int durationMinutes = _activeTest?.durationMinutes ?? 90;
    final int totalMarks = _activeTest?.totalMarks ?? questionCount;

    final String fallbackTitle = s.t(
      'Maharashtra Police Bharti 100-Question Weekly Test',
      'महाराष्ट्र पोलीस भरती १००-प्रश्न साप्ताहिक चाचणी',
    );
    final String testTitle = s.localizeCurriculumText(
      _activeTest?.title ?? fallbackTitle,
      fallbackEn: 'Maharashtra Police Bharti 100-Question Weekly Test',
    );

    final effectiveStart = _activeTest?.effectiveStartDateTime ?? _nextDefaultSundayStart(DateTime.now());
    final subjectBreakdown = _activeTest?.subjectBreakdown ??
        const {'marathi': 25, 'gk': 25, 'maths': 25, 'reasoning': 25};

    final pillars = <({String key, String label, String desc, Color color, IconData icon})>[
      (
        key: 'marathi',
        label: s.t('Marathi', 'मराठी'),
        desc: s.t('Grammar, idioms & comprehension', 'व्याकरण, म्हणी, वाक्यप्रचार व उतारे'),
        color: AppColors.green,
        icon: Icons.translate_rounded,
      ),
      (
        key: 'gk',
        label: s.t('GK & Polity', 'सामान्य ज्ञान'),
        desc: s.t('Maharashtra geography, history & constitution', 'महाराष्ट्र भूगोल, इतिहास व राज्यघटना'),
        color: AppColors.blue,
        icon: Icons.public_rounded,
      ),
      (
        key: 'maths',
        label: s.t('Arithmetic', 'अंकगणित'),
        desc: s.t('Percentage, ratio, time-speed & profit-loss', 'शेकडेवारी, गुणोत्तर, वेग-वेळ व नफा-तोटा'),
        color: AppColors.orange,
        icon: Icons.calculate_outlined,
      ),
      (
        key: 'reasoning',
        label: s.t('Reasoning', 'बुद्धिमत्ता'),
        desc: s.t('Number series, coding, blood relations & logic', 'संख्या मालिका, सांकेतिक भाषा व तर्क'),
        color: AppColors.yellowShadow,
        icon: Icons.psychology_outlined,
      ),
    ];

    final daysCount = _timeLeft.isNegative ? 0 : _timeLeft.inDays;
    final hoursCount = _timeLeft.isNegative ? 0 : _timeLeft.inHours % 24;
    final minsCount = _timeLeft.isNegative ? 0 : _timeLeft.inMinutes % 60;
    final secsCount = _timeLeft.isNegative ? 0 : _timeLeft.inSeconds % 60;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        top: true,
        bottom: true,
        child: RefreshIndicator(
          onRefresh: () async {
            if (ref.read(settingsProvider).hapticsEnabled) {
              HapticFeedback.mediumImpact();
            }
            await Future.wait([
              refreshAllAppData(ref),
              _loadActiveTest(),
            ]);
          },
          color: AppColors.green,
          backgroundColor: cardBg,
          child: Stack(
            children: [
              CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  // Top Header Strip
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: isLiveNow
                                  ? AppColors.green.withValues(alpha: 0.14)
                                  : AppColors.yellow.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: isLiveNow
                                    ? AppColors.green.withValues(alpha: 0.45)
                                    : AppColors.yellow.withValues(alpha: 0.6),
                                width: 1.4,
                              ),
                            ),
                            child: Icon(
                              isLiveNow ? Icons.sensors_rounded : Icons.emoji_events_outlined,
                              color: isLiveNow ? AppColors.greenDarkBevel : AppColors.yellowShadow,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.weeklyExamHeaderTitle,
                                  style: AppTextStyles.h2.copyWith(
                                    color: textPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  s.weeklyExamSubtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.label.copyWith(
                                    color: textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Reminder Bell
                          GestureDetector(
                            onTap: () => _toggleReminder(testTitle),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _isReminderSet
                                    ? AppColors.green.withValues(alpha: 0.15)
                                    : cardBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _isReminderSet ? AppColors.green : borderColor,
                                  width: 1.4,
                                ),
                              ),
                              child: Icon(
                                _isReminderSet
                                    ? Icons.notifications_active_rounded
                                    : Icons.notifications_none_rounded,
                                size: 21,
                                color: _isReminderSet ? AppColors.greenDarkBevel : textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fade(duration: 240.ms).slideY(begin: -0.05),
                  ),

                  // Scrollable Exam Category Rail (Only Police Bharti Open; Others Scroll & Show Coming Soon)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    s.examCategory,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.h3.copyWith(
                                      color: textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                if (_isLoadingTest) ...[
                                  const SizedBox(width: 8),
                                  const SizedBox(
                                    width: 13,
                                    height: 13,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.green,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 46,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              itemCount: _examCategories.length,
                              separatorBuilder: (_, _) => const SizedBox(width: 10),
                              itemBuilder: (context, index) {
                                final item = _examCategories[index];
                                final isUnlocked = WeeklyTestRepository.isExamTypeUnlocked(item.id);
                                final label = s.examCategoryLabel(item.id);

                                return GestureDetector(
                                  onTap: () {
                                    if (isUnlocked) {
                                      if (ref.read(settingsProvider).hapticsEnabled) {
                                        HapticFeedback.selectionClick();
                                      }
                                      _loadActiveTest();
                                    } else {
                                      _showComingSoonSheet(item.id, item.icon);
                                    }
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: isUnlocked
                                          ? AppColors.green.withValues(alpha: isDark ? 0.2 : 0.12)
                                          : cardBg,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isUnlocked ? AppColors.green : borderColor,
                                        width: isUnlocked ? 1.8 : 1.3,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isUnlocked ? item.icon : Icons.lock_outline_rounded,
                                          size: 16,
                                          color: isUnlocked
                                              ? (isDark ? AppColors.green : AppColors.greenDarkBevel)
                                              : textSecondary,
                                        ),
                                        const SizedBox(width: 7),
                                        Text(
                                          label,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: isUnlocked ? FontWeight.w800 : FontWeight.w700,
                                            color: isUnlocked ? textPrimary : textSecondary,
                                          ),
                                        ),
                                        const SizedBox(width: 7),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isUnlocked
                                                ? AppColors.green
                                                : (isDark ? AppColors.surfaceDimDark : AppColors.surfaceDimLight),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            isUnlocked ? s.openCategoryBadge : s.comingSoonBadge,
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.4,
                                              color: isUnlocked ? Colors.white : textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ).animate().fade(delay: 60.ms, duration: 240.ms),
                  ),

                  // Body Sections
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Hero "Admit Card" Exam Ticket
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: isLiveNow
                                    ? AppColors.green.withValues(alpha: 0.6)
                                    : borderColor,
                                width: 1.6,
                              ),
                              boxShadow: isDark ? null : AppColors.softCardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Status Pill Row
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  alignment: WrapAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: isLiveNow
                                            ? AppColors.green.withValues(alpha: 0.14)
                                            : AppColors.yellow.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: BoxDecoration(
                                              color: isLiveNow ? AppColors.green : AppColors.yellowShadow,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              isLiveNow ? s.liveNowBadge : s.championshipBadge,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: isLiveNow
                                                    ? (isDark ? AppColors.green : AppColors.greenDarkBevel)
                                                    : (isDark ? AppColors.yellow : const Color(0xFF996B00)),
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.7,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${s.formatWeeklyDate(effectiveStart)} • ${_formatLocalTime(effectiveStart)}',
                                      style: TextStyle(
                                        color: textSecondary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 14),
                                Text(
                                  testTitle,
                                  style: AppTextStyles.h2.copyWith(
                                    color: textPrimary,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                  ),
                                ),

                                const SizedBox(height: 16),

                                // Dynamic State Area inside Ticket (Live / Upcoming / Completed)
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 260),
                                  child: _isTestCompleted
                                      ? _CompletedStampBox(
                                          key: const ValueKey('completed_stamp'),
                                          scoreText: s.completedScoreText(_completedScore, questionCount),
                                          nextUnlockText: s.nextTestUnlocksIn(_formatDurationCompact(_timeLeft)),
                                          titleText: s.testCompletedCaps,
                                          leaderboardLabel: s.viewLeaderboardShort,
                                          isDark: isDark,
                                          onLeaderboardTap: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
                                            );
                                          },
                                        )
                                      : isLiveNow
                                          ? Container(
                                              key: const ValueKey('live_box'),
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                              decoration: BoxDecoration(
                                                color: AppColors.green.withValues(alpha: 0.1),
                                                borderRadius: BorderRadius.circular(16),
                                                border: Border.all(
                                                  color: AppColors.green.withValues(alpha: 0.4),
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.play_circle_filled_rounded,
                                                      color: AppColors.green, size: 28),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          s.examWindowOpenTitle,
                                                          style: TextStyle(
                                                            color: isDark ? Colors.white : AppColors.greenDarkBevel,
                                                            fontWeight: FontWeight.w800,
                                                            fontSize: 13.5,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 2),
                                                        Text(
                                                          s.examWindowClosesIn(_formatDurationCompact(_windowRemaining)),
                                                          style: TextStyle(
                                                            color: textSecondary,
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.w600,
                                                            fontFeatures: const [FontFeature.tabularFigures()],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            )
                                          : Column(
                                              key: const ValueKey('countdown_tiles'),
                                              crossAxisAlignment: CrossAxisAlignment.stretch,
                                              children: [
                                                Text(
                                                  s.officialTestStartsIn,
                                                  style: TextStyle(
                                                    color: textSecondary,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 10),
                                                Row(
                                                  children: [
                                                    _FlipTimeTile(
                                                      value: daysCount.toString().padLeft(2, '0'),
                                                      unit: s.countdownDaysShort,
                                                      isDark: isDark,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    _FlipTimeTile(
                                                      value: hoursCount.toString().padLeft(2, '0'),
                                                      unit: s.countdownHoursShort,
                                                      isDark: isDark,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    _FlipTimeTile(
                                                      value: minsCount.toString().padLeft(2, '0'),
                                                      unit: s.countdownMinsShort,
                                                      isDark: isDark,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    _FlipTimeTile(
                                                      value: secsCount.toString().padLeft(2, '0'),
                                                      unit: s.countdownSecsShort,
                                                      isDark: isDark,
                                                      accentColor: AppColors.green,
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                ),
                              ],
                            ),
                          ).animate().fade(delay: 110.ms, duration: 250.ms).slideY(begin: 0.04),

                          const SizedBox(height: 18),

                          // Interactive Exam Blueprint & 4-Subject Balance Card
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: borderColor, width: 1.5),
                              boxShadow: isDark ? null : AppColors.softCardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        s.testBlueprint,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.h3.copyWith(
                                          color: textPrimary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      s.questionsCountTag(questionCount),
                                      style: TextStyle(
                                        color: AppColors.greenDarkBevel,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // 3-column Metric Strip
                                Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                                  decoration: BoxDecoration(
                                    color: dimBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: borderColor),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _SpecItem(
                                          icon: Icons.quiz_outlined,
                                          value: '$questionCount',
                                          label: s.questionsLabel,
                                          isDark: isDark,
                                        ),
                                      ),
                                      Container(width: 1, height: 34, color: borderColor),
                                      Expanded(
                                        child: _SpecItem(
                                          icon: Icons.timer_outlined,
                                          value: '$durationMinutes',
                                          label: s.minutesLabel,
                                          isDark: isDark,
                                        ),
                                      ),
                                      Container(width: 1, height: 34, color: borderColor),
                                      Expanded(
                                        child: _SpecItem(
                                          icon: Icons.military_tech_outlined,
                                          value: '$totalMarks',
                                          label: s.totalMarksLabel,
                                          isDark: isDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 16),

                                // Proportional Subject Bar
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: SizedBox(
                                    height: 8,
                                    child: Row(
                                      children: [
                                        for (final p in pillars)
                                          if ((subjectBreakdown[p.key] ?? 0) > 0)
                                            Expanded(
                                              flex: subjectBreakdown[p.key]!,
                                              child: Container(color: p.color),
                                            ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 12),

                                // Interactive Tappable Subject Weightage Tiles (2x2 flexible grid)
                                Column(
                                  children: [
                                    for (int row = 0; row < 2; row++) ...[
                                      Row(
                                        children: [
                                          for (int col = 0; col < 2; col++) ...[
                                            Expanded(
                                              child: Builder(builder: (context) {
                                                final pillar = pillars[row * 2 + col];
                                                final count = subjectBreakdown[pillar.key] ?? 0;
                                                final isFocused = _selectedSubjectKey == pillar.key;

                                                return GestureDetector(
                                                  onTap: () {
                                                    if (ref.read(settingsProvider).hapticsEnabled) {
                                                      HapticFeedback.selectionClick();
                                                    }
                                                    setState(() {
                                                      _selectedSubjectKey = isFocused ? null : pillar.key;
                                                    });
                                                  },
                                                  child: AnimatedContainer(
                                                    duration: const Duration(milliseconds: 180),
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 10,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: isFocused
                                                          ? pillar.color.withValues(alpha: 0.14)
                                                          : dimBg,
                                                      borderRadius: BorderRadius.circular(12),
                                                      border: Border.all(
                                                        color: isFocused ? pillar.color : borderColor,
                                                        width: isFocused ? 1.5 : 1.0,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      children: [
                                                        Container(
                                                          width: 28,
                                                          height: 28,
                                                          decoration: BoxDecoration(
                                                            color: pillar.color.withValues(alpha: 0.18),
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                          child: Icon(
                                                            pillar.icon,
                                                            size: 15,
                                                            color: pillar.color,
                                                          ),
                                                        ),
                                                        const SizedBox(width: 8),
                                                        Expanded(
                                                          child: Column(
                                                            mainAxisSize: MainAxisSize.min,
                                                            crossAxisAlignment: CrossAxisAlignment.start,
                                                            children: [
                                                              Text(
                                                                pillar.label,
                                                                maxLines: 1,
                                                                overflow: TextOverflow.ellipsis,
                                                                style: TextStyle(
                                                                  color: textPrimary,
                                                                  fontSize: 11.5,
                                                                  fontWeight: FontWeight.w700,
                                                                ),
                                                              ),
                                                              const SizedBox(height: 1),
                                                              Text(
                                                                s.questionsCountTag(count),
                                                                maxLines: 1,
                                                                overflow: TextOverflow.ellipsis,
                                                                style: TextStyle(
                                                                  color: textSecondary,
                                                                  fontSize: 10.5,
                                                                  fontWeight: FontWeight.w600,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              }),
                                            ),
                                            if (col == 0) const SizedBox(width: 8),
                                          ],
                                        ],
                                      ),
                                      if (row == 0) const SizedBox(height: 8),
                                    ],
                                  ],
                                ),

                                // Smooth Inline Inspector for Tapped Subject
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  child: _selectedSubjectKey == null
                                      ? const SizedBox.shrink()
                                      : Builder(builder: (context) {
                                          final selected = pillars.firstWhere(
                                            (p) => p.key == _selectedSubjectKey,
                                          );
                                          final count = subjectBreakdown[selected.key] ?? 0;
                                          return Container(
                                            margin: const EdgeInsets.only(top: 10),
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: selected.color.withValues(alpha: 0.08),
                                              borderRadius: BorderRadius.circular(12),
                                              border: Border.all(
                                                color: selected.color.withValues(alpha: 0.35),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(selected.icon, size: 18, color: selected.color),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    '${selected.label} (${s.marksCountTag(count)}): ${selected.desc}',
                                                    style: TextStyle(
                                                      color: textPrimary,
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                ),
                              ],
                            ),
                          ).animate().fade(delay: 160.ms, duration: 250.ms).slideY(begin: 0.04),

                          const SizedBox(height: 16),

                          // Collapsible Exam Rules Accordion
                          Container(
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: borderColor, width: 1.4),
                            ),
                            child: Column(
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => setState(() => _showRules = !_showRules),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                    child: Row(
                                      children: [
                                        Icon(Icons.fact_check_outlined, size: 19, color: AppColors.blue),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            s.rulesAndPatternTitle,
                                            style: TextStyle(
                                              color: textPrimary,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                        AnimatedRotation(
                                          turns: _showRules ? 0.5 : 0.0,
                                          duration: const Duration(milliseconds: 200),
                                          child: Icon(Icons.keyboard_arrow_down_rounded, color: textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                AnimatedCrossFade(
                                  firstChild: const SizedBox.shrink(),
                                  secondChild: Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                                    child: Column(
                                      children: [
                                        Divider(height: 1, color: borderColor),
                                        const SizedBox(height: 10),
                                        _RuleLine(icon: Icons.check_circle_outline_rounded, text: s.rulePositiveOnly, textColor: textSecondary),
                                        const SizedBox(height: 6),
                                        _RuleLine(icon: Icons.timer_outlined, text: s.ruleAutoSubmit, textColor: textSecondary),
                                        const SizedBox(height: 6),
                                        _RuleLine(icon: Icons.bookmark_border_rounded, text: s.ruleMarkReview, textColor: textSecondary),
                                      ],
                                    ),
                                  ),
                                  crossFadeState:
                                      _showRules ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                                  duration: const Duration(milliseconds: 200),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Championship Rewards Vault (Pure Vector Icons - Zero Emojis)
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.yellow.withValues(alpha: isDark ? 0.35 : 0.6),
                                width: 1.5,
                              ),
                              boxShadow: isDark ? null : AppColors.softCardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.championshipRewards,
                                  style: AppTextStyles.h3.copyWith(
                                    color: isDark ? AppColors.yellow : const Color(0xFF996B00),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _RewardPill(
                                        icon: Icons.bolt_rounded,
                                        color: AppColors.yellowShadow,
                                        label: s.plus1000Xp,
                                        dimBg: dimBg,
                                        borderColor: borderColor,
                                        textColor: textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _RewardPill(
                                        icon: Icons.emoji_events_rounded,
                                        color: AppColors.blue,
                                        label: s.stateRank,
                                        dimBg: dimBg,
                                        borderColor: borderColor,
                                        textColor: textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _RewardPill(
                                        icon: Icons.favorite_rounded,
                                        color: AppColors.red,
                                        label: s.fullReset,
                                        dimBg: dimBg,
                                        borderColor: borderColor,
                                        textColor: textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ).animate().fade(delay: 200.ms, duration: 250.ms).slideY(begin: 0.04),

                          // Clearance for docked 3D CTA above floating bottom navbar
                          SizedBox(height: _isTestCompleted ? 24 : 108),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Docked 3D Action Button (positioned 12px above floating navbar matching Mistake screen)
              if (!_isTestCompleted)
                Positioned(
                  bottom: 12,
                  left: 20,
                  right: 20,
                  child: Prashnix3DActionButton(
                    text: s.startOfficialMockTest,
                    icon: Icons.play_arrow_rounded,
                    onTap: _startTest,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlipTimeTile extends StatelessWidget {
  final String value;
  final String unit;
  final bool isDark;
  final Color? accentColor;

  const _FlipTimeTile({
    required this.value,
    required this.unit,
    required this.isDark,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = accentColor != null
        ? accentColor!.withValues(alpha: isDark ? 0.18 : 0.1)
        : (isDark ? AppColors.surfaceDimDark : AppColors.surfaceDimLight);
    final border = accentColor != null
        ? accentColor!.withValues(alpha: 0.45)
        : (isDark ? AppColors.borderDark : AppColors.borderLight);
    final valueColor = accentColor != null
        ? (isDark ? accentColor! : AppColors.greenDarkBevel)
        : (isDark ? Colors.white : AppColors.textPrimary);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border, width: 1.3),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: AppTextStyles.h2.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              unit,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark ? AppColors.textMutedDark : AppColors.textMuted,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletedStampBox extends StatelessWidget {
  final String titleText;
  final String scoreText;
  final String nextUnlockText;
  final String leaderboardLabel;
  final bool isDark;
  final VoidCallback onLeaderboardTap;

  const _CompletedStampBox({
    super.key,
    required this.titleText,
    required this.scoreText,
    required this.nextUnlockText,
    required this.leaderboardLabel,
    required this.isDark,
    required this.onLeaderboardTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.green.withValues(alpha: 0.12) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.green.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.green, size: 22),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  titleText,
                  style: AppTextStyles.h3.copyWith(
                    color: isDark ? Colors.white : AppColors.greenDarkBevel,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            scoreText,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isDark ? Colors.white70 : AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_clock_outlined, size: 15, color: AppColors.yellowShadow),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    nextUnlockText,
                    style: TextStyle(
                      color: isDark ? AppColors.yellow : const Color(0xFF996B00),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onLeaderboardTap,
            icon: const Icon(Icons.emoji_events_outlined, size: 17, color: AppColors.greenDarkBevel),
            label: Text(
              leaderboardLabel,
              style: const TextStyle(color: AppColors.greenDarkBevel, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final bool isDark;

  const _SpecItem({
    required this.icon,
    required this.value,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.green, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: AppTextStyles.h3.copyWith(
            color: isDark ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label.copyWith(
            color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _RuleLine extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color textColor;

  const _RuleLine({
    required this.icon,
    required this.text,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: AppColors.blue),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: textColor, fontSize: 12.5, height: 1.35, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _RewardPill extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final Color dimBg;
  final Color borderColor;
  final Color textColor;

  const _RewardPill({
    required this.icon,
    required this.color,
    required this.label,
    required this.dimBg,
    required this.borderColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: dimBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: textColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
