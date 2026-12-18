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
  Size get preferredSize => const Size.fromHeight(58);

  Widget _buildBrandBadge(bool isDark) {
    final titleColor = isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary;
    final subColor = isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      leadingTitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: PrashnixTextStyles.displayFont,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                        height: 1.0,
                        color: titleColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(bottom: 3),
                    decoration: const BoxDecoration(
                      color: PrashnixColors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              if (leadingSubtitle != null && leadingSubtitle!.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.place_rounded,
                      size: 11.5,
                      color: PrashnixColors.greenDarkBevel,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        leadingSubtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.bodyFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                          color: subColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFlagPill(BuildContext context, bool isDark) {
    final rawLabel = (languageFlag ?? 'Pune').replaceFirst('📍', '').trim();
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        PrashnixAudioService.playTap();
        onFlagTap?.call();
      },
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.place_rounded, size: 15, color: PrashnixColors.greenDarkBevel),
            const SizedBox(width: 4),
            Text(
              rawLabel,
              style: TextStyle(
                fontFamily: PrashnixTextStyles.displayFont,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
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
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 4),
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
    final numColor = isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary;
    final numStyle = TextStyle(
      fontFamily: PrashnixTextStyles.displayFont,
      fontSize: 15,
      fontWeight: FontWeight.w800,
      color: numColor,
    );

    return [
      // 1. Streak Flame Stat
      _buildStatItem(
        icon: const Icon(
          Icons.local_fire_department_rounded,
          size: 20,
          color: PrashnixColors.orange,
        ),
        value: '$streakDays',
        textStyle: numStyle,
        onTap: onStreakTap ?? () => PrashnixAudioService.playStreakFlame(),
      ),

      // 2. XP Energy Lightning Stat
      _buildStatItem(
        icon: const XpLightningIcon(size: 18),
        value: '$gems',
        textStyle: numStyle,
        onTap: onGemsTap ?? () => PrashnixAudioService.playGemsReward(),
      ),

      // 3. Heart Stat
      _buildStatItem(
        icon: const Icon(
          Icons.favorite_rounded,
          size: 19,
          color: PrashnixColors.red,
        ),
        value: '$hearts',
        textStyle: numStyle,
        onTap: onHeartsTap ?? () => PrashnixAudioService.playTap(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF131F24) : Colors.white;
    final borderCol = isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06);
    final dividerCol = isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.09);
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
            Container(width: 1, height: 15, color: dividerCol, margin: const EdgeInsets.symmetric(horizontal: 3)),
            statItems[1],
            Container(width: 1, height: 15, color: dividerCol, margin: const EdgeInsets.symmetric(horizontal: 3)),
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
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 16),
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
