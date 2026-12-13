import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/core/config/supabase_config.dart';
import 'package:prashnix/core/l10n/app_strings.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/core/theme/app_colors.dart';
import 'package:prashnix/core/theme/app_typography.dart';
import 'package:prashnix/core/widgets/prashnix_3d_action_button.dart';
import 'package:prashnix/features/gamification/domain/models/league_tier.dart';
import 'package:prashnix/features/gamification/presentation/providers/streak_provider.dart';
import 'package:prashnix/features/gamification/presentation/widgets/user_avatar.dart';
import 'package:prashnix/features/profile/data/repositories/progress_repository.dart';
import 'package:prashnix/features/profile/domain/models/subject_stat_model.dart';
import 'package:prashnix/features/profile/presentation/providers/subject_analytics_provider.dart';
import 'package:prashnix/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:prashnix/features/skill_tree/presentation/components/prashnix_audio_service.dart';

/// Tactile Cadet Profile Sheet shown when tapping any cadet on the Leaderboard
/// or Community feed. Uses Prashnix flat-bevel card styling, vector icons, and
/// verified data (no fabricated percentages or emoji badge clutter).
class UserProfileBottomSheet extends ConsumerStatefulWidget {
  final String username;
  final String? userId;
  final String? avatarUrl;
  final String leagueTier;
  final String district;
  final int? streakDays;
  final int? totalXp;
  final int? weeklyXp;
  final int? accuracyPercentage;
  final int? rank;

  const UserProfileBottomSheet({
    super.key,
    required this.username,
    this.userId,
    this.avatarUrl,
    this.leagueTier = 'bronze',
    this.district = 'Maharashtra',
    this.streakDays,
    this.totalXp,
    this.weeklyXp,
    this.accuracyPercentage,
    this.rank,
  });

  /// Displays the Cadet Profile sheet from anywhere in the app.
  static void show(
    BuildContext context, {
    required String username,
    String? userId,
    String? avatarUrl,
    String leagueTier = 'bronze',
    String district = 'Maharashtra',
    int? streakDays,
    int? totalXp,
    int? weeklyXp,
    int? accuracyPercentage,
    int? rank,
  }) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        reverseDuration: const Duration(milliseconds: 180),
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (ctx) => UserProfileBottomSheet(
        username: username,
        userId: userId,
        avatarUrl: avatarUrl,
        leagueTier: leagueTier,
        district: district,
        streakDays: streakDays,
        totalXp: totalXp,
        weeklyXp: weeklyXp,
        accuracyPercentage: accuracyPercentage,
        rank: rank,
      ),
    );
  }

  @override
  ConsumerState<UserProfileBottomSheet> createState() => _UserProfileBottomSheetState();
}

class _UserProfileBottomSheetState extends ConsumerState<UserProfileBottomSheet> {
  final ProgressRepository _repo = ProgressRepository();

  bool _isLiked = false;
  bool _hasCheered = false;
  bool _isLiking = false;
  bool _isCheering = false;
  int _likeCount = 0;
  int _cheerCount = 0;

  String? _resolvedUserId;
  String? _resolvedAvatarUrl;
  String? _resolvedDistrict;
  int? _resolvedStreak;
  int? _resolvedXp;
  int? _resolvedWeeklyXp;

  @override
  void initState() {
    super.initState();
    _resolvedUserId = widget.userId;
    _resolvedAvatarUrl = widget.avatarUrl;
    _resolvedDistrict = widget.district.trim().isNotEmpty ? widget.district.trim() : 'Maharashtra';
    _resolvedStreak = widget.streakDays;
    _resolvedXp = widget.totalXp;
    _resolvedWeeklyXp = widget.weeklyXp;

    _loadPersistedInteractions();
    _fetchLiveProfileIfNeeded();
  }

  String get _storageKey {
    if (_resolvedUserId != null && _resolvedUserId!.isNotEmpty) {
      return _resolvedUserId!;
    }
    return widget.username.toLowerCase().trim();
  }

  bool _isUuid(String value) {
    final uuidRegExp = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return uuidRegExp.hasMatch(value);
  }

