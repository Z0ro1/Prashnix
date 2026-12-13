import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:prashnix/core/config/supabase_config.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/core/theme/app_colors.dart';
import 'package:prashnix/core/theme/app_typography.dart';
import 'package:prashnix/core/widgets/component_error_boundary.dart';
import 'package:prashnix/features/community/domain/models/community_item_model.dart';
import 'package:prashnix/features/community/domain/models/community_message_model.dart';
import 'package:prashnix/features/community/presentation/providers/community_provider.dart';
import 'package:prashnix/features/community/presentation/widgets/community_feed_card.dart';
import 'package:prashnix/features/community/presentation/widgets/user_profile_bottom_sheet.dart';
import 'package:prashnix/features/gamification/presentation/widgets/user_avatar.dart';
import 'package:prashnix/features/skill_tree/presentation/components/prashnix_audio_service.dart';
import 'package:prashnix/features/skill_tree/presentation/theme/prashnix_colors.dart';

/// Telegram UI Colors and Design Tokens for Community Screen
abstract final class TelegramColors {
  // Telegram Signature Cyan-Blue Accent
  static const Color primary = Color(0xFF24A1DE);
  static const Color primaryDark = Color(0xFF1E88E5);
  static const Color primaryLight = Color(0xFF52B6E8);
  static const Color primaryPressed = Color(0xFF1976D2);

  // Backgrounds
  static const Color chatBgDark = Color(0xFF0E1621); // Telegram Dark Chat Wallpaper
  static const Color chatBgLight = Color(0xFFF1F5F9); // Telegram Light Wallpaper
  static const Color surfaceDark = Color(0xFF17212B); // Telegram Dark Header / Bars
  static const Color surfaceDimDark = Color(0xFF202B36); // Telegram Input / Secondary
  static const Color borderDark = Color(0xFF243447);

  // Bubbles - Incoming (Other users)
  static const Color bubbleInDark = Color(0xFF182533);
  static const Color bubbleInLight = Color(0xFFFFFFFF);
  static const Color bubbleInBorderDark = Color(0xFF223244);
  static const Color bubbleInBorderLight = Color(0xFFE2E8F0);

  // Bubbles - Outgoing (Current user)
  static const Color bubbleOutDark = Color(0xFF2B5278);
  static const Color bubbleOutLight = Color(0xFFDFF0FE);
  static const Color bubbleOutBorderDark = Color(0xFF386899);
  static const Color bubbleOutBorderLight = Color(0xFFBCE0FD);

