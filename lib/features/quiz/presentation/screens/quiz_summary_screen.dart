import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/progress_ring.dart';
import '../../../../core/services/ad_service.dart';
import '../../../profile/presentation/screens/mistake_review_screen.dart';
import '../providers/quiz_provider.dart';
import '../../../../core/l10n/app_strings.dart';

class QuizSummaryArgs {
  final int correctAnswers;
  final int totalQuestions;
  final int baseXpEarned;
  final int streakIncrement;
  final int mistakesCount;
  final bool hasMistakes;

  const QuizSummaryArgs({
    required this.correctAnswers,
    required this.totalQuestions,
    required this.baseXpEarned,
    required this.streakIncrement,
    this.mistakesCount = 0,
    this.hasMistakes = false,
  });
}

class QuizSummaryScreen extends ConsumerWidget {
  final QuizSummaryArgs? args;

  const QuizSummaryScreen({super.key, this.args});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(quizProvider);
    final s = ref.watch(appStringsProvider);

    final int total = args?.totalQuestions ??
        (state.initialQuestionCount > 0
            ? state.initialQuestionCount
            : state.questions.length);

    final int correct = args?.correctAnswers ??
        (total > 0
            ? (total - state.mistakesCount).clamp(0, total)
            : state.correctAnswers);

    final int xp = args?.baseXpEarned ?? state.baseXpEarned;
    final int streak = args?.streakIncrement ?? state.streakIncrement;
    final bool showMistakesButton =
        (args?.hasMistakes ?? false) ||
        (args?.mistakesCount ?? state.mistakesCount) > 0 ||
        (total > 0 && correct < total);

    final double progress = total > 0 ? (correct / total).clamp(0.0, 1.0) : 0.0;
    final int accuracy = (progress * 100).round();
    
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final mutedTextColor = isDark ? AppColors.textMutedDark : AppColors.textMutedLight;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          ref.read(quizProvider.notifier).resetQuiz();
        }
      },
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 12),
                          Text(
                            s.sprintComplete,
                            style: AppTypography.displayHero.copyWith(
                              color: textColor,
                            ),
                            textAlign: TextAlign.center,
                          ).animate().fade().slideY(begin: -0.2),
                          const SizedBox(height: 32),
                          
                          // Accuracy Ring / Score using the new ProgressRing
                          Center(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: progress),
                              duration: 1500.ms,
                              curve: Curves.easeOutCubic,
                              builder: (context, value, child) {
                                return ProgressRing(
                                  progress: value,
                                  size: 200,
                                  strokeWidth: 18,
                                  activeColor: AppColors.primaryGreenDark,
                                  inactiveColor: AppColors.primaryGreen,
                                  centerContent: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$accuracy%',
                                        style: AppTypography.displayHero.copyWith(
                                          color: AppColors.primaryGreenDark,
                                        ),
                                      ),
                                      Text(
                                        s.correctOutOfTotal(correct, total),
                                        style: AppTypography.labelLarge.copyWith(color: mutedTextColor),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
                          ),
                          
                          const SizedBox(height: 32),
                          
                          // Rewards Breakdown using the clean AppCard
                          AppCard(
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(s.totalXpEarned, style: AppTypography.headlineSmall.copyWith(color: textColor)),
                                    Text('+$xp XP', style: AppTypography.headlineMedium.copyWith(color: AppColors.primaryGreenDark)),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                                  child: Divider(color: isDark ? AppColors.borderDark : AppColors.borderLight, height: 1),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      streak > 0 ? s.streakExtended : s.streakMaintained,
                                      style: AppTypography.headlineSmall.copyWith(color: textColor),
                                    ),
                                    Text(
                                      streak > 0 ? '+$streak 🔥' : s.maintainedFlame,
                                      style: AppTypography.headlineMedium.copyWith(color: AppColors.stepOrange),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ).animate().fade(delay: 800.ms).slideY(begin: 0.2),
                          
                          const Spacer(),
                          const SizedBox(height: 24),
                          
                          if (showMistakesButton) ...[
                            CustomButton(
                              text: s.reviewMistakes,
                              variant: ButtonVariant.outline,
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => const MistakeReviewScreen(initialTab: 1),
                                  ),
                                );
                              },
                            ).animate().fade(delay: 1000.ms),
                            const SizedBox(height: 16),
                          ],
                          
                          CustomButton(
                            text: s.continueToRoadmap,
                            variant: ButtonVariant.primaryMint,
                            onPressed: () {
                              AdMobService().showInterstitialAd(
                                onAdClosed: () {
                                  if (context.mounted) {
                                    ref.read(quizProvider.notifier).resetQuiz();
                                    Navigator.of(context).pop(); // Pop back to roadmap
                                  }
                                },
                              );
                            },
                          ).animate().fade(delay: 1200.ms).slideY(begin: 0.2),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
