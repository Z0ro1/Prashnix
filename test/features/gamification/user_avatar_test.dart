import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/features/gamification/presentation/widgets/user_avatar.dart';

void main() {
  group('UserAvatar resolver & assets', () {
    test('availableAvatars matches exact files in assets/avatars directory', () {
      final dir = Directory('assets/avatars');
      expect(dir.existsSync(), isTrue);

      final diskFiles = dir
          .listSync()
          .whereType<File>()
          .map((f) => f.uri.pathSegments.last)
          .toList()
        ..sort();
      final configured = List<String>.from(UserAvatar.availableAvatars)..sort();

      expect(configured, equals(diskFiles));
      expect(configured.length, 8);
      for (final file in configured) {
        expect(file.endsWith('.webp'), isTrue);
      }
    });

    test('resolveAvatarPath resolves all 8 canonical filenames and case/extension variants', () {
      for (final file in UserAvatar.availableAvatars) {
        expect(UserAvatar.resolveAvatarPath(file), 'assets/avatars/$file');
        final stem = file.replaceFirst('.webp', '');
        expect(UserAvatar.resolveAvatarPath(stem.toUpperCase()), 'assets/avatars/$file');
        expect(UserAvatar.resolveAvatarPath('$stem.png'), 'assets/avatars/$file');
      }
    });

    test('resolveAvatarPath maps legacy & unknown identifiers safely to valid assets', () {
      final validPaths = UserAvatar.availableAvatars.map((f) => 'assets/avatars/$f').toSet();

      expect(validPaths.contains(UserAvatar.resolveAvatarPath('old_avatar.jpg')), isTrue);
      expect(validPaths.contains(UserAvatar.resolveAvatarPath('assets/avatars/old_avatar.jpg')), isTrue);
      expect(UserAvatar.resolveAvatarPath('old_avatar.jpg'), UserAvatar.resolveAvatarPath('OLD_AVATAR.JPG'));
      expect(UserAvatar.resolveAvatarPath('avatar_01'), 'assets/avatars/Shlok.webp');
      expect(UserAvatar.resolveAvatarPath('avatar_08'), 'assets/avatars/Nandini.webp');
      expect(UserAvatar.resolveAvatarPath(null), 'assets/avatars/Shlok.webp');
      expect(UserAvatar.resolveAvatarPath(''), 'assets/avatars/Shlok.webp');
      expect(validPaths.contains(UserAvatar.resolveAvatarPath('unknown_xyz')), isTrue);
    });

    testWidgets('UserAvatar renders local WebP avatar without throwing', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: UserAvatar(
              avatarId: 'karan.webp',
              username: 'Karan',
              size: 48,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UserAvatar), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    });
  });
}
