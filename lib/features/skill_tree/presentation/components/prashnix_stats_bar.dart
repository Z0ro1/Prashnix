import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/xp_lightning_icon.dart';
import '../theme/prashnix_colors.dart';
import '../theme/prashnix_text_styles.dart';
import 'prashnix_audio_service.dart';

class PrashnixStatsBar extends StatelessWidget implements PreferredSizeWidget {
  final int streakDays;
  final int gems;
  final int hearts;
  final VoidCallback? onCommunityTap;
  final VoidCallback? onStreakTap;
  final VoidCallback? onGemsTap;
  final VoidCallback? onHeartsTap;
  final String? languageFlag;
  final VoidCallback? onFlagTap;

  const PrashnixStatsBar({
    super.key,
    this.streakDays = 0,
    this.gems = 0,
    this.hearts = 5,
    this.onCommunityTap,
    this.onStreakTap,
    this.onGemsTap,
    this.onHeartsTap,
    this.languageFlag,
    this.onFlagTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  Widget _buildFlagPill(BuildContext context, bool isDark) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        PrashnixAudioService.playTap();
        onFlagTap?.call();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDimDark : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? AppColors.borderDark : PrashnixColors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              languageFlag ?? '📍 Pune',
              style: TextStyle(
                fontFamily: PrashnixTextStyles.dinNext,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down_rounded,
              color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required Widget icon,
    required String value,
    required TextStyle textStyle,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap?.call();
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 8),
            Text(value, style: textStyle),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildStatItems() {
    return [
      // 1. Streak Flame Stat (🔥)
      _buildStatItem(
        icon: const Icon(
          Icons.local_fire_department_rounded,
          size: 20,
          color: PrashnixColors.orange,
        ),
        value: '$streakDays',
        textStyle: PrashnixTextStyles.statStreak,
        onTap: onStreakTap ?? () => PrashnixAudioService.playStreakFlame(),
      ),

      // 2. XP Energy Lightning Stat (⚡)
      _buildStatItem(
        icon: const XpLightningIcon(size: 18),
        value: '$gems',
        textStyle: PrashnixTextStyles.statGems.copyWith(
          color: const Color(0xFFF59E0B),
        ),
        onTap: onGemsTap ?? () => PrashnixAudioService.playGemsReward(),
      ),

      // 3. Heart Stat (❤️)
      _buildStatItem(
        icon: const Icon(
          Icons.favorite_rounded,
          size: 19,
          color: PrashnixColors.red,
        ),
        value: '$hearts',
        textStyle: PrashnixTextStyles.statHearts,
        onTap: onHeartsTap ?? () => PrashnixAudioService.playTap(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF131F24) : Colors.white;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.08);
    final showFlag = languageFlag != null && onFlagTap != null;

    return Container(
      color: barBg,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: barBg,
            border: Border(
              bottom: BorderSide(color: borderCol, width: 1.0),
            ),
          ),
          child: showFlag
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Left: Target District / Course Flag Pill
                    _buildFlagPill(context, isDark),

                    // Right: Stats Row (Streaks, XP, Hearts)
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildStatItems()[0],
                            const SizedBox(width: 14),
                            _buildStatItems()[1],
                            const SizedBox(width: 14),
                            _buildStatItems()[2],
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: _buildStatItems(),
                ),
        ),
      ),
    );
  }
}
