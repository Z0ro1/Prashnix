import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/state/user_state.dart';
import '../../../../features/gamification/presentation/providers/heart_economy_provider.dart';
import '../../../../features/gamification/domain/services/heart_engine_service.dart';
import '../../../../features/gamification/presentation/providers/streak_provider.dart';
import '../../../../core/services/ad_service.dart';
import '../../../../features/gamification/presentation/widgets/heart_refill_modal_sheet.dart';
import '../../../../features/gamification/presentation/widgets/heart_regen_timer_widget.dart';
import '../../../../features/quiz/presentation/providers/quiz_provider.dart';
import '../../../../features/quiz/presentation/screens/quiz_screen.dart';
import '../../../../features/profile/presentation/providers/settings_provider.dart';
import '../../../../core/l10n/app_strings.dart';
import '../components/prashnix_audio_service.dart';
import '../components/prashnix_home_timeline.dart';
import '../components/prashnix_stats_bar.dart';
import '../providers/skill_tree_provider.dart';
import '../../../../core/state/app_refresh_helper.dart';
import '../theme/prashnix_colors.dart';
import '../theme/prashnix_text_styles.dart';
import '../../../profile/data/repositories/progress_repository.dart';
import '../../../gamification/domain/models/league_tier.dart';
import '../../../../core/widgets/xp_lightning_icon.dart';

