import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:prashnix/core/theme/app_colors.dart';
import 'package:prashnix/core/widgets/component_error_boundary.dart';
import 'package:prashnix/features/community/domain/models/community_item_model.dart';
import 'package:prashnix/features/community/domain/models/community_message_model.dart';
import 'package:prashnix/features/community/presentation/providers/community_provider.dart';
import 'package:prashnix/features/community/presentation/widgets/image_viewer_dialog.dart';
import 'package:prashnix/features/community/presentation/widgets/user_profile_bottom_sheet.dart';
import 'package:prashnix/features/gamification/presentation/widgets/user_avatar.dart';
import 'package:prashnix/features/skill_tree/presentation/components/prashnix_audio_service.dart';
import 'package:prashnix/features/skill_tree/presentation/theme/prashnix_colors.dart';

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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chatState = ref.watch(communityChatProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFF8FAFC),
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
    return AppBar(
      elevation: 0,
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFEC4899).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              CupertinoIcons.chat_bubble_2_fill,
              color: Color(0xFFEC4899),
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
                      fontFamily: 'Prashnix Sans',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Live indicator
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.green,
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
                      color: AppColors.green,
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
                  color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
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
            color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            ref.read(communityChatProvider.notifier).loadMessages();
            ref.invalidate(communityItemsProvider);
          },
        ),
      ],
    );
  }

  Widget _buildSegmentedTabs(bool isDark) {
    final tabs = [
      {'label': 'Live Chat', 'icon': CupertinoIcons.bubble_left_bubble_right_fill},
      {'label': 'Notices', 'icon': CupertinoIcons.bell_fill},
      {'label': 'Study Charts', 'icon': CupertinoIcons.photo_fill_on_rectangle_fill},
      {'label': 'Study Tips', 'icon': CupertinoIcons.lightbulb_fill},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: isDark ? AppColors.surfaceDark : Colors.white,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDimDark : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(16),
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
                        ? (isDark ? const Color(0xFFEC4899) : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: isSelected && !isDark
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 4,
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
                            ? (isDark ? Colors.white : const Color(0xFFEC4899))
                            : (isDark ? AppColors.textMutedDark : const Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tabs[index]['label'] as String,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected
                              ? (isDark ? Colors.white : const Color(0xFF0F172A))
                              : (isDark ? AppColors.textMutedDark : const Color(0xFF64748B)),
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
          // 30-min Notice Pill Banner
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFEC4899).withValues(alpha: isDark ? 0.15 : 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFEC4899).withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(CupertinoIcons.stopwatch, color: Color(0xFFEC4899), size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'All messages auto-expire after 30 minutes. Text & emojis only.',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Message List with Pull-To-Refresh
          Expanded(
            child: RefreshIndicator(
              color: const Color(0xFFEC4899),
              onRefresh: () async {
                HapticFeedback.lightImpact();
                await ref.read(communityChatProvider.notifier).loadMessages();
              },
              child: chatState.isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFEC4899)))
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
                      color: const Color(0xFFEC4899).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CupertinoIcons.chat_bubble_2,
                      color: Color(0xFFEC4899),
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No messages yet',
                    style: TextStyle(
                      fontFamily: 'Prashnix Sans',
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
    final tierColor = _getTierColor(msg.leagueTier);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header (Name + League Tier + Countdown)
                Row(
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
                          fontFamily: 'Prashnix Sans',
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: isDark ? AppColors.textPrimaryDark : const Color(0xFF0F172A),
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
                    const Spacer(),
                    // 30-min countdown chip
                    Row(
                      children: [
                        const Icon(CupertinoIcons.time, size: 10, color: Color(0xFF94A3B8)),
                        const SizedBox(width: 3),
                        Text(
                          msg.remainingFormatted,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF94A3B8),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Bubble
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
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
                  child: Text(
                    msg.message,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: isDark ? AppColors.textPrimaryDark : const Color(0xFF1E293B),
                      height: 1.35,
                    ),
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
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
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
                      color: isDark ? AppColors.surfaceDimDark : const Color(0xFFF1F5F9),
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

          // Text Field & Send Button
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDimDark : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isDark ? Colors.white10 : const Color(0xFFCBD5E1),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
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
                            hintText: 'Type a message or emoji...',
                            hintStyle: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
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

              // Send Action Button with Cooldown & Progress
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
                            colors: [Color(0xFFEC4899), Color(0xFFBE185D)],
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
                              color: const Color(0xFFEC4899).withValues(alpha: 0.35),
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
      color: AppColors.green,
      onRefresh: () async {
        ref.invalidate(communityItemsProvider(null));
      },
      child: itemsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.green),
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
                      backgroundColor: AppColors.green,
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
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: item.isPinned
                        ? const Color(0xFFF59E0B)
                        : (isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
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
                                ? const Color(0xFFEC4899).withValues(alpha: 0.12)
                                : const Color(0xFF3B82F6).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.badgeTag,
                            style: TextStyle(
                              color: isNotice ? const Color(0xFFEC4899) : const Color(0xFF2563EB),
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
                        fontFamily: 'Prashnix Sans',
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
                                  color: Color(0xFF2563EB),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(Icons.arrow_forward_rounded, size: 14, color: Color(0xFF2563EB)),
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
      color: AppColors.green,
      onRefresh: () async {
        ref.invalidate(communityItemsProvider(CommunityItemType.image));
      },
      child: itemsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.green),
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
                      backgroundColor: AppColors.green,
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
                      Icon(CupertinoIcons.photo_on_rectangle,
                          size: 44,
                          color: isDark ? Colors.white24 : Colors.grey.shade400),
                      const SizedBox(height: 12),
                      Text(
                        'No study charts available right now.',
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

          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.76,
            ),
            itemCount: images.length,
            itemBuilder: (context, index) {
              final item = images[index];

              return GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  ImageViewerDialog.show(context, item);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Image Banner
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                              Image.network(
                                item.imageUrl!,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Container(
                                    color: isDark ? AppColors.surfaceDimDark : Colors.grey.shade100,
                                    child: const Center(
                                      child: SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.green,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) => Container(
                                  color: isDark ? AppColors.surfaceDimDark : Colors.grey.shade200,
                                  child: const Icon(Icons.broken_image_rounded, color: Colors.grey),
                                ),
                              )
                            else
                              Container(
                                color: isDark ? AppColors.surfaceDimDark : Colors.grey.shade200,
                                child: const Icon(Icons.image, color: Colors.grey),
                              ),
                            // Badge overlay
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEC4899),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item.badgeTag,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 9.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Title
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Prashnix Sans',
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: isDark ? AppColors.textPrimaryDark : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Row(
                              children: [
                                Icon(CupertinoIcons.zoom_in, size: 12, color: Color(0xFFEC4899)),
                                SizedBox(width: 4),
                                Text(
                                  'Tap to expand',
                                  style: TextStyle(
                                    color: Color(0xFFEC4899),
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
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
      color: AppColors.green,
      onRefresh: () async {
        ref.invalidate(communityItemsProvider(CommunityItemType.studyTip));
      },
      child: itemsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.green),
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
                      backgroundColor: AppColors.green,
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
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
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
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(CupertinoIcons.lightbulb_fill, color: Color(0xFFF59E0B), size: 22),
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
                                  color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  tip.badgeTag,
                                  style: const TextStyle(
                                    color: Color(0xFFD97706),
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
                              fontFamily: 'Prashnix Sans',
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
