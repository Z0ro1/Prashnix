import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/state/app_refresh_helper.dart';
import '../../../../core/state/user_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/ad_service.dart';
import '../widgets/heart_regen_timer_widget.dart';
import '../providers/heart_economy_provider.dart';
import '../../../../core/l10n/app_strings.dart';

class HeartDetailsScreen extends ConsumerStatefulWidget {
  const HeartDetailsScreen({super.key});

  @override
  ConsumerState<HeartDetailsScreen> createState() => _HeartDetailsScreenState();
}

class _HeartDetailsScreenState extends ConsumerState<HeartDetailsScreen> {
  int _adsWatchedToday = 0;
  bool _isLoadingAd = false;
  
  @override
  void initState() {
    super.initState();
    _loadAdCount();
    AdMobService().preLoadAds();
  }

  Future<void> _loadAdCount() async {
    await refreshAllAppData(ref);
    final count = await ref.read(heartEconomyProvider.notifier).getDailyHeartAdCount();
    if (mounted) {
      setState(() {
        _adsWatchedToday = count;
      });
    }
  }

  Color _getHeartColor(int hearts) {
    if (hearts >= 5) return AppColors.bpmRed; // Full
    if (hearts >= 2) return AppColors.foxOrange; // Ready for lesson
    return Colors.grey; // Insufficient (< 2)
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(userStoreProvider);
    final hearts = state.heartCount;
    final heartColor = _getHeartColor(hearts);
    
    final s = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final mutedColor = isDark ? AppColors.textMutedDark : AppColors.textMutedLight;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(s.heartsYourTitle, style: AppTypography.headlineSmall.copyWith(color: textColor)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        actions: [
          IconButton(
            tooltip: s.refreshStatsTooltip,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              HapticFeedback.selectionClick();
              _loadAdCount();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          HapticFeedback.mediumImpact();
          await _loadAdCount();
        },
        color: AppColors.bpmRed,
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        displacement: 40,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Heart Regen Timer
              const HeartRegenTimerWidget(),
              const SizedBox(height: 40),

              // Big Heart Animation
              Icon(
                Icons.favorite,
                size: 120,
                color: heartColor,
              ).animate(onPlay: (controller) => controller.repeat(reverse: true))
               .scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1), duration: 800.ms, curve: Curves.easeInOut),
              
              const SizedBox(height: 20),

              // Heart Count
              Text(
                '$hearts',
                style: AppTypography.displayHero.copyWith(
                  color: heartColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 80,
                ),
              ),
              
              Text(
                s.availableHearts,
                style: AppTypography.headlineMedium.copyWith(color: mutedColor),
              ),

              const SizedBox(height: 40),

              // Ad Button
              if (hearts < 5) ...[
                if (_adsWatchedToday >= 4)
                  Text(
                    s.dailyLimitFourAds,
                    style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
                  )
                else ...[
                  Text(
                    s.adsWatchedTodayOfMax(_adsWatchedToday, 4),
                    style: AppTypography.bodySmall.copyWith(color: mutedColor),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _isLoadingAd ? null : () => _watchAdForHearts(hearts),
                      icon: _isLoadingAd 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                        : const Icon(Icons.ondemand_video),
                      label: Text(
                        s.watchAdHeartDetails,
                        style: AppTypography.headlineMedium.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.waterBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                    ),
                  ),
                ]
              ] else
                Text(
                  s.heartsFullPlay,
                  style: AppTypography.headlineMedium.copyWith(color: AppColors.primaryGreenDark, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),

              const SizedBox(height: 40),

              // Rules and Tips Section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.tipsAndRules,
                      style: AppTypography.headlineLarge.copyWith(color: textColor, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    for (int i = 0; i < s.heartRules.length; i++)
                      _buildRule(
                        const [
                          Icons.play_arrow,
                          Icons.verified,
                          Icons.timer,
                          Icons.battery_charging_full,
                          Icons.local_fire_department,
                          Icons.ondemand_video,
                          Icons.block,
                          Icons.calendar_today,
                        ][i],
                        s.heartRules[i],
                        textColor,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildRule(IconData icon, String text, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.waterBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyMedium.copyWith(color: textColor),
            ),
          ),
        ],
      ),
    );
  }

  void _watchAdForHearts(int currentHearts) {
    final s = ref.read(appStringsProvider);
    if (_adsWatchedToday >= HeartEconomy.maxDailyHeartAds) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.dailyAdLimitSnack)),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoadingAd = true);
    
    AdMobService().showRewardedAd(
      type: AdRewardType.heartRefill,
      currentHearts: currentHearts,
      onAdClosed: () {
        if (mounted) {
          setState(() => _isLoadingAd = false);
        }
      },
      onEarnedReward: () async {
        final success = await ref.read(heartEconomyProvider.notifier).rewardAdWatched();
        if (!mounted) return;
        setState(() => _isLoadingAd = false);
        await _loadAdCount();
        
        if (success) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(s.heartsClaimedSnack(ref.read(userStoreProvider).heartCount)),
              backgroundColor: AppColors.success,
            ),
          );
        } else {
          messenger.showSnackBar(
            SnackBar(content: Text(s.couldNotClaimHearts)),
          );
        }
      },
      onError: (error) {
        if (!mounted) return;
        setState(() => _isLoadingAd = false);
        messenger.showSnackBar(
          SnackBar(content: Text(error), backgroundColor: AppColors.error),
        );
      }
    );
  }
}
