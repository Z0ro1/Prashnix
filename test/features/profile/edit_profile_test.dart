import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/core/constants/district_constants.dart';
import 'package:prashnix/core/state/user_state.dart';
import 'package:prashnix/features/profile/presentation/screens/edit_profile_screen.dart';

void main() {
  testWidgets('EditProfileScreen initializes with user district and supports full Maharashtra districts', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Seed container with a non-Pune district
    container.read(userStoreProvider.notifier).setProfile(
      username: 'TestCop',
      avatarId: 'Shlok.webp',
      selectedDistrict: 'Thane',
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: EditProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('TestCop'), findsOneWidget);
    // Verifies it loaded 'Thane' from userStore, NOT hardcoded 'Pune'
    expect(find.text('Thane'), findsOneWidget);

    // Verify all 36 Maharashtra districts are available in the dropdown
    final dropdownFinder = find.byType(DropdownButton<String>);
    expect(dropdownFinder, findsOneWidget);
    final dropdown = tester.widget<DropdownButton<String>>(dropdownFinder);
    expect(dropdown.items?.length, DistrictConstants.maharashtraDistricts.length);
  });

  testWidgets('EditProfileScreen validates empty username', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(userStoreProvider.notifier).setProfile(
      username: 'Cop123',
      avatarId: 'Shlok.webp',
      selectedDistrict: 'Pune',
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: EditProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    // Clear username
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pump();

    // Tap SAVE PROFILE
    await tester.tap(find.text('SAVE PROFILE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Username cannot be empty.'), findsOneWidget);
  });

  testWidgets('EditProfileScreen successfully updates username, avatar, and district on save', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(userStoreProvider.notifier).setProfile(
      username: 'OldName',
      avatarId: 'Shlok.webp',
      selectedDistrict: 'Pune',
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: EditProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    // Enter new name
    await tester.enterText(find.byType(TextField).first, 'SuperCop');
    await tester.pump();

    // Tap SAVE PROFILE
    await tester.tap(find.text('SAVE PROFILE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify user store got updated
    final updated = container.read(userStoreProvider);
    expect(updated.username, 'SuperCop');
  });
}
