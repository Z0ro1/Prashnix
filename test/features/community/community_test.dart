import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/features/community/domain/models/community_item_model.dart';
import 'package:prashnix/features/community/domain/models/community_message_model.dart';
import 'package:prashnix/features/community/presentation/widgets/image_viewer_dialog.dart';

void main() {
  group('CommunityMessageModel', () {
    test('validates text and emojis properly', () {
      // Valid text and emojis
      expect(CommunityMessageModel.validateTextAndEmoji('जय हिंद! आजचा अभ्यास पूर्ण केला 👮‍♂️🔥'), isNull);
      expect(CommunityMessageModel.validateTextAndEmoji('Good morning! 👍'), isNull);
      expect(CommunityMessageModel.validateTextAndEmoji('🔥💯💪'), isNull);

      // Rejects empty
      expect(CommunityMessageModel.validateTextAndEmoji('   '), contains('कृपया संदेश प्रविष्ट करा'));

      // Rejects length > 280
      final longText = 'अ' * 281;
      expect(CommunityMessageModel.validateTextAndEmoji(longText), contains('२८० अक्षरांपेक्षा मोठा असू शकत नाही'));

      // Rejects links/URLs
      expect(CommunityMessageModel.validateTextAndEmoji('Visit https://example.com'), contains('कोणतीही लिंक अनुमत नाही'));
      expect(CommunityMessageModel.validateTextAndEmoji('Check www.prashnix.in'), contains('कोणतीही लिंक अनुमत नाही'));
      expect(CommunityMessageModel.validateTextAndEmoji('Join t.me/police_bharti'), contains('कोणतीही लिंक अनुमत नाही'));

      // Rejects HTML / script tags
      expect(CommunityMessageModel.validateTextAndEmoji('Hello <script>alert(1)</script>'), contains('विशेष टॅग किंवा कोड अनुमत नाही'));
    });

    test('blocks malicious injection, protocols and loophole exploits', () {
      // JavaScript protocol injection
      expect(CommunityMessageModel.validateTextAndEmoji('javascript:alert(1)'), contains('कोणतीही लिंक अनुमत नाही'));

      // Data URI injection
      expect(CommunityMessageModel.validateTextAndEmoji('data:image/png;base64,12345'), contains('कोणतीही लिंक अनुमत नाही'));
      expect(CommunityMessageModel.validateTextAndEmoji('data:text/html,<script>alert(1)</script>'), contains('विशेष टॅग किंवा कोड अनुमत नाही'));

      // Obfuscated / alternate protocols
      expect(CommunityMessageModel.validateTextAndEmoji('ftp://files.com/leak'), contains('कोणतीही लिंक अनुमत नाही'));
      expect(CommunityMessageModel.validateTextAndEmoji('file:///etc/passwd'), contains('कोणतीही लिंक अनुमत नाही'));

      // HTML tags evasion
      expect(CommunityMessageModel.validateTextAndEmoji('<img src=x onerror=alert(1)>'), contains('विशेष टॅग किंवा कोड अनुमत नाही'));
      expect(CommunityMessageModel.validateTextAndEmoji('<iframe src="evil.com"></iframe>'), contains('विशेष टॅग किंवा कोड अनुमत नाही'));

      // URL shorteners and domains
      expect(CommunityMessageModel.validateTextAndEmoji('Go to bit.ly/12345'), contains('कोणतीही लिंक अनुमत नाही'));
      expect(CommunityMessageModel.validateTextAndEmoji('Check test.org/page'), contains('कोणतीही लिंक अनुमत नाही'));
    });

    test('sanitizeMessage collapses newline floods and trims whitespace', () {
      // Collapses 3+ newlines to max 2
      final flooded = 'Line 1\n\n\n\n\nLine 2';
      expect(CommunityMessageModel.sanitizeMessage(flooded), 'Line 1\n\nLine 2');

      // Carriage return + newline handling
      final crlfFlooded = 'First\r\n\r\n\r\n\r\nSecond';
      expect(CommunityMessageModel.sanitizeMessage(crlfFlooded), 'First\n\nSecond');

      // Trims leading/trailing whitespace
      final untrimmed = '   \n\n  Hello Prashnix!  \n\n   ';
      expect(CommunityMessageModel.sanitizeMessage(untrimmed), 'Hello Prashnix!');
    });

    test('correctly calculates 30-minute ephemeral expiration', () {
      final now = DateTime.now().toUtc();

      // Message from 5 minutes ago -> NOT expired, 25 mins remaining
      final msg5Min = CommunityMessageModel(
        id: '1',
        username: 'सत्यम',
        message: 'सराव पूर्ण!',
        createdAt: now.subtract(const Duration(minutes: 5)),
      );
      expect(msg5Min.isExpired, isFalse);
      expect(msg5Min.remainingMinutes, 25);
      expect(msg5Min.remainingFormatted, '२५ मि शिल्लक');

      // Message from 29 minutes ago -> NOT expired, 1 min remaining
      final msg29Min = CommunityMessageModel(
        id: '2',
        username: 'रोहित',
        message: 'शुभ सकाळ!',
        createdAt: now.subtract(const Duration(minutes: 29)),
      );
      expect(msg29Min.isExpired, isFalse);
      expect(msg29Min.remainingMinutes, 1);
      expect(msg29Min.remainingFormatted, '१ मिनिट शिल्लक');

      // Message from 31 minutes ago -> EXPIRED
      final msg31Min = CommunityMessageModel(
        id: '3',
        username: 'विकास',
        message: 'नमस्कार',
        createdAt: now.subtract(const Duration(minutes: 31)),
      );
      expect(msg31Min.isExpired, isTrue);
      expect(msg31Min.remainingMinutes, 0);
      expect(msg31Min.remainingFormatted, 'कालबाह्य');
    });

    test('serializes and deserializes JSON correctly', () {
      final now = DateTime.now().toUtc();
      final original = CommunityMessageModel(
        id: 'msg_101',
        userId: 'user_xyz',
        username: 'राहुल',
        avatarUrl: 'avatar.png',
        leagueTier: 'gold',
        message: 'आज १० किमी धावणे पूर्ण झाले! 🏃‍♂️',
        createdAt: now,
      );

      final json = original.toJson();
      final fromJson = CommunityMessageModel.fromJson(json);

      expect(fromJson.id, 'msg_101');
      expect(fromJson.userId, 'user_xyz');
      expect(fromJson.username, 'राहुल');
      expect(fromJson.avatarUrl, 'avatar.png');
      expect(fromJson.leagueTier, 'gold');
      expect(fromJson.message, 'आज १० किमी धावणे पूर्ण झाले! 🏃‍♂️');
      expect(fromJson.isExpired, isFalse);
    });
  });

  group('CommunityItemModel', () {
    test('parses CommunityItemType enum correctly', () {
      expect(CommunityItemType.fromString('image'), CommunityItemType.image);
      expect(CommunityItemType.fromString('notice'), CommunityItemType.notice);
      expect(CommunityItemType.fromString('announcement'), CommunityItemType.announcement);
      expect(CommunityItemType.fromString('study_tip'), CommunityItemType.studyTip);
      expect(CommunityItemType.fromString('unknown'), CommunityItemType.notice);
    });

    test('serializes and deserializes community items correctly', () {
      final now = DateTime.now();
      final item = CommunityItemModel(
        id: 'item_1',
        type: CommunityItemType.image,
        title: 'मैदानी चाचणी गुण तक्ता',
        content: '१६०० मीटर व १०० मीटर निकष',
        imageUrl: 'https://example.com/chart.png',
        badgeTag: 'मैदानी चाचणी',
        actionUrl: 'https://gov.in',
        isPinned: true,
        isActive: true,
        createdAt: now,
      );

      final json = item.toJson();
      final fromJson = CommunityItemModel.fromJson(json);

      expect(fromJson.id, 'item_1');
      expect(fromJson.type, CommunityItemType.image);
      expect(fromJson.title, 'मैदानी चाचणी गुण तक्ता');
      expect(fromJson.content, '१६०० मीटर व १०० मीटर निकष');
      expect(fromJson.imageUrl, 'https://example.com/chart.png');
      expect(fromJson.badgeTag, 'मैदानी चाचणी');
      expect(fromJson.actionUrl, 'https://gov.in');
      expect(fromJson.isPinned, isTrue);
      expect(fromJson.isActive, isTrue);
    });
  });

  group('ImageViewerDialog Widget', () {
    testWidgets('renders dialog with badge, zoom hint, and dismisses on close tap', (tester) async {
      final item = CommunityItemModel(
        id: 'img_test_1',
        type: CommunityItemType.image,
        title: 'पोलीस भरती अभ्यासक्रम तक्ता',
        content: 'मराठी व्याकरण, सामान्य ज्ञान, बुद्धिमत्ता व गणित',
        badgeTag: 'अभ्यासक्रम',
        imageUrl: null, // Test fallback container
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => ImageViewerDialog.show(context, item),
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );

      // Open the dialog
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      // Check badge tag
      expect(find.text('अभ्यासक्रम'), findsOneWidget);

      // Check title and description
      expect(find.text('पोलीस भरती अभ्यासक्रम तक्ता'), findsOneWidget);
      expect(find.text('मराठी व्याकरण, सामान्य ज्ञान, बुद्धिमत्ता व गणित'), findsOneWidget);

      // Check zoom hint
      expect(find.text('मोठे करण्यासाठी दोन बोटांनी झूम करा (Pinch to Zoom)'), findsOneWidget);

      // Check close button and tap to dismiss
      final closeButton = find.byIcon(Icons.close_rounded);
      expect(closeButton, findsOneWidget);

      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      // Dialog should be dismissed
      expect(find.text('पोलीस भरती अभ्यासक्रम तक्ता'), findsNothing);
    });
  });
}
