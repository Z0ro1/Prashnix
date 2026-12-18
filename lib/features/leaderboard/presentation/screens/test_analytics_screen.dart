import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/state/user_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/widgets/prashnix_3d_action_button.dart';
import '../../../gamification/domain/services/xp_engine_service.dart';
import '../../../gamification/presentation/providers/heart_economy_provider.dart';
import '../../../gamification/presentation/providers/streak_provider.dart';
import '../../../profile/data/repositories/analytics_repository.dart';
import '../../../profile/data/repositories/progress_repository.dart';
import '../../../profile/presentation/providers/mistake_provider.dart';
import '../../../profile/presentation/providers/subject_analytics_provider.dart';
import '../../../quiz/data/repositories/mistake_repository.dart';
import '../../../skill_tree/data/repositories/sync_service.dart';
import '../../data/repositories/cloud_sync_repository.dart';
import '../providers/timed_exam_provider.dart';
import 'leaderboard_screen.dart';

class TestAnalyticsScreen extends ConsumerStatefulWidget {
  const TestAnalyticsScreen({super.key});

  @override
  ConsumerState<TestAnalyticsScreen> createState() => _TestAnalyticsScreenState();
}

class _TestAnalyticsScreenState extends ConsumerState<TestAnalyticsScreen> {
  bool _isProcessing = true;
  bool _showWrongOnly = true;

  @override
  void initState() {
    super.initState();
    _processRewardsAndSync();
  }

