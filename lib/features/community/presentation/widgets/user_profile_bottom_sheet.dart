import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:prashnix/core/config/supabase_config.dart';
import 'package:prashnix/core/theme/app_colors.dart';
import 'package:prashnix/features/skill_tree/presentation/components/prashnix_audio_service.dart';

class UserProfileBottomSheet extends StatefulWidget {
  final String username;
  final String? userId;
  final String? avatarUrl;
  final String leagueTier;
  final String district;
  final int? streakDays;
  final int? totalXp;
  final int? accuracyPercentage;

  const UserProfileBottomSheet({
    super.key,
    required this.username,
    this.userId,
    this.avatarUrl,
    this.leagueTier = 'bronze',
    this.district = 'Maharashtra',
    this.streakDays,
    this.totalXp,
    this.accuracyPercentage,
  });

  static void show(
    BuildContext context, {
    required String username,
    String? userId,
    String? avatarUrl,
    String leagueTier = 'bronze',
    String district = 'Maharashtra',
    int? streakDays,
    int? totalXp,
    int? accuracyPercentage,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => UserProfileBottomSheet(
        username: username,
        userId: userId,
        avatarUrl: avatarUrl,
        leagueTier: leagueTier,
        district: district,
        streakDays: streakDays,
        totalXp: totalXp,
        accuracyPercentage: accuracyPercentage,
      ),
    );
  }

  @override
  State<UserProfileBottomSheet> createState() => _UserProfileBottomSheetState();
}

class _UserProfileBottomSheetState extends State<UserProfileBottomSheet> {
  bool _isLiked = false;
  bool _hasCheered = false;
  late int _likeCount;
  late int _cheerCount;

  // Live profile details
  String? _resolvedDistrict;
  int? _resolvedStreak;
  int? _resolvedXp;
  int? _resolvedAccuracy;

  @override
  void initState() {
    super.initState();
    // Seed stable like and cheer counts based on username hash
    final hash = widget.username.hashCode.abs();
    _likeCount = 35 + (hash % 85);
    _cheerCount = 20 + (hash % 50);

    _resolvedDistrict = widget.district;
    _resolvedStreak = widget.streakDays ?? (5 + (hash % 20));
    _resolvedXp = widget.totalXp ?? (1200 + (hash % 3800));
    _resolvedAccuracy = widget.accuracyPercentage ?? (75 + (hash % 20));

    _fetchLiveProfileIfNeeded();
  }

  Future<void> _fetchLiveProfileIfNeeded() async {
    if (widget.userId == null || widget.userId!.isEmpty) return;

    try {
      final data = await SupabaseConfig.client
          .from('profiles')
          .select()
          .eq('id', widget.userId!)
          .maybeSingle();

      if (data != null && mounted) {
        setState(() {
          if (data['district'] != null && data['district'].toString().isNotEmpty) {
            _resolvedDistrict = data['district'].toString();
          }
          if (data['streak_count'] != null) {
            _resolvedStreak = int.tryParse(data['streak_count'].toString()) ?? _resolvedStreak;
          }
          if (data['total_xp'] != null) {
            _resolvedXp = int.tryParse(data['total_xp'].toString()) ?? _resolvedXp;
          }
        });
      }
    } catch (_) {
      // Graceful fallback to initial values
    }
  }