  Future<void> _loadPersistedInteractions() async {
    try {
      final key = _storageKey;
      final liked = await _repo.getLocalState('liked_$key');
      final cheered = await _repo.getLocalState('cheered_$key');

      if (mounted) {
        setState(() {
          _isLiked = liked == '1';
          _hasCheered = cheered == '1';
          if (_isLiked && _likeCount == 0) _likeCount = 1;
          if (_hasCheered && _cheerCount == 0) _cheerCount = 1;
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchLiveProfileIfNeeded() async {
    try {
      Map<String, dynamic>? data;
      const selectCols = 'id, avatar_id, district, streak_count, total_xp, weekly_xp, likes_count, cheers_count';
      if (_resolvedUserId != null && _isUuid(_resolvedUserId!)) {
        data = await SupabaseConfig.client
            .from('profiles')
            .select(selectCols)
            .eq('id', _resolvedUserId!)
            .maybeSingle();
      }

      if (data == null && widget.username.isNotEmpty) {
        data = await SupabaseConfig.client
            .from('profiles')
            .select(selectCols)
            .eq('username', widget.username)
            .maybeSingle();
      }

      if (data != null && mounted) {
        setState(() {
          if (data!['id'] != null && _resolvedUserId == null) {
            _resolvedUserId = data['id'].toString();
          }
          if (data['avatar_id'] != null && data['avatar_id'].toString().isNotEmpty) {
            _resolvedAvatarUrl = data['avatar_id'].toString();
          }
          if (data['district'] != null && data['district'].toString().trim().isNotEmpty) {
            _resolvedDistrict = data['district'].toString().trim();
          }
          if (data['streak_count'] != null) {
            _resolvedStreak = int.tryParse(data['streak_count'].toString()) ?? _resolvedStreak;
          }
          if (data['total_xp'] != null) {
            _resolvedXp = int.tryParse(data['total_xp'].toString()) ?? _resolvedXp;
          }
          if (data['weekly_xp'] != null) {
            _resolvedWeeklyXp = int.tryParse(data['weekly_xp'].toString()) ?? _resolvedWeeklyXp;
          }
          if (data['likes_count'] != null) {
            final dbLikes = int.tryParse(data['likes_count'].toString()) ?? 0;
            _likeCount = math.max(dbLikes, _isLiked ? 1 : 0);
          }
          if (data['cheers_count'] != null) {
            final dbCheers = int.tryParse(data['cheers_count'].toString()) ?? 0;
            _cheerCount = math.max(dbCheers, _hasCheered ? 1 : 0);
          }
        });
      }
    } catch (_) {
      // Offline / uninitialized Supabase fallback uses passed real metrics.
    }
  }

  Future<void> _handleToggleLike(bool isMe, AppStrings s) async {
    if (isMe || _isLiking) return;
    _isLiking = true;

    HapticFeedback.mediumImpact();
    PrashnixAudioService.playTap();

    final prevLiked = _isLiked;
    final newLiked = !_isLiked;

    setState(() {
      _isLiked = newLiked;
      _likeCount = math.max(0, _likeCount + (newLiked ? 1 : -1));
    });

    try {
      await _repo.saveLocalState('liked_$_storageKey', newLiked ? '1' : '0');

      if (_resolvedUserId != null && _isUuid(_resolvedUserId!)) {
        await SupabaseConfig.client.rpc(
          'increment_user_likes',
          params: {
            'target_user_id': _resolvedUserId!,
            'increment_val': newLiked ? 1 : -1,
          },
        );
      }
    } catch (e) {
      debugPrint('Like error: $e');
      if (mounted) {
        setState(() {
          _isLiked = prevLiked;
          _likeCount = math.max(0, _likeCount + (prevLiked ? 1 : -1));
        });
      }
    } finally {
      _isLiking = false;
    }

    if (mounted && newLiked) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.likedProfileSnack(widget.username)),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _handleSendCheers(bool isMe, AppStrings s) async {
    if (isMe) return;

    if (_hasCheered) {
      HapticFeedback.lightImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.alreadyCheeredSnack(widget.username)),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
      return;
    }

    if (_isCheering) return;
    _isCheering = true;

    HapticFeedback.heavyImpact();
    PrashnixAudioService.playGemsReward();

    setState(() {
      _hasCheered = true;
      _cheerCount += 1;
    });

    try {
      await _repo.saveLocalState('cheered_$_storageKey', '1');

      if (_resolvedUserId != null && _isUuid(_resolvedUserId!)) {
        await SupabaseConfig.client.rpc(
          'increment_user_cheers',
          params: {'target_user_id': _resolvedUserId!},
        );
      }
    } catch (e) {
      debugPrint('Cheer error: $e');
    } finally {
      _isCheering = false;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primaryGreenDark,
          content: Row(
            children: [
              const Icon(Icons.celebration_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.cheeredSuccessSnack(widget.username),
                  style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  LeagueTier _resolveLeagueTier(int xp) {
    if (widget.totalXp != null || _resolvedXp != null || xp > 0) {
      return LeagueTier.fromXp(xp);
    }
    final clean = widget.leagueTier.toLowerCase().replaceAll(' league', '').trim();
    return LeagueTier.tiers.firstWhere(
      (t) => t.name.toLowerCase().startsWith(clean),
      orElse: () => LeagueTier.tiers.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = ref.watch(appStringsProvider);
    final currentUser = ref.watch(userStoreProvider);

    String? authUserId;
    try {
      authUserId = SupabaseConfig.client.auth.currentUser?.id;
    } catch (_) {
      // Supabase uninitialized in isolated tests or offline launch
    }

    final isMe = (_resolvedUserId != null && authUserId != null && _resolvedUserId == authUserId) ||
        (widget.username.isNotEmpty &&
            currentUser.username.isNotEmpty &&
            widget.username.trim().toLowerCase() == currentUser.username.trim().toLowerCase());
    final localStreak = isMe ? ref.watch(streakProvider).currentStreak : 0;

    final isAdmin = widget.username.toLowerCase().contains('admin') || widget.username.contains('ॲडमिन');

    // Always prefer verified user/live state over guessing
    final displayXp = isMe
        ? math.max(_resolvedXp ?? 0, currentUser.totalXp)
        : (_resolvedXp ?? 0);
    final displayStreak = isMe
        ? math.max(_resolvedStreak ?? 0, math.max(currentUser.streakCount, localStreak))
        : (_resolvedStreak ?? 0);
    final displayWeeklyXp = isMe
        ? (_resolvedWeeklyXp ?? currentUser.weeklyXp)
        : _resolvedWeeklyXp;
    final displayDistrict = isMe && currentUser.selectedDistrict.isNotEmpty && currentUser.selectedDistrict != 'Beginner District'
        ? currentUser.selectedDistrict
        : (_resolvedDistrict ?? widget.district);
    final displayAvatar = isMe && currentUser.avatarId.isNotEmpty
        ? currentUser.avatarId
        : (_resolvedAvatarUrl ?? widget.avatarUrl);

    final tier = _resolveLeagueTier(displayXp);
    final analyticsState = isMe ? ref.watch(subjectAnalyticsProvider) : null;
    final realAccuracyPct = widget.accuracyPercentage ??
        ((isMe && analyticsState != null && analyticsState.summary.totalAttempts > 0)
            ? analyticsState.summary.overallAccuracyPct.round()
            : null);

    final bgColor = isDark ? AppColors.backgroundDark : Colors.white;
    final cardColor = isDark ? AppColors.surfaceDark : Colors.white;
    final stripColor = isDark ? AppColors.surfaceDark : AppColors.surfaceDimLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final mutedColor = isDark ? AppColors.textMutedDark : AppColors.textMutedLight;
    final bevelColor = isDark ? const Color(0xFF152026) : const Color(0xFFDCE1E7);

    final headerCaption = isMe
        ? s.yourCadetProfileHeading
        : (isAdmin ? s.officialAdminHeading : s.cadetProfileHeading);

    final String col3Value;
    final String col3Label;
    final IconData col3Icon;
    final Color col3Color;

    if (realAccuracyPct != null) {
      col3Value = '$realAccuracyPct%';
      col3Label = s.accuracyMetricLabel;
      col3Icon = Icons.track_changes_rounded;
      col3Color = AppColors.waterBlue;
    } else if (displayWeeklyXp != null) {
      col3Value = '$displayWeeklyXp XP';
      col3Label = s.weeklyXpLabel;
      col3Icon = Icons.trending_up_rounded;
      col3Color = AppColors.waterBlue;
    } else {
      col3Value = '$_likeCount';
      col3Label = s.likesMetricLabel;
      col3Icon = Icons.favorite_rounded;
      col3Color = AppColors.red;
    }

    final milestones = _buildEarnedMilestones(
      s: s,
      xp: displayXp,
      streak: displayStreak,
      tier: tier,
      rank: widget.rank,
    );

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.86,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Top header row: simple uppercase label + accessible close button
                Row(
                  children: [
                    if (isAdmin) ...[
                      const Icon(Icons.verified_rounded, color: Color(0xFF3B82F6), size: 15),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        headerCaption,
                        style: AppTypography.labelSmall.copyWith(
                          color: isMe
                              ? (isDark ? AppColors.primaryGreen : AppColors.primaryGreenDark)
                              : (isAdmin ? const Color(0xFF3B82F6) : mutedColor),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: s.closeCaps,
                        icon: Icon(Icons.close_rounded, color: mutedColor, size: 22),
                      ),
                    ),
                  ],
                ),

                // Avatar (flat crisp ring, zero blur halo or corner stamp)
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isAdmin ? const Color(0xFF3B82F6) : tier.primaryColor,
                        width: 2.5,
                      ),
                    ),
                    child: UserAvatar(
                      avatarId: displayAvatar,
                      username: widget.username,
                      size: 76,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Cadet Name & Grounded Subtitle
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        widget.username,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineLarge.copyWith(
                          color: textColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (isAdmin) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified_rounded, color: Color(0xFF3B82F6), size: 20),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isAdmin ? Icons.shield_outlined : Icons.place_outlined,
                      size: 14,
                      color: mutedColor,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        isAdmin ? s.officialAdminSubtitle : s.cadetSubtitle(displayDistrict),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMedium.copyWith(color: mutedColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Unified 3-column metrics strip (matches ProfileScreen / LeagueScreen)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  decoration: BoxDecoration(
                    color: stripColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor, width: 1.5),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        _MetricColumn(
                          icon: Icons.local_fire_department_rounded,
                          iconColor: AppColors.stepOrange,
                          value: s.daysStreakValue(displayStreak),
                          label: s.dayStreakTitle,
                          textColor: textColor,
                          mutedColor: mutedColor,
                        ),
                        VerticalDivider(width: 1, thickness: 1, color: borderColor),
                        _MetricColumn(
                          icon: Icons.bolt_rounded,
                          iconColor: AppColors.primaryGreen,
                          value: '$displayXp XP',
                          label: s.totalXpLabel,
                          textColor: textColor,
                          mutedColor: mutedColor,
                        ),
                        VerticalDivider(width: 1, thickness: 1, color: borderColor),
                        _MetricColumn(
                          icon: col3Icon,
                          iconColor: col3Color,
                          value: col3Value,
                          label: col3Label,
                          textColor: textColor,
                          mutedColor: mutedColor,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // League Standing Card (solid flat card + tactile bottom bevel + real XP progress)
                _buildCardContainer(
                  cardColor: cardColor,
                  borderColor: borderColor,
                  bevelColor: bevelColor,
                  child: Row(
                    children: [
                      Image.asset(
                        tier.badgeAsset,
                        width: 44,
                        height: 44,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(tier.icon, color: tier.primaryColor, size: 36),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 2,
                              children: [
                                Text(
                                  tier.localizedName(s.isMarathi),
                                  style: AppTypography.headlineSmall.copyWith(
                                    color: textColor,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  widget.rank != null
                                      ? '${s.districtRankTag(widget.rank!)} · ${s.tierOfTotalLabel(tier.tierLevel, 6)}'
                                      : s.tierOfTotalLabel(tier.tierLevel, 6),
                                  style: AppTypography.labelSmall.copyWith(
                                    color: mutedColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tier.nextTier != null
                                  ? s.xpToNextLeague(
                                      tier.xpNeededForNext(displayXp),
                                      tier.nextTier!.localizedName(s.isMarathi),
                                    )
                                  : s.topTierReached,
                              style: AppTypography.bodySmall.copyWith(color: mutedColor),
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: tier.progress(displayXp),
                                minHeight: 6,
                                backgroundColor: borderColor,
                                valueColor: AlwaysStoppedAnimation<Color>(tier.primaryColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Real Subject Performance (Self only, backed by SQLite analytics)
                if (isMe && analyticsState != null) ...[
                  const SizedBox(height: 20),
                  Text(
                    s.subjectAccuracyHeading,
                    style: AppTypography.headlineSmall.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildCardContainer(
                    cardColor: cardColor,
                    borderColor: borderColor,
                    bevelColor: bevelColor,
                    child: _buildRealSubjectContent(
                      s: s,
                      analyticsState: analyticsState,
                      textColor: textColor,
                      mutedColor: mutedColor,
                      borderColor: borderColor,
                    ),
                  ),
                ] else if (milestones.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    s.milestonesHeading,
                    style: AppTypography.headlineSmall.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: milestones,
                  ),
                ],

                const SizedBox(height: 24),

                // Action Bar (strictly no DM/chat controls)
                if (isMe)
                  Prashnix3DActionButton(
                    icon: Icons.edit_rounded,
                    text: s.editProfileCta,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        CupertinoPageRoute(builder: (context) => const EditProfileScreen()),
                      );
                    },
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: _LikeActionButton(
                          isLiked: _isLiked,
                          count: _likeCount,
                          isDark: isDark,
                          textColor: textColor,
                          mutedColor: mutedColor,
                          borderColor: borderColor,
                          onTap: () => _handleToggleLike(isMe, s),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: Prashnix3DActionButton(
                          icon: _hasCheered ? Icons.check_circle_rounded : Icons.celebration_rounded,
                          text: _hasCheered ? s.cheeredCta(_cheerCount) : s.sendCheersCta(_cheerCount),
                          onTap: () => _handleSendCheers(isMe, s),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardContainer({
    required Color cardColor,
    required Color borderColor,
    required Color bevelColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: bevelColor,
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildRealSubjectContent({
    required AppStrings s,
    required SubjectAnalyticsState analyticsState,
    required Color textColor,
    required Color mutedColor,
    required Color borderColor,
  }) {
    if (analyticsState.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primaryGreen),
          ),
        ),
      );
    }

    // Merge rows that normalize to the same localized subject title
    final Map<String, SubjectStatModel> merged = {};
    for (final item in analyticsState.summary.subjectStats) {
      final label = s.localizeSubject(item.formattedSubjectName);
      final existing = merged[label];
      if (existing == null) {
        merged[label] = SubjectStatModel(
          rawSubjectTag: item.rawSubjectTag,
          formattedSubjectName: label,
          totalAttempts: item.totalAttempts,
          correctCount: item.correctCount,
          incorrectCount: item.incorrectCount,
          accuracyPct: item.totalAttempts > 0 ? (item.correctCount / item.totalAttempts) * 100.0 : 0.0,
          masteryLevel: item.masteryLevel,
        );
      } else {
        final combinedTotal = existing.totalAttempts + item.totalAttempts;
        final combinedCorrect = existing.correctCount + item.correctCount;
        final combinedIncorrect = existing.incorrectCount + item.incorrectCount;
        final combinedPct = combinedTotal > 0 ? (combinedCorrect / combinedTotal) * 100.0 : 0.0;
        merged[label] = SubjectStatModel(
          rawSubjectTag: existing.rawSubjectTag,
          formattedSubjectName: label,
          totalAttempts: combinedTotal,
          correctCount: combinedCorrect,
          incorrectCount: combinedIncorrect,
          accuracyPct: combinedPct,
          masteryLevel: SubjectStatModel.calculateMastery(combinedTotal, combinedPct),
        );
      }
    }

    final stats = merged.values.toList()
      ..sort((a, b) => b.totalAttempts.compareTo(a.totalAttempts));

    if (stats.isEmpty) {
      return Row(
        children: [
          Icon(Icons.insights_rounded, size: 20, color: mutedColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              s.noSubjectDataYet,
              style: AppTypography.bodySmall.copyWith(color: mutedColor),
            ),
          ),
        ],
      );
    }

    final topStats = stats.take(4).toList();
    return Column(
      children: [
        for (int i = 0; i < topStats.length; i++) ...[
          if (i > 0) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, color: borderColor)),
          _RealSubjectRow(
            stat: topStats[i],
            s: s,
            textColor: textColor,
            mutedColor: mutedColor,
            borderColor: borderColor,
          ),
        ],
      ],
    );
  }

  List<Widget> _buildEarnedMilestones({
    required AppStrings s,
    required int xp,
    required int streak,
    required LeagueTier tier,
    required int? rank,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chipBg = isDark ? AppColors.surfaceDark : AppColors.surfaceDimLight;
    final chipBorder = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    final List<Widget> chips = [];
    if (rank != null && rank <= 3) {
      chips.add(_MilestoneChip(
        icon: Icons.workspace_premium_rounded,
        color: AppColors.canaryYellowShadow,
        label: s.districtRankTag(rank),
        bg: chipBg,
        border: chipBorder,
        textColor: textColor,
      ));
    }
    if (xp >= 25000) {
      chips.add(_MilestoneChip(
        icon: Icons.bolt_rounded,
        color: tier.primaryColor,
        label: '25K+ XP',
        bg: chipBg,
        border: chipBorder,
        textColor: textColor,
      ));
    } else if (xp >= 5000) {
      chips.add(_MilestoneChip(
        icon: Icons.bolt_rounded,
        color: AppColors.primaryGreenDark,
        label: '5K+ XP',
        bg: chipBg,
        border: chipBorder,
        textColor: textColor,
      ));
    } else if (xp >= 1000) {
      chips.add(_MilestoneChip(
        icon: Icons.bolt_rounded,
        color: AppColors.primaryGreenDark,
        label: '1K+ XP',
        bg: chipBg,
        border: chipBorder,
        textColor: textColor,
      ));
    }
    if (streak >= 30) {
      chips.add(_MilestoneChip(
        icon: Icons.local_fire_department_rounded,
        color: AppColors.stepOrange,
        label: s.milestoneStreakTag(30),
        bg: chipBg,
        border: chipBorder,
        textColor: textColor,
      ));
    } else if (streak >= 7) {
      chips.add(_MilestoneChip(
        icon: Icons.local_fire_department_rounded,
        color: AppColors.stepOrange,
        label: s.milestoneStreakTag(7),
        bg: chipBg,
        border: chipBorder,
        textColor: textColor,
      ));
    }
    if (tier.tierLevel >= 5) {
      chips.add(_MilestoneChip(
        icon: tier.icon,
        color: tier.primaryColor,
        label: s.milestoneTopDivision,
        bg: chipBg,
        border: chipBorder,
        textColor: textColor,
      ));
    }
    return chips;
  }
}

class _MetricColumn extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final Color textColor;
  final Color mutedColor;

  const _MetricColumn({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    required this.textColor,
    required this.mutedColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: iconColor, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    value,
                    style: AppTypography.headlineSmall.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(color: mutedColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _RealSubjectRow extends StatelessWidget {
  final SubjectStatModel stat;
  final AppStrings s;
  final Color textColor;
  final Color mutedColor;
  final Color borderColor;

  const _RealSubjectRow({
    required this.stat,
    required this.s,
    required this.textColor,
    required this.mutedColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final pct = stat.accuracyPct.clamp(0.0, 100.0);
    final barColor = pct >= 80
        ? AppColors.primaryGreen
        : (pct >= 60 ? AppColors.stepOrange : AppColors.red);
    final localizedName = s.localizeSubject(stat.formattedSubjectName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                localizedName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelLarge.copyWith(color: textColor, fontSize: 14),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${pct.round()}%',
              style: AppTypography.labelLarge.copyWith(
                color: barColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          s.subjectScoreRatio(stat.correctCount, stat.totalAttempts),
          style: AppTypography.labelSmall.copyWith(color: mutedColor),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: pct / 100.0,
            minHeight: 5,
            backgroundColor: borderColor,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}

class _MilestoneChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final Color bg;
  final Color border;
  final Color textColor;

  const _MilestoneChip({
    required this.icon,
    required this.color,
    required this.label,
    required this.bg,
    required this.border,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LikeActionButton extends StatefulWidget {
  final bool isLiked;
  final int count;
  final bool isDark;
  final Color textColor;
  final Color mutedColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _LikeActionButton({
    required this.isLiked,
    required this.count,
    required this.isDark,
    required this.textColor,
    required this.mutedColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  State<_LikeActionButton> createState() => _LikeActionButtonState();
}

class _LikeActionButtonState extends State<_LikeActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final activeColor = AppColors.red;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: widget.isLiked
                ? activeColor.withValues(alpha: 0.12)
                : (widget.isDark ? AppColors.surfaceDark : AppColors.surfaceDimLight),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: widget.isLiked ? activeColor : widget.borderColor,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                color: widget.isLiked ? activeColor : widget.mutedColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                '${widget.count}',
                style: AppTypography.labelLarge.copyWith(
                  color: widget.isLiked ? activeColor : widget.textColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
