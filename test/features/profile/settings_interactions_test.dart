import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/features/profile/presentation/screens/settings_screen.dart';

void main() {
  testWidgets('SettingsScreen opens Bug Report / Feedback bottom sheet when tapped', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );

    expect(find.text('Settings'), findsOneWidget);

    // Scroll until tile is visible
    await tester.scrollUntilVisible(find.text('Report a Bug / Feedback'), 120);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 80));
    await tester.pumpAndSettle();

    // Tap Report a Bug / Feedback
    await tester.tap(find.text('Report a Bug / Feedback'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Bottom sheet should appear with category chips and textfield
    expect(find.text('Report a Bug or Feedback'), findsOneWidget);
    expect(find.text('UI Bug'), findsOneWidget);
    expect(find.text('SUBMIT FEEDBACK'), findsOneWidget);
  });

  testWidgets('SettingsScreen opens Help Center & FAQ modal when tapped', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );

    // Scroll until tile is visible
    await tester.scrollUntilVisible(find.text('Help Center'), 200);
    await tester.pumpAndSettle();

    // Tap Help Center
    await tester.tap(find.text('Help Center'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Modal should appear with FAQ header and close button
    expect(find.text('Help Center & FAQ'), findsOneWidget);
    expect(find.text('CLOSE'), findsOneWidget);
  });

  testWidgets('SettingsScreen opens Log Out confirmation dialog when tapped', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );

    // Scroll until tile is visible
    await tester.scrollUntilVisible(find.text('Log Out'), 200);
    await tester.pumpAndSettle();

    // Tap Log Out
    await tester.tap(find.text('Log Out'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Dialog should ask for confirmation
    expect(find.text('Log Out?'), findsOneWidget);
    expect(find.text('CANCEL'), findsOneWidget);
  });
}