  Future<void> _processRewardsAndSync() async {
    final state = ref.read(timedExamProvider);

    // Anti-exploit: require at least one answered question before awarding rewards
    if (state.answeredCount == 0) {
      if (mounted) setState(() => _isProcessing = false);
      return;
    }

    try {
      // Log question attempts for Subject Weakness Heatmap & Mistake Bank
      final analyticsRepo = AnalyticsRepository();
      final mistakeRepo = MistakeRepository();
      for (int i = 0; i < state.questions.length; i++) {
        final chosen = state.answers[i];
        if (chosen == null) continue;
        final q = state.questions[i];
        final isCorrect = q.isAnswerCorrect(chosen);
        if (q.id != null) {
          await analyticsRepo.logAttempt(
            questionId: q.id!,
            subjectTag: q.subjectTag,
            subtopicTag: q.subtopicTag,
            isCorrect: isCorrect,
          );
          if (!isCorrect) {
            await mistakeRepo.logMistake(q.id!, chosen);
          }
        }
      }

      final repo = ProgressRepository();
      final cleanTestId = state.testId.trim().isNotEmpty
          ? state.testId.replaceFirst('weekly_test_', '')
          : XpEngineService().getCurrentWeekKey();
      final claimedKey = 'weekly_test_reward_claimed_$cleanTestId';
      final alreadyClaimed = await repo.getLocalState(claimedKey) == '1';

      if (!alreadyClaimed) {
        await repo.saveLocalState(claimedKey, '1');
        await repo.markWeeklyTestCompleted(cleanTestId, score: state.correctCount);
        await SyncService().pushNodeProgress('weekly_test_$cleanTestId', 1, true);

        const bonusXp = XpEngineService.weeklyTestCompletionBonus;
        await ref.read(userStoreProvider.notifier).addXp(bonusXp);
        ref.read(heartEconomyProvider.notifier).refillFull();
        await ref.read(streakProvider.notifier).recordDailyActivity(xpEarned: bonusXp);

        final user = ref.read(userStoreProvider);
        await CloudSyncRepository().syncProgressToCloud(
          xp: user.totalXp,
          weeklyXp: user.weeklyXp,
          streak: user.streakCount,
          hearts: user.heartCount,
        );
      }

      Future.microtask(() {
        try {
          ref.read(mistakeProvider.notifier).loadMistakes();
          ref.read(subjectAnalyticsProvider.notifier).refresh();
        } catch (_) {}
      });
    } catch (_) {
      // Non-blocking sync protection
    }

    if (mounted) {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(timedExamProvider);
    final s = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    final correct = state.correctCount;
    final total = state.questions.length;
    final answered = state.answeredCount;
    final incorrect = (answered - correct).clamp(0, answered);
    final accuracy = answered > 0 ? ((correct / answered) * 100).round() : 0;
    final breakdown = state.subjectBreakdown;

    final reviewIndices = <int>[];
    for (int i = 0; i < state.questions.length; i++) {
      final chosen = state.answers[i];
      final isCorrect = state.questions[i].isAnswerCorrect(chosen);
      if (_showWrongOnly && isCorrect) continue;
      if (_showWrongOnly && chosen == null) continue;
      reviewIndices.add(i);
    }

    final pillarMeta = <({String key, String label, Color color})>[
      (key: 'marathi', label: s.t('Marathi', 'मराठी'), color: AppColors.green),
      (key: 'gk', label: s.t('GK & Polity', 'सामान्य ज्ञान'), color: AppColors.blue),
      (key: 'maths', label: s.t('Arithmetic', 'अंकगणित'), color: AppColors.orange),
      (key: 'reasoning', label: s.t('Reasoning', 'बुद्धिमत्ता'), color: AppColors.yellowShadow),
    ];

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: _isProcessing
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppColors.green),
                    const SizedBox(height: 18),
                    Text(
                      s.analyzingScoreSync,
                      style: AppTextStyles.body.copyWith(color: textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: AppColors.yellow.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.yellow, width: 2),
                        ),
                        child: const Icon(
                          Icons.workspace_premium_rounded,
                          size: 38,
                          color: AppColors.yellowShadow,
                        ),
                      ),
                    ).animate().scale(duration: 320.ms, curve: Curves.easeOutBack),
                    const SizedBox(height: 14),
                    Text(
                      s.examSubmittedTitle,
                      style: AppTextStyles.h1.copyWith(
                        color: textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),

                    // Score Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor, width: 1.5),
                        boxShadow: isDark ? null : AppColors.softCardShadow,
                      ),
                      child: Column(
                        children: [
                          Text(
                            s.finalScoreLabel,
                            style: AppTextStyles.label.copyWith(color: textSecondary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$correct',
                            style: const TextStyle(
                              fontSize: 52,
                              fontWeight: FontWeight.w800,
                              color: AppColors.green,
                              height: 1.05,
                            ),
                          ),
                          Text(
                            s.outOfTotalLabel(total),
                            style: AppTextStyles.label.copyWith(color: textSecondary),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            child: Divider(height: 1, color: borderColor),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _StatColumn(label: s.accuracyMetricLabel, value: '$accuracy%', color: textPrimary, labelColor: textSecondary),
                              _StatColumn(label: s.attemptedLabel, value: '$answered', color: AppColors.blue, labelColor: textSecondary),
                              _StatColumn(label: s.correctShortLabel, value: '$correct', color: AppColors.green, labelColor: textSecondary),
                              _StatColumn(label: s.incorrectShortLabel, value: '$incorrect', color: AppColors.red, labelColor: textSecondary),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Rewards strip
                    if (state.answeredCount > 0) ...[
                      Text(
                        s.rewardsUnlockedHeading,
                        style: AppTextStyles.h3.copyWith(color: textPrimary, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _RewardTile(
                              icon: Icons.bolt_rounded,
                              iconColor: AppColors.yellowShadow,
                              title: s.plus1000Xp,
                              subtitle: s.weeklyXpBonusSub,
                              bgColor: cardBg,
                              borderColor: borderColor,
                              subtitleColor: textSecondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _RewardTile(
                              icon: Icons.favorite_rounded,
                              iconColor: AppColors.red,
                              title: s.fullReset,
                              subtitle: s.heartsRestoredSub,
                              bgColor: cardBg,
                              borderColor: borderColor,
                              subtitleColor: textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Subject Breakdown
                    Text(
                      s.subjectBreakdownHeading,
                      style: AppTextStyles.h3.copyWith(color: textPrimary, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderColor, width: 1.5),
                      ),
                      child: Column(
                        children: [
                          for (int i = 0; i < pillarMeta.length; i++) ...[
                            Builder(builder: (context) {
                              final meta = pillarMeta[i];
                              final stat = breakdown[meta.key];
                              final t = stat?.total ?? 0;
                              final c = stat?.correct ?? 0;
                              final frac = t > 0 ? (c / t).clamp(0.0, 1.0) : 0.0;
                              return Padding(
                                padding: EdgeInsets.only(bottom: i < pillarMeta.length - 1 ? 12 : 0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          meta.label,
                                          style: TextStyle(
                                            color: textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          '$c / $t',
                                          style: TextStyle(
                                            color: textSecondary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: frac,
                                        minHeight: 8,
                                        backgroundColor: isDark
                                            ? AppColors.surfaceDimDark
                                            : AppColors.surfaceDimLight,
                                        color: meta.color,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Action Buttons
                    Prashnix3DActionButton(
                      text: s.backToWeeklyArena,
                      icon: Icons.check_circle_outline_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        side: BorderSide(color: borderColor, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
                        );
                      },
                      icon: const Icon(Icons.emoji_events_outlined, color: AppColors.yellowShadow, size: 18),
                      label: Text(
                        s.viewLeaderboardShort,
                        style: TextStyle(color: textPrimary, fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Answer Key Review
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            s.reviewAnswerKeyHeading,
                            style: AppTextStyles.h3.copyWith(color: textPrimary, fontWeight: FontWeight.w800),
                          ),
                        ),
                        SegmentedButton<bool>(
                          segments: [
                            ButtonSegment<bool>(value: true, label: Text(s.filterMistakesOnly, style: const TextStyle(fontSize: 11))),
                            ButtonSegment<bool>(value: false, label: Text(s.filterAllQuestions, style: const TextStyle(fontSize: 11))),
                          ],
                          selected: {_showWrongOnly},
                          onSelectionChanged: (set) => setState(() => _showWrongOnly = set.first),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (reviewIndices.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          s.flawlessSubtitle,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body.copyWith(color: textSecondary),
                        ),
                      )
                    else
                      ...reviewIndices.take(50).map((idx) {
                        final q = state.questions[idx];
                        final chosen = state.answers[idx];
                        final isCorrect = q.isAnswerCorrect(chosen);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isCorrect ? AppColors.green.withValues(alpha: 0.4) : AppColors.red.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Q${idx + 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      color: isCorrect ? AppColors.green : AppColors.red,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    q.formattedSubjectLocalized(s.isMarathi),
                                    style: TextStyle(fontSize: 11, color: textSecondary, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                q.questionText,
                                style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    chosen == null ? s.skippedAnswerLabel : s.yourAnswerPrefix(chosen),
                                    style: TextStyle(
                                      color: isCorrect ? AppColors.green : AppColors.red,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    s.correctAnswerPrefix('${q.correctOption} (${q.correctOptionText})'),
                                    style: const TextStyle(
                                      color: AppColors.greenDarkBevel,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              if (q.explanation != null && q.explanation!.trim().isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  q.explanation!,
                                  style: TextStyle(color: textSecondary, fontSize: 12, height: 1.35),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color labelColor;

  const _StatColumn({
    required this.label,
    required this.value,
    required this.color,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 3),
        Text(label, style: AppTextStyles.label.copyWith(color: labelColor, fontSize: 11.5)),
      ],
    );
  }
}

class _RewardTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color bgColor;
  final Color borderColor;
  final Color subtitleColor;

  const _RewardTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.bgColor,
    required this.borderColor,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.h3.copyWith(fontSize: 15, color: iconColor, fontWeight: FontWeight.w800),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: subtitleColor, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
