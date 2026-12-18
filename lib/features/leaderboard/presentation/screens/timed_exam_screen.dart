import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../profile/presentation/providers/settings_provider.dart';
import '../../../quiz/presentation/widgets/interactive_option_pill.dart';
import '../providers/timed_exam_provider.dart';
import 'test_analytics_screen.dart';

class TimedExamScreen extends ConsumerStatefulWidget {
  const TimedExamScreen({super.key});

  @override
  ConsumerState<TimedExamScreen> createState() => _TimedExamScreenState();
}

class _TimedExamScreenState extends ConsumerState<TimedExamScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _hasNavigatedToAnalytics = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(timedExamProvider.notifier).startExam();
      }
    });
  }

  void _confirmExit() {
    final s = ref.read(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        title: Text(
          s.quitExamTitle,
          style: AppTextStyles.h3.copyWith(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        content: Text(
          s.quitExamDesc,
          style: AppTextStyles.body.copyWith(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              s.cancelCaps,
              style: TextStyle(
                color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pop();
            },
            child: Text(
              s.quitCaps,
              style: const TextStyle(
                color: AppColors.red,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmSubmit() {
    final s = ref.read(appStringsProvider);
    final state = ref.read(timedExamProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        title: Text(
          s.submitExamTitle,
          style: AppTextStyles.h3.copyWith(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        content: Text(
          s.submitExamDesc(state.answeredCount, state.questions.length, state.flaggedCount),
          style: AppTextStyles.body.copyWith(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              s.cancelCaps,
              style: TextStyle(
                color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              ref.read(timedExamProvider.notifier).submitExam();
            },
            child: Text(
              s.submitCaps,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(timedExamProvider);
    final notifier = ref.read(timedExamProvider.notifier);
    final s = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    ref.listen<TimedExamState>(timedExamProvider, (previous, next) {
      if (!_hasNavigatedToAnalytics &&
          (next.status == TimedExamStatus.autoSubmitted ||
              next.status == TimedExamStatus.manuallySubmitted)) {
        _hasNavigatedToAnalytics = true;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const TestAnalyticsScreen()),
        );
      }
    });

    final question = state.currentQuestion;
    if (state.isLoading || question == null) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.green),
              const SizedBox(height: 16),
              Text(s.loadingData, style: AppTextStyles.body.copyWith(color: textSecondary)),
            ],
          ),
        ),
      );
    }

    final isFlagged = state.flaggedIndices.contains(state.currentIndex);
    final hasSelected = state.answers.containsKey(state.currentIndex);
    final progressValue = state.questions.isNotEmpty
        ? (state.answeredCount / state.questions.length).clamp(0.0, 1.0)
        : 0.0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: bgColor,
        endDrawer: Drawer(
          backgroundColor: surfaceColor,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        s.questionPaletteTitle,
                        style: AppTextStyles.h3.copyWith(color: textPrimary, fontWeight: FontWeight.w800),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.green.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${state.answeredCount}/${state.questions.length}',
                          style: const TextStyle(
                            color: AppColors.greenDarkBevel,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _LegendDot(color: AppColors.green, label: s.answeredCountLabel, textColor: textSecondary),
                      _LegendDot(color: AppColors.orange, label: s.markedReviewLabel, textColor: textSecondary),
                      _LegendDot(color: borderColor, label: s.remainingCountLabel, textColor: textSecondary),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: borderColor),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: state.questions.length,
                    itemBuilder: (context, index) {
                      final isAnswered = state.answers.containsKey(index);
                      final isItemFlagged = state.flaggedIndices.contains(index);
                      final isCurrent = index == state.currentIndex;

                      Color tileBg = isDark ? AppColors.surfaceDimDark : AppColors.surfaceDimLight;
                      Color tileBorder = borderColor;
                      Color tileText = textSecondary;

                      if (isAnswered) {
                        tileBg = AppColors.green.withValues(alpha: 0.16);
                        tileBorder = AppColors.green;
                        tileText = isDark ? AppColors.green : AppColors.greenDarkBevel;
                      }
                      if (isItemFlagged) {
                        tileBg = AppColors.orange.withValues(alpha: 0.18);
                        tileBorder = AppColors.orange;
                        tileText = isDark ? AppColors.orange : AppColors.orangeShadow;
                      }
                      if (isCurrent) {
                        tileBorder = AppColors.blue;
                        tileBg = AppColors.blue.withValues(alpha: 0.16);
                        tileText = isDark ? Colors.white : AppColors.blueShadow;
                      }

                      return GestureDetector(
                        onTap: () {
                          notifier.jumpToQuestion(index);
                          Navigator.pop(context);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: tileBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: tileBorder,
                              width: isCurrent ? 2.0 : 1.2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: tileText,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _confirmSubmit();
                    },
                    child: Text(
                      s.submitCaps,
                      style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.6),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Top Exam Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  border: Border(bottom: BorderSide(color: borderColor)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: textSecondary),
                      onPressed: _confirmExit,
                    ),
                    const Spacer(),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: state.isTimeCritical
                            ? AppColors.red.withValues(alpha: 0.14)
                            : (isDark ? AppColors.surfaceDimDark : AppColors.surfaceDimLight),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: state.isTimeCritical ? AppColors.red : borderColor,
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 16,
                            color: state.isTimeCritical ? AppColors.red : textPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            state.timeFormatted,
                            style: TextStyle(
                              color: state.isTimeCritical ? AppColors.red : textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.surfaceDimDark : AppColors.surfaceDimLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.grid_view_rounded, size: 17, color: textPrimary),
                            const SizedBox(width: 5),
                            Text(
                              '${state.answeredCount}/${state.questions.length}',
                              style: TextStyle(
                                color: textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              LinearProgressIndicator(
                value: progressValue,
                backgroundColor: isDark ? AppColors.surfaceDimDark : const Color(0xFFEDF2F7),
                color: AppColors.green,
                minHeight: 4,
              ),

              // Question Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Meta Strip
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.green.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Q ${state.currentIndex + 1} / ${state.questions.length}',
                              style: TextStyle(
                                color: isDark ? AppColors.green : AppColors.greenDarkBevel,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: surfaceColor,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: borderColor),
                              ),
                              child: Text(
                                question.formattedSubjectLocalized(s.isMarathi),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textSecondary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: notifier.toggleFlagCurrent,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: isFlagged
                                    ? AppColors.orange.withValues(alpha: 0.16)
                                    : surfaceColor,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isFlagged ? AppColors.orange : borderColor,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isFlagged ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                    size: 15,
                                    color: isFlagged ? AppColors.orange : textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isFlagged ? s.reviewedFlagLabel : s.reviewFlagLabel,
                                    style: TextStyle(
                                      color: isFlagged
                                          ? (isDark ? AppColors.orange : AppColors.orangeShadow)
                                          : textSecondary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Question Text Card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderColor, width: 1.5),
                        ),
                        child: Text(
                          question.questionText,
                          style: AppTextStyles.h3.copyWith(
                            color: textPrimary,
                            height: 1.45,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      ...['A', 'B', 'C', 'D'].map((label) {
                        final String text;
                        switch (label) {
                          case 'A':
                            text = question.optionA;
                            break;
                          case 'B':
                            text = question.optionB;
                            break;
                          case 'C':
                            text = question.optionC;
                            break;
                          default:
                            text = question.optionD;
                        }
                        final isSelected = state.answers[state.currentIndex] == label;
                        return InteractiveOptionPill(
                          label: label,
                          text: text,
                          state: isSelected ? OptionState.selected : OptionState.defaultState,
                          onTap: () => notifier.selectOption(label),
                        );
                      }),

                      if (hasSelected)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              if (ref.read(settingsProvider).hapticsEnabled) {
                                HapticFeedback.selectionClick();
                              }
                              notifier.clearCurrentOption();
                            },
                            icon: Icon(Icons.backspace_outlined, size: 15, color: textSecondary),
                            label: Text(
                              s.clearChoiceLabel,
                              style: TextStyle(
                                color: textSecondary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Bottom Exam Footer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  border: Border(top: BorderSide(color: borderColor)),
                ),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: state.currentIndex > 0 ? notifier.prevQuestion : null,
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 15),
                      label: Text(s.prevQuestionLabel),
                      style: TextButton.styleFrom(
                        foregroundColor: textPrimary,
                        disabledForegroundColor: textSecondary.withValues(alpha: 0.4),
                      ),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _confirmSubmit,
                      child: Text(
                        s.submitCaps,
                        style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: state.currentIndex < state.questions.length - 1
                          ? notifier.nextQuestion
                          : _confirmSubmit,
                      style: TextButton.styleFrom(foregroundColor: AppColors.greenDarkBevel),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.currentIndex < state.questions.length - 1
                                ? s.nextQuestionLabel
                                : s.submitCaps,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 15),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final Color textColor;

  const _LegendDot({
    required this.color,
    required this.label,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
