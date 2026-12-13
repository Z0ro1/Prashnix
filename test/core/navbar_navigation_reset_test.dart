import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/core/navigation/app_router.dart';
import 'package:prashnix/features/community/presentation/widgets/user_profile_bottom_sheet.dart';
import 'package:prashnix/features/profile/presentation/providers/settings_provider.dart';

class _EnSettingsNotifier extends SettingsNotifier {
  @override
  SettingsState build() => const SettingsState(appLanguage: 'en');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('branchNavigatorKeys list contains all 5 main app branches', () {
    expect(branchNavigatorKeys.length, equals(5));
    expect(branchNavigatorKeys, contains(homeNavigatorKey));
    expect(branchNavigatorKeys, contains(mistakesNavigatorKey));
    expect(branchNavigatorKeys, contains(leagueNavigatorKey));
    expect(branchNavigatorKeys, contains(weeklyNavigatorKey));
    expect(branchNavigatorKeys, contains(profileNavigatorKey));
  });

  testWidgets('UserProfileBottomSheet renders smoothly with cadet profile and stats', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(() => _EnSettingsNotifier()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  UserProfileBottomSheet.show(
                    context,
                    userId: 'cadet-123',
                    username: 'Cadet Ramesh Patil',
                    leagueTier: 'gold',
                    district: 'Satara',
                    streakDays: 14,
                    totalXp: 1850,
                    accuracyPercentage: 88,
                  );
                },
                child: const Text('Open Profile'),
              ),
            ),
          ),
        ),
      ),
    );

    // Tap to open sheet
    await tester.tap(find.text('Open Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Verify cadet name and details are rendered
    expect(find.text('Cadet Ramesh Patil'), findsOneWidget);
    expect(find.text('Silver League'), findsOneWidget);
    expect(find.text('14 Days'), findsOneWidget);
    expect(find.text('1850 XP'), findsOneWidget);
    expect(find.text('88%'), findsOneWidget);
  });
}