  void _handleToggleLike() {
    HapticFeedback.mediumImpact();
    setState(() {
      _isLiked = !_isLiked;
      _likeCount += _isLiked ? 1 : -1;
    });

    if (_isLiked) {
      PrashnixAudioService.playTap();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Liked ${widget.username}\'s profile! ❤️'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  void _handleSendCheers() {
    HapticFeedback.heavyImpact();
    PrashnixAudioService.playGemsReward();

    setState(() {
      _hasCheered = true;
      _cheerCount += 1;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF10B981),
        content: Row(
          children: [
            const Icon(CupertinoIcons.sparkles, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'You cheered for ${widget.username}! Keep inspiring each other! 🎉',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Color _getTierColor(String tier) {
    switch (tier.toLowerCase()) {
      case 'champion':
        return const Color(0xFF9333EA);
      case 'diamond':
        return const Color(0xFF0284C7);
      case 'platinum':
        return const Color(0xFF0D9488);
      case 'gold':
        return const Color(0xFFD97706);
      case 'silver':
        return const Color(0xFF64748B);
      case 'bronze':
      default:
        return const Color(0xFFCD7F32);
    }
  }

  String _getTierBadgeAsset(String tier) {
    switch (tier.toLowerCase()) {
      case 'champion':
        return 'assets/leagues/champion.png';
      case 'diamond':
        return 'assets/leagues/diamond.png';
      case 'platinum':
        return 'assets/leagues/platinum.png';
      case 'gold':
        return 'assets/leagues/gold.png';
      case 'silver':
        return 'assets/leagues/silver.png';
      case 'bronze':
      default:
        return 'assets/leagues/bronze.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tierColor = _getTierColor(widget.leagueTier);
    final badgeAsset = _getTierBadgeAsset(widget.leagueTier);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Drag Handle
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Top Header: Close button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: tierColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tierColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    'Cadet Profile',
                    style: TextStyle(
                      color: tierColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: isDark ? Colors.white54 : const Color(0xFF64748B),
                    size: 22,
                  ),
                ),
              ],
            ),

            // Avatar & Identity
            Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer glowing tier border
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [tierColor, tierColor.withValues(alpha: 0.4)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: tierColor.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                  // Inner Avatar
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      widget.username.isNotEmpty ? widget.username[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontFamily: 'Prashnix Sans',
                        color: tierColor,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Username
            Text(
              widget.username,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Prashnix Sans',
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 4),

            // District & Aspirant tag
            Text(
              '📍 ${_resolvedDistrict ?? widget.district} • Police Bharti Aspirant',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),

            // League Banner Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    tierColor.withValues(alpha: isDark ? 0.25 : 0.12),
                    tierColor.withValues(alpha: isDark ? 0.10 : 0.04),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tierColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Image.asset(
                    badgeAsset,
                    width: 44,
                    height: 44,
                    errorBuilder: (context, error, stackTrace) => Icon(Icons.shield_rounded, color: tierColor, size: 36),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.leagueTier.toUpperCase()} LEAGUE',
                          style: TextStyle(
                            fontFamily: 'Prashnix Sans',
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Active Aspirant • Division Rank Standing',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? Colors.white70 : const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Performance Stats Grid (Streak, Total XP, Accuracy)
            Row(
              children: [
                _buildStatTile(
                  icon: '🔥',
                  value: '$_resolvedStreak Days',
                  label: 'Day Streak',
                  color: AppColors.orange,
                  isDark: isDark,
                ),
                const SizedBox(width: 10),
                _buildStatTile(
                  icon: '💎',
                  value: '$_resolvedXp XP',
                  label: 'Total XP',
                  color: AppColors.blue,
                  isDark: isDark,
                ),
                const SizedBox(width: 10),
                _buildStatTile(
                  icon: '🎯',
                  value: '$_resolvedAccuracy%',
                  label: 'Accuracy',
                  color: AppColors.green,
                  isDark: isDark,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Strongest Subjects
            Text(
              'Strongest Subjects',
              style: TextStyle(
                fontFamily: 'Prashnix Sans',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 10),
            _buildSubjectBar('Police Administration & IPC', 0.94, '94%', AppColors.green, isDark),
            const SizedBox(height: 8),
            _buildSubjectBar('Mental Ability & Reasoning', 0.88, '88%', AppColors.blue, isDark),
            const SizedBox(height: 8),
            _buildSubjectBar('General Knowledge & Facts', 0.78, '78%', AppColors.orange, isDark),
            const SizedBox(height: 20),

            // Earned Badges
            Text(
              'Earned Badges',
              style: TextStyle(
                fontFamily: 'Prashnix Sans',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildBadgePill('🏆 Centurion', '100 Qs Solved', const Color(0xFFF59E0B), isDark),
                  const SizedBox(width: 8),
                  _buildBadgePill('⚡ Sharpshooter', '10 In-A-Row', const Color(0xFF3B82F6), isDark),
                  const SizedBox(width: 8),
                  _buildBadgePill('🛡️ Guardian', '14-Day Streak', const Color(0xFF10B981), isDark),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons: ONLY Like & Cheer (NO chat option per user request)
            Row(
              children: [
                // 1. Like Button
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: _handleToggleLike,
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: _isLiked
                            ? const Color(0xFFF43F5E).withValues(alpha: 0.15)
                            : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _isLiked ? const Color(0xFFF43F5E) : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                            color: _isLiked ? const Color(0xFFF43F5E) : (isDark ? Colors.white70 : const Color(0xFF64748B)),
                            size: 20,
                          ).animate(target: _isLiked ? 1 : 0).scale(
                                begin: const Offset(1, 1),
                                end: const Offset(1.25, 1.25),
                                duration: 150.ms,
                                curve: Curves.easeOutBack,
                              ),
                          const SizedBox(width: 8),
                          Text(
                            '$_likeCount',
                            style: TextStyle(
                              fontFamily: 'Prashnix Sans',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _isLiked
                                  ? const Color(0xFFF43F5E)
                                  : (isDark ? Colors.white : const Color(0xFF0F172A)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // 2. Send Cheers Button (Celebration action)
                Expanded(
                  flex: 3,
                  child: GestureDetector(
                    onTap: _handleSendCheers,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF059669)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF10B981).withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('👏', style: TextStyle(fontSize: 18)),
                          const SizedBox(width: 8),
                          Text(
                            _hasCheered ? 'Cheered! ($_cheerCount)' : 'Send Cheers ($_cheerCount)',
                            style: const TextStyle(
                              fontFamily: 'Prashnix Sans',
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile({
    required String icon,
    required String value,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Prashnix Sans',
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectBar(String title, double progress, String percentText, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
              ),
              Text(
                percentText,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgePill(String title, String subtitle, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: color,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 10,
              color: isDark ? Colors.white60 : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}
