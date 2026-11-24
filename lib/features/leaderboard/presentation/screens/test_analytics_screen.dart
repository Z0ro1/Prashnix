import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../gamification/presentation/providers/heart_economy_provider.dart';
import '../../../../core/state/user_state.dart';
import '../../../profile/data/repositories/progress_repository.dart';
import '../../data/repositories/cloud_sync_repository.dart';
import '../../../gamification/domain/services/xp_engine_service.dart';
import '../providers/timed_exam_provider.dart';
import 'leaderboard_screen.dart';

class TestAnalyticsScreen extends ConsumerStatefulWidget {
  const TestAnalyticsScreen({super.key});

  @override
  ConsumerState<TestAnalyticsScreen> createState() => _TestAnalyticsScreenState();
}

class _TestAnalyticsScreenState extends ConsumerState<TestAnalyticsScreen> {
  bool _isProcessing = true;

  @override
  void initState() {
    super.initState();
    _processRewardsAndSync();
  }

  Future<void> _processRewardsAndSync() async {
    final state = ref.read(timedExamProvider);
    // Anti-Exploit Security: If no questions were answered, grant ZERO rewards!
    if (state.answeredCount == 0) {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
      return;
    }

    final repo = ProgressRepository();
    final weekKey = XpEngineService().getCurrentWeekKey();
    final claimedKey = 'timed_exam_weekly_reward_claimed_$weekKey';
    final alreadyClaimed = await repo.getLocalState(claimedKey) == '1';

    if (!alreadyClaimed) {
      await repo.saveLocalState(claimedKey, '1');

      // 1. Reset Hearts to 5 & Give 500 XP exactly once per week
      final userNotifier = ref.read(userStoreProvider.notifier);
      await userNotifier.addXp(500);
      ref.read(heartEconomyProvider.notifier).refillFull();

      // 2. Cloud Sync
      final user = ref.read(userStoreProvider);
      final syncRepo = CloudSyncRepository();
      await syncRepo.syncProgressToCloud(
        xp: user.totalXp,
        weeklyXp: user.weeklyXp,
        streak: user.streakCount,
        hearts: user.heartCount,
      );
    }

    if (mounted) {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(timedExamProvider);
    final correct = state.correctCount;
    final total = state.questions.length;
    final answered = state.answeredCount;
    
    // Standard mock scoring: 1 mark for correct, -0.25 for incorrect
    final incorrect = answered - correct;
    final score = correct - (incorrect * 0.25);
    final accuracy = answered > 0 ? (correct / answered * 100).round() : 0;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: _isProcessing
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppColors.primaryMint),
                    const SizedBox(height: 24),
                    Text(
                      'Analyzing Score & Syncing to Cloud...',
                      style: AppTextStyles.body.copyWith(color: AppColors.primaryMint),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: Icon(
                        Icons.workspace_premium_rounded,
                        size: 72,
                        color: Color(0xFFF59E0B),
                      ),
                    ).animate().scale(delay: 200.ms, duration: 400.ms, curve: Curves.easeOut),
                    const SizedBox(height: 16),
                    Text(
                      'Exam Submitted',
                      style: AppTextStyles.h1.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ).animate().fade(delay: 300.ms).slideY(begin: 0.1, curve: Curves.easeOut),
                    const SizedBox(height: 32),
                    
                    // Score Card
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            offset: const Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text('Final Score', style: AppTextStyles.label.copyWith(color: Colors.white70)),
                          const SizedBox(height: 8),
                          Text(
                            score.toStringAsFixed(2),
                            style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w600, color: AppColors.canaryYellow),
                          ).animate().fade(delay: 500.ms).scale(curve: Curves.easeOut),
                          Text('out of $total', style: AppTextStyles.label.copyWith(color: Colors.white54)),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _StatItem(label: 'Accuracy', value: '$accuracy%'),
                              _StatItem(label: 'Attempted', value: '$answered'),
                              _StatItem(label: 'Correct', value: '$correct', valueColor: AppColors.primaryMint),
                              _StatItem(label: 'Incorrect', value: '$incorrect', valueColor: AppColors.accentRed),
                            ],
                          ),
                        ],
                      ),
                    ).animate().fade(delay: 400.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                    const SizedBox(height: 32),
                    Text('Rewards Earned', style: AppTextStyles.h3.copyWith(color: Colors.white, fontWeight: FontWeight.w600)).animate().fade(delay: 600.ms),
                    const SizedBox(height: 16),

                    // Rewards
                    Row(
                      children: [
                        Expanded(
                          child: _RewardCard(
                            iconWidget: const Icon(Icons.electric_bolt_rounded, size: 24, color: Color(0xFFF59E0B)),
                            title: '+500 XP',
                            subtitle: 'Weekly score points',
                            color: const Color(0xFFF59E0B),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _RewardCard(
                            iconWidget: const Icon(Icons.favorite_rounded, size: 24, color: Color(0xFFEF4444)),
                            title: 'Full Reset',
                            subtitle: 'Hearts restored',
                            color: const Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ).animate().fade(delay: 700.ms).slideY(begin: 0.1, curve: Curves.easeOut),

                    const SizedBox(height: 32),

                    CustomButton(
                      text: 'View Leaderboard Standings',
                      variant: ButtonVariant.primaryMint,
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (context) => const LeaderboardScreen()),
                        );
                      },
                    ).animate().fade(delay: 800.ms).slideY(begin: 0.1, curve: Curves.easeOut),
                  ],
                ),
              ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _StatItem({required this.label, required this.value, this.valueColor = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: valueColor)),
        const SizedBox(height: 4),
        Text(label, style: AppTextStyles.label.copyWith(color: Colors.white70)),
      ],
    );
  }
}

class _RewardCard extends StatelessWidget {
  final Widget iconWidget;
  final String title;
  final String subtitle;
  final Color color;

  const _RewardCard({
    required this.iconWidget,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          iconWidget,
          const SizedBox(height: 12),
          Text(title, style: AppTextStyles.h3.copyWith(fontSize: 16, color: color, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(subtitle, style: AppTextStyles.label.copyWith(color: Colors.white60)),
        ],
      ),
    );
  }
}