/// Pixel-perfect Prashnix Home / Learning Path Screen integrated with full backend logic.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _isLaunchingLesson = false;

  void _handleNodeTap(SkillNode node) {
    if (node.type == NodeType.milestone && node.status == NodeStatus.completed) {
      _showChestRewardModal(node);
    } else if (node.status == NodeStatus.completed) {
      _onCompletedNodeTap(node);
    } else if (node.status == NodeStatus.active) {
      _onActiveNodeTap(node);
    } else {
      _onLockedNodeTap(node);
    }
  }

  Future<void> _showInsufficientHeartsPopup() async {
    final s = ref.read(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentHearts = ref.read(userStoreProvider).heartCount;
    final dailyAdCount = await ref.read(heartEconomyProvider.notifier).getDailyHeartAdCount();
    const maxAds = HeartEconomy.maxDailyHeartAds;
    final remainingAds = (maxAds - dailyAdCount).clamp(0, maxAds);
    final canWatch = remainingAds > 0;

    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    bool isLoadingAd = false;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Heart Icon
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: PrashnixColors.red.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.heart_broken_rounded, size: 34, color: PrashnixColors.red),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  s.needHeartsTitle,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.bodyFont,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.needHeartsDesc(currentHearts),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.bodyFont,
                    color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Daily Ad Counter Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: canWatch 
                        ? PrashnixColors.green.withValues(alpha: 0.12)
                        : PrashnixColors.textSecondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: canWatch 
                          ? PrashnixColors.green.withValues(alpha: 0.3)
                          : PrashnixColors.textSecondary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        canWatch ? Icons.ondemand_video_rounded : Icons.block_rounded,
                        size: 18,
                        color: canWatch ? PrashnixColors.green : PrashnixColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        canWatch
                            ? s.dailyAdsCount(dailyAdCount, maxAds, remainingAds)
                            : s.dailyAdLimitReached,
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: canWatch ? PrashnixColors.green : PrashnixColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Watch Ad Action
                if (canWatch) ...[
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PrashnixColors.green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: isLoadingAd
                        ? null
                        : () async {
                            final dialogNav = Navigator.of(dialogCtx);
                            setDialogState(() => isLoadingAd = true);
                            
                            await AdMobService().showRewardedAd(
                              type: AdRewardType.heartRefill,
                              currentHearts: currentHearts,
                              onAdClosed: () {
                                if (dialogCtx.mounted) {
                                  setDialogState(() => isLoadingAd = false);
                                }
                              },
                              onEarnedReward: () async {
                                final success = await ref.read(heartEconomyProvider.notifier).rewardAdWatched();
                                if (dialogCtx.mounted && dialogNav.canPop()) {
                                  dialogNav.pop();
                                }
                                if (mounted) {
                                  if (success) {
                                    PrashnixAudioService.playStarChime();
                                    messenger.showSnackBar(
                                      SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: PrashnixColors.green,
                                        content: Text(
                                          s.heartsEarnedSnack(ref.read(userStoreProvider).heartCount),
                                          style: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    );
                                  } else {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        content: Text(s.couldNotClaimHearts),
                                      ),
                                    );
                                  }
                                }
                              },
                              onError: (err) async {
                                if (dialogCtx.mounted) {
                                  setDialogState(() => isLoadingAd = false);
                                }
                                if (mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      content: Text(err),
                                    ),
                                  );
                                }
                              },
                            );
                          },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.ondemand_video_rounded, color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          isLoadingAd ? s.loadingAdCaps : s.watchAdCaps,
                          style: const TextStyle(
                            fontFamily: PrashnixTextStyles.displayFont,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Text(
                    s.allAdsWatchedDesc,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: PrashnixTextStyles.bodyFont,
                      fontSize: 13,
                      color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(
                    s.closeCaps,
                    style: TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showHeartsModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _HeartsOptionSheet(),
    );
  }

  void _showStreakModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _StreakOptionSheet(),
    );
  }

  void _showXpModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _XpOptionSheet(),
    );
  }

  void _showChestRewardModal(SkillNode node) async {
    final s = ref.read(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final repo = ProgressRepository();
    final claimKey = 'chest_claimed_${node.id}';
    final alreadyClaimed = (await repo.getLocalState(claimKey)) == '1';

    if (!mounted) return;

    if (alreadyClaimed) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: PrashnixColors.yellow.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_awesome_rounded, color: PrashnixColors.yellowShadow, size: 38),
              ),
              const SizedBox(height: 16),
              Text(
                s.milestoneCompleted,
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.bodyFont,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                s.milestoneAlreadyClaimedDesc,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.bodyFont,
                  color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryMint,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(s.gotItCaps, style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );
      return;
    }

    PrashnixAudioService.playGemsReward();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool isClaiming = false;
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) => AlertDialog(
            backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: PrashnixColors.yellow.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.card_giftcard_rounded, color: PrashnixColors.yellowShadow, size: 40),
                ),
                const SizedBox(height: 16),
                Text(
                  s.milestoneChestUnlocked,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.bodyFont,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.milestoneChestDesc,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.bodyFont,
                    color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PrashnixColors.yellow,
                    foregroundColor: Colors.black87,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: isClaiming
                      ? null
                      : () async {
                          setDialogState(() => isClaiming = true);
                          await repo.saveLocalState(claimKey, '1');
                          ref.read(userStoreProvider.notifier).addXp(100);
                          if (dialogCtx.mounted) {
                            Navigator.of(dialogCtx).pop();
                          }
                        },
                  child: Text(
                    isClaiming ? s.claimingCaps : s.claimRewardCaps,
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onActiveNodeTap(SkillNode node) {
    final s = ref.read(appStringsProvider);
    PrashnixAudioService.playStarChime();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentLessonIndex = node.completedLessons;
    final lessonNumber = currentLessonIndex + 1;
    final totalLessons = node.totalLessons;
    
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: PrashnixColors.green,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 34),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.lessonNumberOfTotal(lessonNumber, totalLessons),
                          style: const TextStyle(
                            fontFamily: PrashnixTextStyles.displayFont,
                            color: PrashnixColors.greenShadow,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.localizeCurriculumText(node.title),
                          style: TextStyle(
                            fontFamily: PrashnixTextStyles.bodyFont,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: Icon(Icons.close, color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                node.isIncomplete
                    ? s.incompleteNodeHint(
                        node.lessons.isNotEmpty ? node.lessons.length : node.totalLessons,
                      )
                    : (node.lessons.length >= 5 ? s.completeNodeHint : s.activeNodeDesc),
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.bodyFont,
                  color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.35,
                ),
              ),
              if (node.lessons.isNotEmpty) ...[
                const SizedBox(height: 14),
                _buildNodeLessonRoadmap(node, s, isDark, activeIndex: currentLessonIndex),
              ],
              const SizedBox(height: 22),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: PrashnixColors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                onPressed: () {
                  if (_isLaunchingLesson) return;
                  _isLaunchingLesson = true;

                  if (ref.read(settingsProvider).hapticsEnabled) {
                    HapticFeedback.mediumImpact();
                  }
                  Navigator.of(ctx).pop();

                  final hasEnoughHearts = ref.read(heartEconomyProvider.notifier).attemptLessonLaunch();
                  if (hasEnoughHearts) {
                    ref.read(quizProvider.notifier).loadQuestionsForNode(node.id, lessonIndex: currentLessonIndex);
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => const QuizScreen()),
                    ).then((_) {
                      _isLaunchingLesson = false;
                    });
                  } else {
                    _isLaunchingLesson = false;
                    _showInsufficientHeartsPopup();
                  }
                },
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        s.startLessonButton(lessonNumber),
                        style: const TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  void _onCompletedNodeTap(SkillNode node) {
    final s = ref.read(appStringsProvider);
    PrashnixAudioService.playStarChime();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: PrashnixColors.yellow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 34),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.practiceCompletedNodeCaps,
                          style: const TextStyle(
                            fontFamily: PrashnixTextStyles.displayFont,
                            color: PrashnixColors.yellowShadow,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.localizeCurriculumText(node.title),
                          style: TextStyle(
                            fontFamily: PrashnixTextStyles.bodyFont,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: Icon(Icons.close, color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                s.completedNodeDesc,
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.bodyFont,
                  color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              if (node.lessons.isNotEmpty) ...[
                const SizedBox(height: 14),
                _buildNodeLessonRoadmap(node, s, isDark, isAllCompleted: true),
              ],
              const SizedBox(height: 22),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: PrashnixColors.yellowShadow,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                onPressed: () {
                  if (_isLaunchingLesson) return;
                  _isLaunchingLesson = true;

                  if (ref.read(settingsProvider).hapticsEnabled) {
                    HapticFeedback.mediumImpact();
                  }
                  Navigator.of(ctx).pop();

                  final hasEnoughHearts = ref.read(heartEconomyProvider.notifier).attemptLessonLaunch();
                  if (hasEnoughHearts) {
                    ref.read(quizProvider.notifier).loadQuestionsForNode(node.id, lessonIndex: 0);
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => const QuizScreen()),
                    ).then((_) {
                      _isLaunchingLesson = false;
                    });
                  } else {
                    _isLaunchingLesson = false;
                    _showInsufficientHeartsPopup();
                  }
                },
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        s.practiceAgainButton,
                        style: const TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.replay_rounded, size: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildNodeLessonRoadmap(
    SkillNode node,
    AppStrings s,
    bool isDark, {
    int activeIndex = 0,
    bool isAllCompleted = false,
  }) {
    final presentSlots = node.lessons.map((l) => l.orderIndex).toSet();
    final missingSlots = [1, 2, 3, 4, 5]
        .where((idx) => !presentSlots.contains(idx))
        .map((idx) => s.canonicalSlotSubjectName(idx))
        .toList();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDimDark : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : PrashnixColors.border,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.lessonsInSetHeader,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: node.isIncomplete
                      ? PrashnixColors.yellow.withValues(alpha: 0.2)
                      : PrashnixColors.green.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  node.isIncomplete ? s.incompleteNodeBadgeLabel : s.completeNodeBadgeLabel,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: node.isIncomplete
                        ? (isDark ? PrashnixColors.yellow : const Color(0xFF926000))
                        : PrashnixColors.greenShadow,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < node.lessons.length; i++) ...[
            Builder(
              builder: (_) {
                final lesson = node.lessons[i];
                final isDone = isAllCompleted || i < activeIndex;
                final isNext = !isAllCompleted && i == activeIndex;
                final slotTitle = s.localizeCurriculumText(lesson.title);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3.5),
                  child: Row(
                    children: [
                      Icon(
                        isDone
                            ? Icons.check_circle_rounded
                            : (isNext
                                ? Icons.play_circle_filled_rounded
                                : Icons.radio_button_unchecked_rounded),
                        size: 16,
                        color: isDone
                            ? PrashnixColors.green
                            : (isNext
                                ? PrashnixColors.blue
                                : (isDark
                                    ? AppColors.textMutedDark
                                    : PrashnixColors.textSecondary)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          slotTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: PrashnixTextStyles.bodyFont,
                            fontSize: 12.5,
                            fontWeight: isNext ? FontWeight.w800 : FontWeight.w600,
                            color: isDone || isNext
                                ? (isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary)
                                : (isDark
                                    ? AppColors.textMutedDark
                                    : PrashnixColors.textSecondary),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          if (node.isIncomplete && missingSlots.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              s.missingSubjectsLabel(missingSlots.join(', ')),
              style: TextStyle(
                fontFamily: PrashnixTextStyles.bodyFont,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? PrashnixColors.yellow : const Color(0xFF926000),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _onLockedNodeTap(SkillNode node) {
    final s = ref.read(appStringsProvider);
    HapticFeedback.heavyImpact();
    PrashnixAudioService.playTap();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: PrashnixColors.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          s.lockedNodeMessage(s.localizeCurriculumText(node.title)),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
    );
  }

  Future<void> _handleRefresh() async {
    HapticFeedback.mediumImpact();
    await refreshAllAppData(
      ref,
      refreshSkillTree: true,
      refreshMistakesAndSaved: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final userState = ref.watch(userStoreProvider);
    final unitsAsync = ref.watch(skillTreeProvider);
    final s = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final leadingSubtitle = userState.selectedDistrict.trim().isNotEmpty &&
            userState.selectedDistrict != 'Beginner District'
        ? userState.selectedDistrict
        : null;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: PrashnixStatsBar(
        streakDays: userState.streakCount,
        gems: userState.totalXp,
        hearts: userState.heartCount,
        leadingTitle: s.prashnixBrandTitle,
        leadingSubtitle: leadingSubtitle,
        // onCommunityTap: () => context.push('/community'), // Commented out for Community v2
        onHeartsTap: _showHeartsModal,
        onGemsTap: () {
          PrashnixAudioService.playGemsReward();
          _showXpModal();
        },
        onStreakTap: () {
          PrashnixAudioService.playStreakFlame();
          _showStreakModal();
        },
      ),
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: PrashnixColors.green,
        backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
        displacement: 40,
        child: unitsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: PrashnixColors.green),
          ),
          error: (err, stack) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            child: Container(
              height: MediaQuery.of(context).size.height * 0.75,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, color: PrashnixColors.red, size: 52),
                  const SizedBox(height: 16),
                  Text(
                    s.errorLoadingCurriculum(err),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PrashnixColors.green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    onPressed: _handleRefresh,
                    child: Text(s.retryCaps, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
          data: (units) {
            final visibleUnits = units
                .where(
                  (u) => u.nodes.any(
                    (n) => n.type != NodeType.milestone && !n.isIncomplete,
                  ),
                )
                .toList();

            if (visibleUnits.isEmpty) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: Container(
                  height: MediaQuery.of(context).size.height * 0.75,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.school_outlined,
                        size: 64,
                        color: isDark ? AppColors.textSecondaryDark : PrashnixColors.textSecondary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        s.noUnitsAvailable,
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.bodyFont,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.pullDownReload,
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.bodyFont,
                          fontSize: 14,
                          color: isDark ? AppColors.textSecondaryDark : PrashnixColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            int globalCheckpointIndex = 0;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  for (int u = 0; u < visibleUnits.length; u++) ...[
                    ..._buildUnitSection(
                      context,
                      visibleUnits[u],
                      s,
                      _parseHexColor(visibleUnits[u].colorHex),
                      () => globalCheckpointIndex++,
                    ),
                    const SizedBox(height: 22),
                  ],
                  // Padding for floating bottom navigation bar
                  const SizedBox(height: 100),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildUnitSection(
    BuildContext context,
    SkillUnit unit,
    AppStrings s,
    Color unitColor,
    int Function() nextCheckpointIndex,
  ) {
    final standardNodes = unit.nodes
        .where((n) => n.type != NodeType.milestone && !n.isIncomplete)
        .toList();
    final milestoneNodes = unit.nodes.where((n) => n.type == NodeType.milestone).toList();
    final trackedNodes = standardNodes.isNotEmpty ? standardNodes : unit.nodes;
    final completedCount = trackedNodes.where((n) => n.status == NodeStatus.completed).length;

    return [
      PrashnixUnitPillHeader(
        unitNumber: unit.unitNumber,
        title: unit.title,
        completedNodes: completedCount,
        totalNodes: trackedNodes.length,
        unitColor: unitColor,
        strings: s,
        onTap: () {
          final unitTitle = s.localizeCurriculumText(
            unit.title,
            unitNumber: unit.unitNumber,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text(
                s.guidebookToast(unitTitle),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          );
        },
      ),
      const SizedBox(height: 4),
      for (int i = 0; i < standardNodes.length; i++) ...[
        Builder(
          builder: (context) {
            final idx = nextCheckpointIndex();
            final node = standardNodes[i];
            return PrashnixCheckpointTimelineRow(
              node: node,
              checkpointNumber: idx + 1,
              rowIndex: idx,
              isLeftCard: idx.isEven,
              isFirstRow: i == 0,
              isLastRow: i == standardNodes.length - 1 && milestoneNodes.isEmpty,
              prevCompleted: i > 0 && standardNodes[i - 1].status == NodeStatus.completed,
              unitColor: unitColor,
              strings: s,
              onTap: () => _handleNodeTap(node),
            );
          },
        ),
      ],
      for (final milestone in milestoneNodes) ...[
        PrashnixMockGateCard(
          unitNumber: unit.unitNumber,
          milestoneNode: milestone,
          strings: s,
          onTap: () => _handleNodeTap(milestone),
        ),
        const SizedBox(height: 6),
      ],
    ];
  }

  Color _parseHexColor(String? hexString, [Color fallback = PrashnixColors.green]) {
    if (hexString == null || hexString.isEmpty) return fallback;
    try {
      String cleanHex = hexString.replaceAll('#', '').trim();
      if (cleanHex.length == 6) {
        cleanHex = 'FF$cleanHex';
      }
      return Color(int.parse(cleanHex, radix: 16));
    } catch (_) {
      return fallback;
    }
  }
}

class _SheetSyncHeader extends StatelessWidget {
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final String tooltip;

  const _SheetSyncHeader({
    required this.isRefreshing,
    required this.onRefresh,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const SizedBox(width: 36),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        SizedBox(
          width: 36,
          height: 36,
          child: IconButton(
            tooltip: tooltip,
            padding: EdgeInsets.zero,
            onPressed: isRefreshing ? null : onRefresh,
            icon: isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: PrashnixColors.green),
                  )
                : Icon(Icons.refresh_rounded, size: 20, color: muted),
          ),
        ),
      ],
    );
  }
}

class _HeartsOptionSheet extends ConsumerStatefulWidget {
  const _HeartsOptionSheet();

  @override
  ConsumerState<_HeartsOptionSheet> createState() => _HeartsOptionSheetState();
}

class _HeartsOptionSheetState extends ConsumerState<_HeartsOptionSheet> {
  int _dailyAdCount = 0;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _loadLatest();
  }

  Future<void> _loadLatest({bool withCloudSync = true}) async {
    if (mounted) setState(() => _isRefreshing = true);
    try {
      if (withCloudSync) {
        await refreshAllAppData(ref);
      }
      final count = await ref.read(heartEconomyProvider.notifier).getDailyHeartAdCount();
      if (mounted) {
        setState(() {
          _dailyAdCount = count;
          _isRefreshing = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final userState = ref.watch(userStoreProvider);
    ref.watch(heartEconomyProvider);
    final currentHearts = userState.heartCount;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const maxAds = HeartEconomy.maxDailyHeartAds;
    final remainingAds = (maxAds - _dailyAdCount).clamp(0, maxAds);
    final isFull = currentHearts >= HeartEngineService.maxHearts;
    final canWatch = remainingAds > 0 && !isFull;

    return SafeArea(
      child: RefreshIndicator(
        color: PrashnixColors.red,
        onRefresh: () async {
          HapticFeedback.mediumImpact();
          await _loadLatest(withCloudSync: true);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SheetSyncHeader(
                  isRefreshing: _isRefreshing,
                  tooltip: s.refreshStatsTooltip,
                  onRefresh: () {
                    HapticFeedback.selectionClick();
                    _loadLatest(withCloudSync: true);
                  },
                ),
                const SizedBox(height: 8),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: PrashnixColors.red.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.favorite_rounded, size: 34, color: PrashnixColors.red),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.heartsHeader(currentHearts),
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.bodyFont,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                  ),
                ),
                if (currentHearts < HeartEngineService.maxHearts) ...[
                  const SizedBox(height: 6),
                  const HeartRegenTimerWidget(),
                ],
                const SizedBox(height: 8),
                Text(
                  s.heartsModalDesc,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.bodyFont,
                    color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: canWatch
                        ? PrashnixColors.green.withValues(alpha: 0.12)
                        : PrashnixColors.textSecondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isFull
                        ? s.heartsFull
                        : canWatch
                            ? s.dailyRewardedAdsCount(_dailyAdCount, maxAds, remainingAds)
                            : s.dailyLimitReachedShort,
                    style: TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: canWatch ? PrashnixColors.green : PrashnixColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PrashnixColors.blue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    final navCtx = Navigator.of(context, rootNavigator: true).context;
                    Navigator.of(context).pop();
                    PrashnixAudioService.playTap();
                    if (navCtx.mounted) {
                      HeartRefillModalSheet.show(navCtx);
                    }
                  },
                  child: Text(
                    s.refillOptionsAndPractice,
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                if (canWatch) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PrashnixColors.green,
                      side: const BorderSide(color: PrashnixColors.green, width: 2),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () async {
                      final rootCtx = context;
                      final messenger = ScaffoldMessenger.of(rootCtx);
                      Navigator.of(rootCtx).pop();
                      await AdMobService().showRewardedAd(
                        type: AdRewardType.heartRefill,
                        currentHearts: currentHearts,
                        onEarnedReward: () async {
                          final success = await ref.read(heartEconomyProvider.notifier).rewardAdWatched();
                          if (success) {
                            PrashnixAudioService.playStarChime();
                            messenger.showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: PrashnixColors.green,
                                content: Text(
                                  s.heartsClaimedSnack(ref.read(userStoreProvider).heartCount),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            );
                          } else {
                            messenger.showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text(s.couldNotClaimHearts),
                              ),
                            );
                          }
                        },
                        onError: (err) {
                          messenger.showSnackBar(
                            SnackBar(behavior: SnackBarBehavior.floating, content: Text(err)),
                          );
                        },
                      );
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.ondemand_video_rounded, color: PrashnixColors.green),
                        const SizedBox(width: 8),
                        Text(
                          s.watchAdCaps,
                          style: const TextStyle(
                            fontFamily: PrashnixTextStyles.displayFont,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StreakOptionSheet extends ConsumerStatefulWidget {
  const _StreakOptionSheet();

  @override
  ConsumerState<_StreakOptionSheet> createState() => _StreakOptionSheetState();
}

class _StreakOptionSheetState extends ConsumerState<_StreakOptionSheet> {
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _loadLatest();
  }

  Future<void> _loadLatest() async {
    if (mounted) setState(() => _isRefreshing = true);
    try {
      await refreshAllAppData(ref);
      await ref.read(streakProvider.notifier).reconcileStreak();
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final userState = ref.watch(userStoreProvider);
    final liveStreak = ref.watch(streakProvider);
    final todayStr = ref.read(streakProvider.notifier).getIstTodayString();
    final isDoneToday = liveStreak.isPracticedOn(todayStr);
    final liveFreezes = liveStreak.streakFreezes;
    final liveFull = liveFreezes >= 2;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: RefreshIndicator(
        color: PrashnixColors.orange,
        onRefresh: () async {
          HapticFeedback.mediumImpact();
          await _loadLatest();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SheetSyncHeader(
                  isRefreshing: _isRefreshing,
                  tooltip: s.refreshStatsTooltip,
                  onRefresh: () {
                    HapticFeedback.selectionClick();
                    _loadLatest();
                  },
                ),
                const SizedBox(height: 8),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: PrashnixColors.orange.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.local_fire_department_rounded, size: 36, color: PrashnixColors.orange),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.streakDaysTitle(userState.streakCount),
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.bodyFont,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDoneToday
                        ? PrashnixColors.green.withValues(alpha: 0.12)
                        : PrashnixColors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDoneToday
                          ? PrashnixColors.green.withValues(alpha: 0.3)
                          : PrashnixColors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isDoneToday ? Icons.check_circle_rounded : Icons.timer_rounded,
                        size: 18,
                        color: isDoneToday ? PrashnixColors.green : PrashnixColors.orange,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          isDoneToday ? s.streakDoneToday : s.streakSavePrompt,
                          style: TextStyle(
                            fontFamily: PrashnixTextStyles.displayFont,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isDoneToday ? PrashnixColors.green : PrashnixColors.orange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDimDark : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? AppColors.borderDark : PrashnixColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.waterBlue.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.ac_unit_rounded, color: AppColors.waterBlue, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.streakFreezeCount(liveFreezes),
                              style: TextStyle(
                                fontFamily: PrashnixTextStyles.bodyFont,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.streakFreezeDesc,
                              style: TextStyle(
                                fontFamily: PrashnixTextStyles.displayFont,
                                fontSize: 12,
                                color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!liveFull)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.waterBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await ref.read(streakProvider.notifier).equipOrRefillFreeze();
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(s.freezeEquippedSnack),
                                  backgroundColor: AppColors.waterBlue,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                          child: Text(
                            s.equipCaps,
                            style: const TextStyle(
                              fontFamily: PrashnixTextStyles.displayFont,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.waterBlue.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            s.fullFreezeCaps,
                            style: const TextStyle(
                              fontFamily: PrashnixTextStyles.displayFont,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              color: AppColors.waterBlue,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PrashnixColors.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    PrashnixAudioService.playTap();
                  },
                  child: Text(
                    s.keepItUpCaps,
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _XpOptionSheet extends ConsumerStatefulWidget {
  const _XpOptionSheet();

  @override
  ConsumerState<_XpOptionSheet> createState() => _XpOptionSheetState();
}

class _XpOptionSheetState extends ConsumerState<_XpOptionSheet> {
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _loadLatest();
  }

  Future<void> _loadLatest() async {
    if (mounted) setState(() => _isRefreshing = true);
    try {
      await refreshAllAppData(ref);
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final userState = ref.watch(userStoreProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentTier = LeagueTier.fromXp(userState.totalXp);
    final nextTier = currentTier.nextTier;
    final progress = currentTier.progress(userState.totalXp);
    final xpNeeded = currentTier.xpNeededForNext(userState.totalXp);

    return SafeArea(
      child: RefreshIndicator(
        color: PrashnixColors.green,
        onRefresh: () async {
          HapticFeedback.mediumImpact();
          await _loadLatest();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SheetSyncHeader(
                  isRefreshing: _isRefreshing,
                  tooltip: s.refreshStatsTooltip,
                  onRefresh: () {
                    HapticFeedback.selectionClick();
                    _loadLatest();
                  },
                ),
                const SizedBox(height: 8),
                const XpLightningIcon(size: 54, hasShadow: true),
                const SizedBox(height: 8),
                Text(
                  s.totalXpTitle(userState.totalXp),
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.bodyFont,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.xpModalDesc,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontSize: 13,
                    color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: currentTier.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: currentTier.primaryColor.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(currentTier.icon, color: currentTier.primaryColor, size: 28),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  currentTier.localizedName(s.isMarathi),
                                  style: TextStyle(
                                    fontFamily: PrashnixTextStyles.bodyFont,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  s.weeklyXpEarned(userState.weeklyXp),
                                  style: TextStyle(
                                    fontFamily: PrashnixTextStyles.displayFont,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: currentTier.primaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (nextTier != null) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
                            valueColor: AlwaysStoppedAnimation<Color>(currentTier.primaryColor),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.xpToNextTier(xpNeeded, nextTier.localizedName(s.isMarathi)),
                          style: TextStyle(
                            fontFamily: PrashnixTextStyles.displayFont,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PrashnixColors.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    PrashnixAudioService.playTap();
                    context.go('/league');
                  },
                  child: Text(
                    s.viewLeagueLeaderboard,
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
