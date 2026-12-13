import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:prashnix/core/config/supabase_config.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/features/gamification/domain/models/league_tier.dart';
import 'package:prashnix/features/community/data/repositories/community_repository.dart';
import 'package:prashnix/features/community/domain/models/community_item_model.dart';
import 'package:prashnix/features/community/domain/models/community_message_model.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';

final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  return CommunityRepository();
});

/// Fetches community items (images, notices, announcements, study tips)
final communityItemsProvider = FutureProvider.family<List<CommunityItemModel>, CommunityItemType?>((ref, type) async {
  final repo = ref.watch(communityRepositoryProvider);
  return repo.fetchCommunityItems(type: type);
});

/// Ephemeral 30-Minute Live Chat State
class CommunityChatState {
  final List<CommunityMessageModel> messages;
  final bool isLoading;
  final String? errorMessage;
  final bool isSending;

  const CommunityChatState({
    this.messages = const [],
    this.isLoading = false,
    this.errorMessage,
    this.isSending = false,
  });

  CommunityChatState copyWith({
    List<CommunityMessageModel>? messages,
    bool? isLoading,
    String? errorMessage,
    bool? isSending,
  }) {
    return CommunityChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      isSending: isSending ?? this.isSending,
    );
  }
}

class CommunityChatNotifier extends Notifier<CommunityChatState> {
  Timer? _evictionTimer;
  RealtimeChannel? _realtimeChannel;
  DateTime? _lastSentTime;

  @override
  CommunityChatState build() {
    ref.onDispose(() {
      _evictionTimer?.cancel();
      if (_realtimeChannel != null) {
        _realtimeChannel?.unsubscribe();
        try {
          SupabaseConfig.client.removeChannel(_realtimeChannel!);
        } catch (_) {}
      }
    });

    _startEvictionTimer();
    _setupRealtime();
    Future.microtask(() => loadMessages());

    return const CommunityChatState(isLoading: true);
  }

  CommunityRepository get _repository => ref.read(communityRepositoryProvider);

  /// Initial load of messages within 30 minutes
  Future<void> loadMessages() async {
    try {
      final msgs = await _repository.fetchRecentMessages(minutes: 30);
      final active = msgs.where((m) => !m.isExpired).toList();
      state = state.copyWith(messages: active, isLoading: false, errorMessage: null);
    } catch (e) {
      debugPrint('Error loading community messages: $e');
      final isMarathi = ref.read(settingsProvider).appLanguage != 'en';
      state = state.copyWith(
        isLoading: false,
        errorMessage: isMarathi ? 'संदेश लोड करता आले नाहीत' : 'Failed to load messages',
      );
    }
  }

  /// Realtime channel subscription
  void _setupRealtime() {
    try {
      _realtimeChannel = _repository.subscribeToLiveMessages((newMsg) {
        if (!state.messages.any((m) => m.id == newMsg.id) && !newMsg.isExpired) {
          state = state.copyWith(messages: [...state.messages, newMsg]);
        }
      });
    } catch (e) {
      debugPrint('Error setting up community realtime: $e');
    }
  }

  /// Periodic timer (every 15s) to evict messages older than 30 minutes and refresh countdowns
  void _startEvictionTimer() {
    _evictionTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _purgeExpiredMessages();
      // Tick every 15s to update remainingFormatted countdown chips
      if (state.messages.isNotEmpty) {
        state = state.copyWith(messages: [...state.messages.where((m) => !m.isExpired)]);
      }
    });
  }

  void _purgeExpiredMessages() {
    if (state.messages.isEmpty) return;
    final fresh = state.messages.where((m) => !m.isExpired).toList();
    if (fresh.length != state.messages.length) {
      state = state.copyWith(messages: fresh);
    }
  }

  /// Sends a live chat message
  Future<bool> sendMessage(String text) async {
    // 1. Anti-flood cooldown check: minimum 3 seconds between messages
    if (_lastSentTime != null) {
      final elapsed = DateTime.now().difference(_lastSentTime!);
      if (elapsed.inSeconds < 3) {
        final waitSeconds = 3 - elapsed.inSeconds;
        state = state.copyWith(errorMessage: 'Please wait ${waitSeconds}s before sending another message.');
        return false;
      }
    }

    final validation = CommunityMessageModel.validateTextAndEmoji(text);
    if (validation != null) {
      state = state.copyWith(errorMessage: validation);
      return false;
    }

    state = state.copyWith(isSending: true, errorMessage: null);

    final user = ref.read(userStoreProvider);
    final leagueTier = LeagueTier.fromXp(user.totalXp);
    final userTierName = leagueTier.name.split(' ').first.toLowerCase();

    try {
      final isMarathi = ref.read(settingsProvider).appLanguage != 'en';
      final newMsg = await _repository.sendMessage(
        message: text,
        userId: SupabaseConfig.client.auth.currentUser?.id,
        username: user.username.trim().isNotEmpty
            ? user.username.trim()
            : (isMarathi ? 'पोलीस स्पर्धक' : 'Police Aspirant'),
        avatarUrl: user.avatarId.isNotEmpty ? user.avatarId : null,
        leagueTier: userTierName,
      );

      _lastSentTime = DateTime.now();

      if (!state.messages.any((m) => m.id == newMsg.id)) {
        state = state.copyWith(
          messages: [...state.messages, newMsg],
          isSending: false,
        );
      } else {
        state = state.copyWith(isSending: false);
      }
      return true;
    } catch (e) {
      debugPrint('Failed to send community message: $e');
      final isMarathi = ref.read(settingsProvider).appLanguage != 'en';
      final errMsg = e is FormatException
          ? e.message
          : (isMarathi ? 'संदेश पाठवता आला नाही. पुन्हा प्रयत्न करा.' : 'Failed to send message. Please try again.');
      state = state.copyWith(
        isSending: false,
        errorMessage: errMsg,
      );
      return false;
    }
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(errorMessage: null);
    }
  }
}

final communityChatProvider = NotifierProvider<CommunityChatNotifier, CommunityChatState>(CommunityChatNotifier.new);
