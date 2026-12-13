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
import '../../data/repositories/sync_service.dart';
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
                    child: Text('💔', style: TextStyle(fontSize: 36)),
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

  void _showHeartsModal(int currentHearts) async {
    final s = ref.read(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dailyAdCount = await ref.read(heartEconomyProvider.notifier).getDailyHeartAdCount();
    const maxAds = HeartEconomy.maxDailyHeartAds;
    final remainingAds = (maxAds - dailyAdCount).clamp(0, maxAds);
    final isFull = currentHearts >= HeartEngineService.maxHearts;
    final canWatch = remainingAds > 0 && !isFull;

    if (!mounted) return;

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
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('❤️', style: TextStyle(fontSize: 44)),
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
                if (currentHearts < 5) ...[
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
                // Daily Ads Status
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
                            ? s.dailyRewardedAdsCount(dailyAdCount, maxAds, remainingAds)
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
                // Practice Mistakes Button
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PrashnixColors.blue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    PrashnixAudioService.playTap();
                    HeartRefillModalSheet.show(context);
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
                // Watch Ad Button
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
                      Navigator.of(ctx).pop();
                      await AdMobService().showRewardedAd(
                        type: AdRewardType.heartRefill,
                        currentHearts: currentHearts,
                        onEarnedReward: () async {
                          final success = await ref.read(heartEconomyProvider.notifier).rewardAdWatched();
                          if (!mounted) return;
                          if (success) {
                            PrashnixAudioService.playStarChime();
                            ScaffoldMessenger.of(context).showSnackBar(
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
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text(s.couldNotClaimHearts),
                              ),
                            );
                          }
                        },
                        onError: (err) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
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

  void _showStreakModal(int currentStreak) async {
    final s = ref.read(appStringsProvider);
    await ref.read(streakProvider.notifier).reconcileStreak();
    if (!mounted) return;
    final streakInfo = ref.read(streakProvider);
    final todayStr = ref.read(streakProvider.notifier).getIstTodayString();
    final isDoneToday = streakInfo.isPracticedOn(todayStr);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final liveStreak = ref.watch(streakProvider);
          final liveFreezes = liveStreak.streakFreezes;
          final liveFull = liveFreezes >= 2;

          return SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 8),
                    Text(
                      s.streakDaysTitle(currentStreak),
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
                    // Streak Freeze Card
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
                          const Text('❄️', style: TextStyle(fontSize: 32)),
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
                                setModalState(() {});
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
                        Navigator.of(ctx).pop();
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
          );
        },
      ),
    );
  }



  void _showXpModal(UserModel userState) {
    final s = ref.read(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentTier = LeagueTier.fromXp(userState.totalXp);
    final nextTier = currentTier.nextTier;
    final progress = currentTier.progress(userState.totalXp);
    final xpNeeded = currentTier.xpNeededForNext(userState.totalXp);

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
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                // League Tier Card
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
                    Navigator.of(ctx).pop();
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
              const Text('✨', style: TextStyle(fontSize: 64)),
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
                const Text('🎁', style: TextStyle(fontSize: 64)),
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
                s.activeNodeDesc,
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.bodyFont,
                  color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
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
                child: Row(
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
              const SizedBox(height: 24),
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
                child: Row(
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
                    SizedBox(width: 8),
                    Icon(Icons.replay_rounded, size: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
        ),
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
    try {
      await Future.wait([
        ref.read(userStoreProvider.notifier).refreshProfile(),
        SyncService().pullProgress(),
      ]);
      ref.invalidate(skillTreeProvider);
      await ref.read(skillTreeProvider.future);
    } catch (e) {
      debugPrint('HomeScreen refresh error: $e');
    }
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
        onHeartsTap: () => _showHeartsModal(userState.heartCount),
        onGemsTap: () {
          PrashnixAudioService.playGemsReward();
          _showXpModal(userState);
        },
        onStreakTap: () {
          PrashnixAudioService.playStreakFlame();
          _showStreakModal(userState.streakCount);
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
            if (units.isEmpty) {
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

            final currentTier = LeagueTier.fromXp(userState.totalXp);
            int completedDrills = 0;
            int totalDrills = 0;
            for (final unit in units) {
              for (final node in unit.nodes) {
                final total = node.totalLessons > 0 ? node.totalLessons : 1;
                totalDrills += total;
                completedDrills += node.status == NodeStatus.completed
                    ? total
                    : node.completedLessons.clamp(0, total);
              }
            }

            int globalCheckpointIndex = 0;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              child: Column(
                children: [
                  PrashnixRankProgressCard(
                    tier: currentTier,
                    completedDrills: completedDrills,
                    totalDrills: totalDrills,
                    strings: s,
                    onTap: () {
                      PrashnixAudioService.playGemsReward();
                      _showXpModal(userState);
                    },
                  ),
                  const SizedBox(height: 8),
                  for (int u = 0; u < units.length; u++) ...[
                    ..._buildUnitSection(
                      context,
                      units[u],
                      s,
                      _parseHexColor(units[u].colorHex),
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
    final standardNodes = unit.nodes.where((n) => n.type != NodeType.milestone).toList();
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
