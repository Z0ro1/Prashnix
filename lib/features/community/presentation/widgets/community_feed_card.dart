import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:prashnix/core/theme/app_colors.dart';
import 'package:prashnix/core/theme/app_typography.dart';
import 'package:prashnix/features/community/domain/models/community_item_model.dart';
import 'package:prashnix/features/community/presentation/screens/community_screen.dart';
import 'package:prashnix/features/community/presentation/widgets/image_viewer_dialog.dart';
import 'package:url_launcher/url_launcher.dart';

class CommunityFeedCard extends StatefulWidget {
  final CommunityItemModel item;
  final bool isDark;

  const CommunityFeedCard({
    super.key,
    required this.item,
    required this.isDark,
  });

  @override
  State<CommunityFeedCard> createState() => _CommunityFeedCardState();
}

class _CommunityFeedCardState extends State<CommunityFeedCard>
    with SingleTickerProviderStateMixin {
  late bool _isLiked;
  late int _likeCount;
  bool _showHeartAnimation = false;
  late AnimationController _heartAnimController;
  late Animation<double> _heartScale;
  late Animation<double> _heartOpacity;

  @override
  void initState() {
    super.initState();
    _isLiked = false;
    // Derive a consistent starting like count from the item id
    final seed = widget.item.id.hashCode.abs();
    _likeCount = 18 + (seed % 65);

    _heartAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _heartScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.25)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.25, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(_heartAnimController);

    _heartOpacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 40,
      ),
    ]).animate(_heartAnimController);
  }

  @override
  void dispose() {
    _heartAnimController.dispose();
    super.dispose();
  }

  void _triggerDoubleTapLike() {
    HapticFeedback.mediumImpact();
    if (!_isLiked) {
      setState(() {
        _isLiked = true;
        _likeCount += 1;
      });
    }

    setState(() => _showHeartAnimation = true);
    _heartAnimController.forward(from: 0.0).then((_) {
      if (mounted) {
        setState(() => _showHeartAnimation = false);
      }
    });
  }

  void _toggleLike() {
    HapticFeedback.lightImpact();
    setState(() {
      _isLiked = !_isLiked;
      _likeCount += _isLiked ? 1 : -1;
    });
  }

  Future<void> _shareToWhatsApp() async {
    HapticFeedback.lightImpact();
    final buffer = StringBuffer();
    buffer.writeln('🌟 *${widget.item.title}*');
    if (widget.item.content.isNotEmpty) {
      buffer.writeln();
      buffer.writeln(widget.item.content);
    }
    if (widget.item.actionUrl != null && widget.item.actionUrl!.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('🔗 Link: ${widget.item.actionUrl}');
    }
    buffer.writeln();
    buffer.writeln('📲 Prashnix - Maharashtra Police Bharti Prep');

    final text = buffer.toString();
    final whatsappUri = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(text)}');
    final webFallbackUri = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(text)}');

    try {
      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(whatsappUri);
      } else {
        await launchUrl(webFallbackUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final item = widget.item;
    final isContainMode = item.fitMode == 'contain';

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: isDark ? TelegramColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isPinned
              ? const Color(0xFFF59E0B)
              : (isDark ? TelegramColors.borderDark : const Color(0xFFE2E8F0)),
          width: item.isPinned ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. AUTHOR HEADER
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                // Avatar with Prashnix Shield
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [TelegramColors.primary, Color(0xFF1E88E5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: TelegramColors.primary.withValues(alpha: 0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      CupertinoIcons.shield_fill,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Name and timestamp
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Prashnix Official',
                            style: TextStyle(
                              fontFamily: AppTypography.displayFont,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.verified_rounded,
                            size: 15,
                            color: TelegramColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatTimestamp(item.createdAt),
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? const Color(0xFF8294A6) : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),

                // Festival / Tag Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: TelegramColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    item.badgeTag,
                    style: const TextStyle(
                      color: TelegramColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),

                if (item.isPinned) ...[
                  const SizedBox(width: 6),
                  const Icon(CupertinoIcons.pin_fill, color: Color(0xFFF59E0B), size: 14),
                ],
              ],
            ),
          ),

          // 2. FULL-WIDTH HERO IMAGE WITH DOUBLE-TAP TO LIKE
          GestureDetector(
            onDoubleTap: _triggerDoubleTapLike,
            onTap: () {
              HapticFeedback.lightImpact();
              ImageViewerDialog.show(context, item);
            },
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Image Canvas
                Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    minHeight: isContainMode ? 260 : 320,
                    maxHeight: isContainMode ? 440 : 420,
                  ),
                  color: isContainMode
                      ? const Color(0xFF0F172A)
                      : (isDark ? TelegramColors.surfaceDimDark : const Color(0xFFF1F5F9)),
                  child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                      ? Image.network(
                          item.imageUrl!,
                          fit: isContainMode ? BoxFit.contain : BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Container(
                              height: 300,
                              color: isDark ? TelegramColors.surfaceDimDark : Colors.grey.shade100,
                              child: const Center(
                                child: SizedBox(
                                  width: 26,
                                  height: 26,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: TelegramColors.primary,
                                  ),
                                ),
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) => Container(
                            height: 260,
                            color: isDark ? TelegramColors.surfaceDimDark : Colors.grey.shade200,
                            child: const Center(
                              child: Icon(Icons.broken_image_rounded, color: Colors.grey, size: 40),
                            ),
                          ),
                        )
                      : Container(
                          height: 260,
                          color: isDark ? TelegramColors.surfaceDimDark : Colors.grey.shade200,
                          child: const Center(
                            child: Icon(CupertinoIcons.photo, color: Colors.grey, size: 40),
                          ),
                        ),
                ),

                // Double-Tap Animated Heart Overlay
                if (_showHeartAnimation)
                  AnimatedBuilder(
                    animation: _heartAnimController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _heartOpacity.value,
                        child: Transform.scale(
                          scale: _heartScale.value,
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withValues(alpha: 0.4),
                            ),
                            child: const Icon(
                              CupertinoIcons.heart_fill,
                              color: Colors.white,
                              size: 72,
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                // Fit Mode Pill Indicator (Subtle overlay)
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.zoom_in, color: Colors.white70, size: 11),
                        const SizedBox(width: 3),
                        Text(
                          isContainMode ? 'Full Poster' : 'Tap to Zoom',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 3. ACTION BAR (Like, WhatsApp Share, Expand)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                // Heart Like Button
                InkWell(
                  onTap: _toggleLike,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                          size: 22,
                          color: _isLiked
                              ? const Color(0xFFEF4444)
                              : (isDark ? const Color(0xFF8294A6) : const Color(0xFF64748B)),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$_likeCount',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: _isLiked
                                ? const Color(0xFFEF4444)
                                : (isDark ? Colors.white70 : const Color(0xFF334155)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // WhatsApp Share Button
                InkWell(
                  onTap: _shareToWhatsApp,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.share_rounded,
                          size: 19,
                          color: Color(0xFF25D366),
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Share',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF25D366),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // Fullscreen Zoom Button
                IconButton(
                  tooltip: 'Fullscreen view',
                  icon: Icon(
                    Icons.fullscreen_rounded,
                    size: 22,
                    color: isDark ? const Color(0xFF8294A6) : const Color(0xFF64748B),
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    ImageViewerDialog.show(context, item);
                  },
                ),
              ],
            ),
          ),

          // 4. TITLE & CAPTION
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontFamily: AppTypography.displayFont,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: isDark ? AppColors.textPrimaryDark : const Color(0xFF0F172A),
                  ),
                ),
                if (item.content.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    item.content,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark ? AppColors.textMutedDark : const Color(0xFF475569),
                      height: 1.45,
                    ),
                  ),
                ],
                if (item.actionUrl != null && item.actionUrl!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () async {
                      HapticFeedback.lightImpact();
                      final uri = Uri.tryParse(item.actionUrl!);
                      if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
                        try {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        } catch (_) {}
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Text(
                            'Learn More',
                            style: TextStyle(
                              color: TelegramColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: TelegramColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 60) {
      final mins = diff.inMinutes.clamp(1, 60);
      return '$mins mins ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} hours ago';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else {
      return '${dt.day}/${dt.month}/${dt.year}';
    }
  }
}
