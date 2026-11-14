import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/features/community/presentation/widgets/user_profile_bottom_sheet.dart';

void main() {
  testWidgets('UserProfileBottomSheet renders profile in English and has no chat button', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: UserProfileBottomSheet(
              username: 'Rohan Patil',
              userId: '11111111-1111-1111-1111-111111111111',
              district: 'Pune',
              leagueTier: 'gold',
              streakDays: 14,
              totalXp: 3500,
              accuracyPercentage: 85,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify cadet identity
    expect(find.text('Rohan Patil'), findsOneWidget);
    expect(find.text('📍 Pune • Police Bharti Aspirant'), findsOneWidget);
    expect(find.text('GOLD LEAGUE'), findsOneWidget);
    expect(find.text('14 Days'), findsOneWidget);
    expect(find.text('Day Streak'), findsOneWidget);
    expect(find.text('3500 XP'), findsOneWidget);
    expect(find.text('Total XP'), findsOneWidget);
    expect(find.text('85%'), findsOneWidget);
    expect(find.text('Accuracy'), findsOneWidget);

    // Verify English subject bars
    expect(find.text('Strongest Subjects'), findsOneWidget);
    expect(find.text('Marathi Grammar & Vocabulary'), findsOneWidget);
    expect(find.text('Mental Ability & Reasoning'), findsOneWidget);

    // Verify Earned Badges in English
    expect(find.text('Earned Badges'), findsOneWidget);
    expect(find.text('🏆 Centurion'), findsOneWidget);

    // Verify strict constraint: NO CHAT OPTION
    expect(find.text('Chat'), findsNothing);
    expect(find.text('Message'), findsNothing);
    expect(find.text('DM'), findsNothing);
    expect(find.text('Send Message'), findsNothing);

    // Verify presence of Like and Cheer buttons
    expect(find.textContaining('Send Cheers'), findsOneWidget);
  });

  testWidgets('UserProfileBottomSheet displays edit profile CTA for logged-in user', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userStoreProvider.overrideWith(() => MockUserStore(
                const UserModel(
                  username: 'CurrentCadet',
                  avatarId: 'luffy.jpg',
                  selectedDistrict: 'Satara',
                  streakCount: 10,
                  totalXp: 2500,
                ),
              )),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: UserProfileBottomSheet(
              username: 'CurrentCadet',
              district: 'Satara',
              leagueTier: 'silver',
              streakDays: 10,
              totalXp: 2500,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify current user recognition
    expect(find.text('Your Cadet Profile'), findsOneWidget);
    expect(find.text('Edit Profile & Avatar'), findsOneWidget);

    // Like and Cheer buttons should NOT be shown to self
    expect(find.textContaining('Send Cheers'), findsNothing);
  });

  testWidgets('UserProfileBottomSheet sends cheer and handles repeat cheer gracefully', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: UserProfileBottomSheet(
              username: 'CadetAkash',
              district: 'Nashik',
              leagueTier: 'platinum',
              streakDays: 20,
              totalXp: 5000,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final cheerFinder = find.textContaining('Send Cheers');
    final scrollableFinder = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(cheerFinder, 50, scrollable: scrollableFinder);
    expect(cheerFinder, findsOneWidget);

    // Tap cheer button
    await tester.tap(cheerFinder);
    await tester.pumpAndSettle();

    // Now button text should show Cheered!
    expect(find.textContaining('Cheered!'), findsOneWidget);

    // Tapping it again should not crash or create duplicate cheers
    await tester.tap(find.textContaining('Cheered!'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cheered!'), findsOneWidget);
  });
}

class MockUserStore extends UserStore {
  final UserModel _initial;
  MockUserStore(this._initial);

  @override
  UserModel build() => _initial;
}
