import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state/user_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../constants/app_constants.dart';
import '../../features/gamification/presentation/widgets/user_avatar.dart';

class TopBarHUD extends ConsumerWidget {
  const TopBarHUD({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userState = ref.watch(userStoreProvider);

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.paddingMedium,
            vertical: AppConstants.paddingSmall,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
          ),
          child: SafeArea(
            bottom: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Streak Pill
                _buildPill(
                  iconWidget: const Icon(Icons.local_fire_department_rounded, size: 18, color: AppColors.accentAmber),
                  text: userState.streakCount.toString(),
                  color: AppColors.accentAmber,
                ),
                
                // Heart Pill
                _buildPill(
                  iconWidget: const Icon(Icons.favorite_rounded, size: 18, color: AppColors.accentRed),
                  text: '${userState.heartCount}/5',
                  color: AppColors.accentRed,
                ),
    
                // Profile Avatar
                Container(
                  height: 40,
                  width: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primaryMint,
                      width: 2.5,
                    ),
                    color: AppColors.deepTealNavy,
                    image: userState.avatarId.isNotEmpty
                        ? DecorationImage(
                            image: AssetImage(UserAvatar.resolveAvatarPath(userState.avatarId)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: userState.avatarId.isEmpty
                      ? Center(
                          child: Text(
                            userState.username.isNotEmpty
                                ? userState.username[0].toUpperCase()
                                : 'G',
                            style: AppTypography.titleSemiBold.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPill({required Widget iconWidget, required String text, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          iconWidget,
          const SizedBox(width: 6),
          Text(
            text,
            style: AppTypography.bodyMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