  // Pinned Banner
  static const Color bannerBgDark = Color(0xFF15222E);
  static const Color bannerBgLight = Color(0xFFE8F4FD);
  static const Color bannerBorderDark = Color(0xFF1F3547);
  static const Color bannerBorderLight = Color(0xFFBFDBFE);
}

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  int _selectedTab = 0; // 0: Live Chat, 1: Notices, 2: Images, 3: Study Tips
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  int _cooldownSecondsRemaining = 0;
  Timer? _cooldownTimer;

  static const List<String> _quickEmojis = [
    '👍', '🔥', '👮‍♂️', '🎯', '🇮🇳', '📚', '💪', '💯', '👏', '🙌'
  ];

  @override
  void initState() {
    super.initState();
    _chatController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _chatController.removeListener(_onTextChanged);
    _chatController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendMessage() async {
    // 1. Guard against in-flight double submits
    if (ref.read(communityChatProvider).isSending) return;

    // 2. Throttle against rapid spamming with 30s cooldown
    if (_cooldownSecondsRemaining > 0) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please wait ${_cooldownSecondsRemaining}s before sending another message.'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final text = _chatController.text;
    final sanitized = CommunityMessageModel.sanitizeMessage(text);
    if (sanitized.isEmpty) return;

    final validation = CommunityMessageModel.validateTextAndEmoji(sanitized);
    if (validation != null) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(validation),
          backgroundColor: AppColors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    HapticFeedback.lightImpact();
    PrashnixAudioService.playTap();

    _chatController.clear();
    final success = await ref.read(communityChatProvider.notifier).sendMessage(sanitized);
    if (success) {
      _scrollToBottom();
      // Start 30-second cooldown timer
      setState(() {
        _cooldownSecondsRemaining = 30;
      });
      _cooldownTimer?.cancel();
      _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_cooldownSecondsRemaining > 1) {
          setState(() {
            _cooldownSecondsRemaining--;
          });
        } else {
          setState(() {
            _cooldownSecondsRemaining = 0;
          });
          timer.cancel();
        }
      });
    } else {
      final error = ref.read(communityChatProvider).errorMessage;
      if (mounted && error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: AppColors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _insertEmoji(String emoji) {
    HapticFeedback.selectionClick();
    final text = _chatController.text;
    if (text.length + emoji.length > 150) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Message limit is 150 characters.'),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final selection = _chatController.selection;
    if (!selection.isValid || selection.baseOffset < 0) {
      // Field was never focused; append emoji to the end of the text
      final newText = text + emoji;
      _chatController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
      return;
    }

    final start = selection.start;
    final end = selection.end;
    final newText = text.replaceRange(start, end, emoji);
    _chatController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
  }

  bool _isMe(CommunityMessageModel msg) {
    final currentUserId = SupabaseConfig.client.auth.currentUser?.id;
    final currentUsername = ref.read(userStoreProvider).username.trim().toLowerCase();
    if (msg.userId != null && currentUserId != null && msg.userId == currentUserId) {
      return true;
    }
    if (currentUsername.isNotEmpty && msg.username.trim().toLowerCase() == currentUsername) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chatState = ref.watch(communityChatProvider);

    return Scaffold(
      backgroundColor: isDark ? TelegramColors.chatBgDark : TelegramColors.chatBgLight,
      appBar: _buildAppBar(context, isDark),
      body: Column(
        children: [
          // Segmented Tab Selector
          _buildSegmentedTabs(isDark),

          // Tab Body
          Expanded(
            child: IndexedStack(
              index: _selectedTab,
              children: [
                ComponentErrorBoundary(
                  componentName: 'Live Chat',
                  child: _buildLiveChatTab(context, isDark, chatState),
                ),
                ComponentErrorBoundary(
                  componentName: 'Notices',
                  child: _buildNoticesTab(context, isDark),
                ),
                ComponentErrorBoundary(
                  componentName: 'Study Charts',
                  child: _buildImagesTab(context, isDark),
                ),
                ComponentErrorBoundary(
                  componentName: 'Study Tips',
                  child: _buildStudyTipsTab(context, isDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, bool isDark) {
    final canPop = Navigator.of(context).canPop();
    return AppBar(
      elevation: 0,
      backgroundColor: isDark ? TelegramColors.surfaceDark : Colors.white,
      leading: IconButton(
        icon: Icon(
          canPop ? Icons.arrow_back_ios_new_rounded : Icons.home_rounded,
          color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
          size: 20,
        ),
        tooltip: canPop ? 'Back' : 'Home',
        onPressed: () {
          if (canPop) {
            Navigator.of(context).pop();
          } else {
            context.go('/home');
          }
        },
      ),
      titleSpacing: 0,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          color: isDark ? TelegramColors.borderDark : const Color(0xFFE2E8F0),
          height: 1,
        ),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: TelegramColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              CupertinoIcons.paperplane_fill,
              color: TelegramColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Police Community',
                    style: TextStyle(
                      fontFamily: AppTypography.displayFont,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Live indicator
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4ADE80),
                      shape: BoxShape.circle,
                    ),
                  ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                        begin: const Offset(1, 1),
                        end: const Offset(1.4, 1.4),
                        duration: 800.ms,
                      ),
                  const SizedBox(width: 4),
                  const Text(
                    'LIVE',
                    style: TextStyle(
                      color: Color(0xFF4ADE80),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              Text(
                'Live Chat • Study Materials • Official Notices',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? const Color(0xFF8294A6) : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.refresh_rounded,
            color: isDark ? const Color(0xFF8294A6) : PrashnixColors.textPrimary,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            ref.read(communityChatProvider.notifier).loadMessages();
            ref.invalidate(communityItemsProvider(CommunityItemType.image));
            ref.invalidate(communityItemsProvider(CommunityItemType.notice));
            ref.invalidate(communityItemsProvider(CommunityItemType.announcement));
            ref.invalidate(communityItemsProvider(CommunityItemType.studyTip));
            ref.invalidate(communityItemsProvider(null));
          },
        ),
      ],
    );
  }

  Widget _buildSegmentedTabs(bool isDark) {
    final tabs = [
      {'label': 'Live Chat', 'icon': CupertinoIcons.bubble_left_bubble_right_fill},
      {'label': 'Notices', 'icon': CupertinoIcons.bell_fill},
      {'label': 'Feed 📸', 'icon': CupertinoIcons.sparkles},
      {'label': 'Study Tips', 'icon': CupertinoIcons.lightbulb_fill},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: isDark ? TelegramColors.surfaceDark : Colors.white,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? TelegramColors.surfaceDimDark : const Color(0xFFEDF2F7),
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.all(4),
        child: Row(
          children: List.generate(tabs.length, (index) {
            final isSelected = _selectedTab == index;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedTab = index);
                },
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? TelegramColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: TelegramColors.primary.withValues(alpha: 0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        tabs[index]['icon'] as IconData,
                        size: 16,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? const Color(0xFF8294A6) : const Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tabs[index]['label'] as String,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? const Color(0xFF8294A6) : const Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: LIVE CHAT (30-MIN EPHEMERAL)
  // ---------------------------------------------------------------------------

  Widget _buildLiveChatTab(BuildContext context, bool isDark, CommunityChatState chatState) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Column(
        children: [
          // 30-min Notice Pill Banner (Telegram Pinned Style)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? TelegramColors.bannerBgDark : TelegramColors.bannerBgLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? TelegramColors.bannerBorderDark : TelegramColors.bannerBorderLight,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 3.5,
                  height: 16,
                  decoration: BoxDecoration(
                    color: TelegramColors.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(CupertinoIcons.stopwatch_fill, color: TelegramColors.primary, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'All messages auto-expire after 30 minutes • Text & emojis only',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFF70B6E8) : const Color(0xFF1E88E5),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Message List with Pull-To-Refresh
          Expanded(
            child: RefreshIndicator(
              color: TelegramColors.primary,
              onRefresh: () async {
                HapticFeedback.lightImpact();
                await ref.read(communityChatProvider.notifier).loadMessages();
              },
              child: chatState.isLoading
                  ? const Center(child: CircularProgressIndicator(color: TelegramColors.primary))
                  : chatState.messages.isEmpty
                      ? _buildEmptyChatState(isDark)
                      : ListView.builder(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          itemCount: chatState.messages.length,
                          itemBuilder: (context, index) {
                            final msg = chatState.messages[index];
                            return _buildChatMessageItem(msg, isDark);
                          },
                        ),
            ),
          ),

          // Quick Emoji Bar & Input Box
          _buildChatInputArea(isDark, chatState.isSending),
        ],
      ),
    );
  }

  Widget _buildEmptyChatState(bool isDark) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: TelegramColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CupertinoIcons.paperplane_fill,
                      color: TelegramColors.primary,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No messages yet',
                    style: TextStyle(
                      fontFamily: AppTypography.displayFont,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Messages expire automatically after 30 minutes.\nBe the first to say hello to fellow aspirants!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Pull down to refresh',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white38 : Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatMessageItem(CommunityMessageModel msg, bool isDark) {
    final isMe = _isMe(msg);
    final tierColor = _getTierColor(msg.leagueTier);

    if (isMe) {
      // Outgoing Message (Self - Telegram Style)
      return Padding(
        padding: const EdgeInsets.only(bottom: 10, left: 52, right: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: isDark ? TelegramColors.bubbleOutDark : TelegramColors.bubbleOutLight,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(4),
                  ),
                  border: Border.all(
                    color: isDark ? TelegramColors.bubbleOutBorderDark : TelegramColors.bubbleOutBorderLight,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      msg.message,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          msg.remainingFormatted,
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark ? const Color(0xFFA5C4E5) : const Color(0xFF1E88E5),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.done_all,
                          size: 13,
                          color: isDark ? const Color(0xFFA5C4E5) : TelegramColors.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Incoming Message (Others - Telegram Style)
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, right: 40),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar (Click to view profile)
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              UserProfileBottomSheet.show(
                context,
                username: msg.username,
                userId: msg.userId,
                avatarUrl: msg.avatarUrl,
                leagueTier: msg.leagueTier,
              );
            },
            child: UserAvatar(
              avatarId: msg.avatarUrl,
              username: msg.username,
              size: 38,
              borderColor: tierColor,
              borderWidth: 2,
            ),
          ),
          const SizedBox(width: 10),

          // Message content bubble
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header (Name + League Tier + Countdown)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        UserProfileBottomSheet.show(
                          context,
                          username: msg.username,
                          userId: msg.userId,
                          avatarUrl: msg.avatarUrl,
                          leagueTier: msg.leagueTier,
                        );
                      },
                      child: Text(
                        msg.username,
                        style: TextStyle(
                          fontFamily: AppTypography.displayFont,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: tierColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // League Badge Chip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: tierColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: tierColor.withValues(alpha: 0.3), width: 1),
                      ),
                      child: Text(
                        _getTierName(msg.leagueTier),
                        style: TextStyle(
                          color: tierColor,
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Incoming Bubble
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark ? TelegramColors.bubbleInDark : TelegramColors.bubbleInLight,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                    border: Border.all(
                      color: isDark ? TelegramColors.bubbleInBorderDark : TelegramColors.bubbleInBorderLight,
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.message,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: isDark ? Colors.white : const Color(0xFF1E293B),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(CupertinoIcons.time, size: 10, color: Color(0xFF7E8B98)),
                          const SizedBox(width: 3),
                          Text(
                            msg.remainingFormatted,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF7E8B98),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getTierColor(String tier) {
    switch (tier.toLowerCase()) {
      case 'champion':
        return const Color(0xFF9333EA); // Purple
      case 'diamond':
        return const Color(0xFF0284C7); // Cyan
      case 'platinum':
        return const Color(0xFF0D9488); // Teal
      case 'gold':
        return const Color(0xFFD97706); // Gold Amber
      case 'silver':
        return const Color(0xFF64748B); // Slate Silver
      case 'bronze':
      default:
        return const Color(0xFFCD7F32); // Bronze
    }
  }

  String _getTierName(String tier) {
    switch (tier.toLowerCase()) {
      case 'champion':
        return 'Champion';
      case 'diamond':
        return 'Diamond';
      case 'platinum':
        return 'Platinum';
      case 'gold':
        return 'Gold';
      case 'silver':
        return 'Silver';
      case 'bronze':
      default:
        return 'Bronze';
    }
  }

  Widget _buildChatInputArea(bool isDark, bool isSending) {
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    // Scaffold in MainNavigationScreen (extendBody: true) already includes the
    // floating bottom navigation bar height in MediaQuery padding.bottom.
    // Adding 12.0 gives a clean, snug gap directly above the floating navbar.
    final bottomNavClearance = MediaQuery.of(context).padding.bottom + 12.0;

    return Container(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 8,
        bottom: isKeyboardOpen ? 10.0 : bottomNavClearance,
      ),
      decoration: BoxDecoration(
        color: isDark ? TelegramColors.surfaceDark : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? TelegramColors.borderDark : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Quick Emoji Selector
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _quickEmojis.length,
              separatorBuilder: (context, index) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final emoji = _quickEmojis[index];
                return GestureDetector(
                  onTap: () => _insertEmoji(emoji),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? TelegramColors.surfaceDimDark : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(emoji, style: const TextStyle(fontSize: 16)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // Text Field & Telegram Blue Send Button
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: isDark ? TelegramColors.surfaceDimDark : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isDark ? TelegramColors.borderDark : const Color(0xFFCBD5E1),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.sentiment_satisfied_alt_outlined,
                        size: 20,
                        color: isDark ? const Color(0xFF8294A6) : const Color(0xFF64748B),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _chatController,
                          focusNode: _focusNode,
                          maxLength: 150,
                          maxLengthEnforcement: MaxLengthEnforcement.enforced,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? AppColors.textPrimaryDark : const Color(0xFF0F172A),
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Write a message...',
                            hintStyle: TextStyle(fontSize: 13, color: Color(0xFF8294A6)),
                            border: InputBorder.none,
                            counterText: '',
                            contentPadding: EdgeInsets.symmetric(vertical: 10),
                          ),
                          onSubmitted: (_) => _handleSendMessage(),
                        ),
                      ),
                      // Character Counter indicator
                      Text(
                        '${_chatController.text.length}/150',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: _chatController.text.length > 135
                              ? AppColors.red
                              : (isDark ? Colors.white38 : Colors.grey.shade400),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Telegram Blue Send Button
              GestureDetector(
                onTap: isSending || _cooldownSecondsRemaining > 0
                    ? () {
                        if (_cooldownSecondsRemaining > 0) {
                          HapticFeedback.lightImpact();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Please wait ${_cooldownSecondsRemaining}s before sending again.'),
                              duration: const Duration(seconds: 1),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          );
                        }
                      }
                    : _handleSendMessage,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: _cooldownSecondsRemaining > 0
                        ? null
                        : const LinearGradient(
                            colors: [TelegramColors.primary, TelegramColors.primaryDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    color: _cooldownSecondsRemaining > 0
                        ? (isDark ? const Color(0xFF334155) : const Color(0xFF94A3B8))
                        : null,
                    shape: BoxShape.circle,
                    boxShadow: _cooldownSecondsRemaining > 0
                        ? null
                        : [
                            BoxShadow(
                              color: TelegramColors.primary.withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                  ),
                  alignment: Alignment.center,
                  child: isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : _cooldownSecondsRemaining > 0
                          ? Text(
                              '${_cooldownSecondsRemaining}s',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            )
                          : const Icon(CupertinoIcons.paperplane_fill, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: NOTICES & ANNOUNCEMENTS
  // ---------------------------------------------------------------------------

  Widget _buildNoticesTab(BuildContext context, bool isDark) {
    final itemsAsync = ref.watch(communityItemsProvider(null));

    return RefreshIndicator(
      color: TelegramColors.primary,
      onRefresh: () async {
        ref.invalidate(communityItemsProvider(null));
      },
      child: itemsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: TelegramColors.primary),
        ),
        error: (e, _) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded,
                      size: 40, color: Colors.red.shade300),
                  const SizedBox(height: 10),
                  Text(
                    'Failed to load notices: $e',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TelegramColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => ref.invalidate(communityItemsProvider(null)),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          ),
        ),
        data: (items) {
          final notices = items
              .where((i) =>
                  i.type == CommunityItemType.notice ||
                  i.type == CommunityItemType.announcement)
              .toList();

          if (notices.isEmpty) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.6,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.bell_slash,
                          size: 44,
                          color: isDark ? Colors.white24 : Colors.grey.shade400),
                      const SizedBox(height: 12),
                      Text(
                        'No new notices available.',
                        style: TextStyle(
                          color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pull down to refresh',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white38 : Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            itemCount: notices.length,
            itemBuilder: (context, index) {
              final item = notices[index];
              final isNotice = item.type == CommunityItemType.notice;

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? TelegramColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: item.isPinned
                        ? const Color(0xFFF59E0B)
                        : (isDark ? TelegramColors.borderDark : const Color(0xFFE2E8F0)),
                    width: item.isPinned ? 1.5 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isNotice
                                ? TelegramColors.primary.withValues(alpha: 0.12)
                                : const Color(0xFF3B82F6).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.badgeTag,
                            style: TextStyle(
                              color: isNotice ? TelegramColors.primary : const Color(0xFF2563EB),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        if (item.isPinned) ...[
                          const SizedBox(width: 8),
                          const Icon(CupertinoIcons.pin_fill, color: Color(0xFFF59E0B), size: 14),
                        ],
                        const Spacer(),
                        Text(
                          _formatDate(item.createdAt),
                          style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.title,
                      style: TextStyle(
                        fontFamily: AppTypography.displayFont,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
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
                          final urlStr = item.actionUrl;
                          if (urlStr != null && urlStr.isNotEmpty) {
                            final uri = Uri.tryParse(urlStr);
                            if (uri != null &&
                                (uri.scheme == 'http' || uri.scheme == 'https')) {
                              try {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              } catch (_) {}
                            }
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'View Details',
                                style: TextStyle(
                                  color: TelegramColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(Icons.arrow_forward_rounded, size: 14, color: TelegramColors.primary),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 3: IMAGES & INFOGRAPHICS
  // ---------------------------------------------------------------------------

  Widget _buildImagesTab(BuildContext context, bool isDark) {
    final itemsAsync = ref.watch(communityItemsProvider(CommunityItemType.image));

    return RefreshIndicator(
      color: TelegramColors.primary,
      onRefresh: () async {
        ref.invalidate(communityItemsProvider(CommunityItemType.image));
      },
      child: itemsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: TelegramColors.primary),
        ),
        error: (e, _) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded,
                      size: 40, color: Colors.red.shade300),
                  const SizedBox(height: 10),
                  Text(
                    'Failed to load charts: $e',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TelegramColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => ref.invalidate(communityItemsProvider(CommunityItemType.image)),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          ),
        ),
        data: (images) {
          if (images.isEmpty) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.6,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.sparkles,
                        size: 48,
                        color: isDark ? const Color(0xFF24A1DE).withValues(alpha: 0.4) : Colors.grey.shade400,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No community posts yet',
                        style: TextStyle(
                          fontFamily: AppTypography.displayFont,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : const Color(0xFF0F172A),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Festival greetings and motivational updates will appear here!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Pull down to refresh',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white38 : Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
            itemCount: images.length,
            itemBuilder: (context, index) {
              return CommunityFeedCard(
                item: images[index],
                isDark: isDark,
              );
            },
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 4: STUDY TIPS & CURRENT AFFAIRS
  // ---------------------------------------------------------------------------

  Widget _buildStudyTipsTab(BuildContext context, bool isDark) {
    final itemsAsync = ref.watch(communityItemsProvider(CommunityItemType.studyTip));

    return RefreshIndicator(
      color: TelegramColors.primary,
      onRefresh: () async {
        ref.invalidate(communityItemsProvider(CommunityItemType.studyTip));
      },
      child: itemsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: TelegramColors.primary),
        ),
        error: (e, _) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded,
                      size: 40, color: Colors.red.shade300),
                  const SizedBox(height: 10),
                  Text(
                    'Failed to load study tips: $e',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TelegramColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => ref.invalidate(communityItemsProvider(CommunityItemType.studyTip)),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          ),
        ),
        data: (tips) {
          if (tips.isEmpty) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.6,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.lightbulb,
                          size: 44,
                          color: isDark ? Colors.white24 : Colors.grey.shade400),
                      const SizedBox(height: 12),
                      Text(
                        'No study tips available right now.',
                        style: TextStyle(
                          color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pull down to refresh',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white38 : Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            itemCount: tips.length,
            itemBuilder: (context, index) {
              final tip = tips[index];

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? TelegramColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? TelegramColors.borderDark : const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: TelegramColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(CupertinoIcons.lightbulb_fill, color: TelegramColors.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: TelegramColors.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  tip.badgeTag,
                                  style: const TextStyle(
                                    color: TelegramColors.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                _formatDate(tip.createdAt),
                                style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            tip.title,
                            style: TextStyle(
                              fontFamily: AppTypography.displayFont,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isDark ? AppColors.textPrimaryDark : const Color(0xFF0F172A),
                            ),
                          ),
                          if (tip.content.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              tip.content,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isDark ? AppColors.textMutedDark : const Color(0xFF475569),
                                height: 1.45,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
