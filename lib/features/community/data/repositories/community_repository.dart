import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:prashnix/core/config/supabase_config.dart';
import 'package:prashnix/features/community/domain/models/community_item_model.dart';
import 'package:prashnix/features/community/domain/models/community_message_model.dart';

class CommunityRepository {
  final SupabaseClient _client;

  CommunityRepository({SupabaseClient? client})
      : _client = client ?? SupabaseConfig.client;

  // ---------------------------------------------------------------------------
  // COMMUNITY ITEMS (Images, Notices, Announcements, Study Tips)
  // ---------------------------------------------------------------------------

  /// Fetches active community items sorted by pinned first, then newest.
  Future<List<CommunityItemModel>> fetchCommunityItems({CommunityItemType? type}) async {
    try {
      var query = _client
          .from('community_items')
          .select()
          .eq('is_active', true);

      if (type != null) {
        query = query.eq('type', type.toDbString());
      }

      final response = await query
          .order('is_pinned', ascending: false)
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 10));

      final List<dynamic> data = response as List<dynamic>;
      if (data.isNotEmpty) {
        return data.map((json) => CommunityItemModel.fromJson(json as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      debugPrint('CommunityRepository.fetchCommunityItems error: $e');
      return [];
    }
  }

  // ---------------------------------------------------------------------------
  // LIVE 30-MINUTE CHAT MESSAGES
  // ---------------------------------------------------------------------------

  /// Fetches messages sent in the last 30 minutes only.
  Future<List<CommunityMessageModel>> fetchRecentMessages({int minutes = 30}) async {
    final cutoff = DateTime.now().toUtc().subtract(Duration(minutes: minutes));

    try {
      final response = await _client
          .from('community_messages')
          .select()
          .gte('created_at', cutoff.toIso8601String())
          .order('created_at', ascending: true)
          .timeout(const Duration(seconds: 10));

      final List<dynamic> data = response as List<dynamic>;
      return data
          .map((json) => CommunityMessageModel.fromJson(json as Map<String, dynamic>))
          .where((msg) => !msg.isExpired)
          .toList();
    } catch (e) {
      debugPrint('CommunityRepository.fetchRecentMessages error: $e');
      return [];
    }
  }

  /// Sends a message into the ephemeral 30-minute chat with strict validation.
  Future<CommunityMessageModel> sendMessage({
    required String message,
    required String username,
    String? userId,
    String? avatarUrl,
    String leagueTier = 'bronze',
  }) async {
    // 1. Strict Text + Emoji validation
    final validationError = CommunityMessageModel.validateTextAndEmoji(message);
    if (validationError != null) {
      throw FormatException(validationError);
    }

    final now = DateTime.now().toUtc();
    final sanitizedMessage = CommunityMessageModel.sanitizeMessage(message);
    final payload = {
      if (userId != null && userId.isNotEmpty) 'user_id': userId,
      'username': username.trim().isNotEmpty ? username.trim() : 'Aspirant',
      if (avatarUrl != null && avatarUrl.isNotEmpty) 'avatar_url': avatarUrl,
      'league_tier': leagueTier.toLowerCase(),
      'message': sanitizedMessage,
      'created_at': now.toIso8601String(),
    };

    try {
      final response = await _client
          .from('community_messages')
          .insert(payload)
          .select()
          .single()
          .timeout(const Duration(seconds: 10));

      return CommunityMessageModel.fromJson(response);
    } catch (e) {
      debugPrint('CommunityRepository.sendMessage error: $e');
      // If table is not created yet in Supabase SQL editor, generate local fallback message
      return CommunityMessageModel(
        id: 'local_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        username: username,
        avatarUrl: avatarUrl,
        leagueTier: leagueTier,
        message: sanitizedMessage,
        createdAt: now,
      );
    }
  }

  /// Listens to live incoming messages via Supabase Realtime channel.
  RealtimeChannel subscribeToLiveMessages(void Function(CommunityMessageModel newMessage) onNewMessage) {
    final channelName = 'community-chat-${DateTime.now().millisecondsSinceEpoch}';
    final channel = _client.channel(channelName);

    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'community_messages',
      callback: (payload) {
        try {
          final newRecord = payload.newRecord;
          if (newRecord.isNotEmpty) {
            final model = CommunityMessageModel.fromJson(newRecord);
            if (!model.isExpired) {
              onNewMessage(model);
            }
          }
        } catch (e) {
          debugPrint('Error parsing realtime community message: $e');
        }
      },
    ).subscribe();

    return channel;
  }


}
