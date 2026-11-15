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
    } catch (e) {
      debugPrint('CommunityRepository.fetchCommunityItems fallback to seed: $e');
    }

    // High quality offline / resilient initial items for Maharashtra Police Bharti
    final seeds = _getDefaultSeedItems();
    if (type != null) {
      return seeds.where((item) => item.type == type).toList();
    }
    return seeds;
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

  // ---------------------------------------------------------------------------
  // FALLBACK SEED ITEMS
  // ---------------------------------------------------------------------------

  List<CommunityItemModel> _getDefaultSeedItems() {
    final now = DateTime.now();
    return [
      CommunityItemModel(
        id: 'seed-img-1',
        type: CommunityItemType.image,
        title: 'महाराष्ट्र पोलीस भरती २०२६ मैदानी चाचणी गुण तक्ता',
        content: '१६०० मीटर धावणे, १०० मीटर धावणे आणि गोळाफेक याचे संपूर्ण ५० गुण निकष. दररोज सकाळी ५:३० वाजता सराव करा!',
        imageUrl: 'https://images.unsplash.com/photo-1517649763962-0c623266ddc0?auto=format&fit=crop&w=1200&q=80',
        badgeTag: 'मैदानी चाचणी',
        isPinned: true,
        isActive: true,
        createdAt: now.subtract(const Duration(hours: 4)),
      ),
      CommunityItemModel(
        id: 'seed-img-2',
        type: CommunityItemType.image,
        title: 'भारतीय राज्यघटना - महत्त्वाची कलमे व मार्गदर्शक तत्त्वे',
        content: 'पोलीस उपनिरीक्षक व कॉन्स्टेबल परीक्षेसाठी सर्वाधिक वारंवार विचारली जाणारी कलमे (कलम १२ ते ५१A).',
        imageUrl: 'https://images.unsplash.com/photo-1450133064473-71024230f91b?auto=format&fit=crop&w=1200&q=80',
        badgeTag: 'राज्यघटना सूत्रे',
        isPinned: false,
        isActive: true,
        createdAt: now.subtract(const Duration(hours: 10)),
      ),
      CommunityItemModel(
        id: 'seed-notice-1',
        type: CommunityItemType.notice,
        title: 'पोलीस शिपाई भरती लेखी परीक्षा हॉल तिकीट प्रसिद्धीबाबत',
        content: 'ज्या उमेदवारांचे अर्ज स्वीकारले गेले आहेत त्यांचे अधिकृत प्रवेशपत्र पोर्टलवर उपलब्ध झाले आहेत. परीक्षेच्या २ तास आधी केंद्रावर पोहोचावे.',
        badgeTag: 'अति महत्त्वाचे',
        actionUrl: 'https://policerecruitment2024.mahait.org',
        isPinned: true,
        isActive: true,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      CommunityItemModel(
        id: 'seed-announcement-1',
        type: CommunityItemType.announcement,
        title: 'रविवार १०० गुणांची राज्यस्तरीय महासराव परीक्षा',
        content: 'या रविवारी सकाळी १०:०० वाजता प्रशांतिक्स ॲपवर विशेष १०० गुणांची थेट टेस्ट होणार आहे. सर्वोत्कृष्ट १० विद्यार्थ्यांना प्रमाणपत्र व बॅज मिळेल.',
        badgeTag: 'साप्ताहिक टेस्ट',
        isPinned: true,
        isActive: true,
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
      CommunityItemModel(
        id: 'seed-tip-1',
        type: CommunityItemType.studyTip,
        title: 'आजची चालू घडामोडी: महाराष्ट्रातील नवीन औद्योगिक धोरण २०२६',
        content: 'नवीन उद्योग व रोजगार निर्मितीसाठी राज्य शासनाने ५ नवीन लॉजिस्टिक्स पार्क स्थापन करण्याची घोषणा केली आहे.',
        badgeTag: 'चालू घडामोडी',
        isPinned: false,
        isActive: true,
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
    ];
  }
}
