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
  final String? leadingTitle;
  final String? leadingSubtitle;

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
    this.leadingTitle,
    this.leadingSubtitle,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  Widget _buildBrandBadge(bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: PrashnixColors.green,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                color: PrashnixColors.greenDarkBevel,
                offset: Offset(0, 2.5),
                blurRadius: 0,
              ),
            ],
          ),
          child: const Icon(
            Icons.shield_rounded,
            color: Colors.white,
            size: 18,
          ),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                leadingTitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.displayFont,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                ),
              ),
              if (leadingSubtitle != null && leadingSubtitle!.trim().isNotEmpty)
                Text(
                  leadingSubtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.bodyFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                    color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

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
                fontFamily: PrashnixTextStyles.displayFont,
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

  Widget _buildStatPill({
    required Widget icon,
    required String value,
    required Color accentColor,
    required Color lightBg,
    required TextStyle textStyle,
    required bool isDark,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap?.call();
      },
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isDark ? accentColor.withValues(alpha: 0.14) : lightBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: accentColor.withValues(alpha: isDark ? 0.32 : 0.35),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 5),
            Text(
              value,
              style: textStyle,
              maxLines: 1,
              softWrap: false,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildStatItems(bool isDark) {
    return [
      // 1. Streak Flame Stat
      _buildStatPill(
        icon: const Icon(
          Icons.local_fire_department_rounded,
          size: 18,
          color: PrashnixColors.orange,
        ),
        value: '$streakDays',
        accentColor: PrashnixColors.orange,
        lightBg: PrashnixColors.orangeLight.withValues(alpha: 0.55),
        textStyle: PrashnixTextStyles.statStreak,
        isDark: isDark,
        onTap: onStreakTap ?? () => PrashnixAudioService.playStreakFlame(),
      ),

      // 2. XP Energy Lightning Stat
      _buildStatPill(
        icon: const XpLightningIcon(size: 16),
        value: '$gems',
        accentColor: const Color(0xFFF59E0B),
        lightBg: PrashnixColors.greenLight.withValues(alpha: 0.55),
        textStyle: PrashnixTextStyles.statGems.copyWith(
          color: PrashnixColors.greenDarkBevel,
        ),
        isDark: isDark,
        onTap: onGemsTap ?? () => PrashnixAudioService.playGemsReward(),
      ),

      // 3. Heart Stat
      _buildStatPill(
        icon: const Icon(
          Icons.favorite_rounded,
          size: 17,
          color: PrashnixColors.red,
        ),
        value: '$hearts',
        accentColor: PrashnixColors.red,
        lightBg: PrashnixColors.redLight.withValues(alpha: 0.65),
        textStyle: PrashnixTextStyles.statHearts,
        isDark: isDark,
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
    final showBrand = !showFlag && leadingTitle != null && leadingTitle!.trim().isNotEmpty;

    final statItems = _buildStatItems(isDark);
    final statsRow = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            statItems[0],
            const SizedBox(width: 8),
            statItems[1],
            const SizedBox(width: 8),
            statItems[2],
          ],
        ),
      ),
    );

    return Container(
      color: barBg,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: barBg,
            border: Border(
              bottom: BorderSide(color: borderCol, width: 1.0),
            ),
          ),
          child: Row(
            mainAxisAlignment: (showFlag || showBrand)
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.end,
            children: [
              if (showFlag) ...[
                _buildFlagPill(context, isDark),
                const SizedBox(width: 10),
              ] else if (showBrand) ...[
                Flexible(child: _buildBrandBadge(isDark)),
                const SizedBox(width: 10),
              ],

              statsRow,
            ],
          ),
        ),
      ),
    );
  }
}
