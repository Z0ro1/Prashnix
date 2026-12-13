import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/features/onboarding/presentation/screens/walkthrough_screen.dart';
import 'package:prashnix/features/skill_tree/presentation/components/prashnix_stats_bar.dart';
import 'package:prashnix/core/widgets/xp_lightning_icon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel sqfliteChannel = MethodChannel('com.tekartik.sqflite');
  const MethodChannel pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (MethodCall methodCall) async {
      return '/mock/path';
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(sqfliteChannel, (MethodCall methodCall) async {
      if (methodCall.method == 'openDatabase') return 1;
      if (methodCall.method == 'insert') return 1;
      if (methodCall.method == 'query') return <Map<String, dynamic>>[];
      return null;
    });
  });

  testWidgets('PrashnixStatsBar renders vector icons and community button without overflow', (tester) async {
    // Test on small screen width (320px) to verify zero overflow guarantee
    tester.view.physicalSize = const Size(320 * 2.0, 600 * 2.0);
    tester.view.devicePixelRatio = 2.0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: PrashnixStatsBar(
            streakDays: 7,
            gems: 9999,
            hearts: 5,
            onCommunityTap: () {},
            onStreakTap: () {},
            onGemsTap: () {},
            onHeartsTap: () {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify vector icons are present
    expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
    expect(find.byType(XpLightningIcon), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    // Community button commented out for Community v2
    expect(find.byIcon(Icons.forum_rounded), findsNothing);

    // Verify stat values
    expect(find.text('7'), findsOneWidget);
    expect(find.text('9999'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);

    // Verify NO overflow errors occurred
    expect(tester.takeException(), isNull);

    // Reset view
    addTearDown(() => tester.view.resetPhysicalSize());
  });

  testWidgets('PrashnixStatsBar aligns all 3 stats to the right without overlap on extreme numbers', (tester) async {
    tester.view.physicalSize = const Size(320 * 2.0, 600 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Normal values: right-aligned verification
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: PrashnixStatsBar(
            streakDays: 7,
            gems: 260,
            hearts: 5,
            onStreakTap: () {},
            onGemsTap: () {},
            onHeartsTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final streakIconRect = tester.getRect(find.byIcon(Icons.local_fire_department_rounded));
    final xpIconRect = tester.getRect(find.byType(XpLightningIcon));
    final heartsTextRect = tester.getRect(find.text('5'));

    // All 3 items are right-aligned (smaller gap on right than left), in order, cleanly separated
    expect(streakIconRect.left, greaterThan(320.0 - heartsTextRect.right));
    expect(streakIconRect.right, lessThan(xpIconRect.left));
    expect(xpIconRect.right, lessThan(heartsTextRect.left));
    expect(heartsTextRect.right, lessThanOrEqualTo(320.0));
    expect(tester.takeException(), isNull);

    // Highest possible values on narrow 320px screen: zero overlap and zero overflow
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: PrashnixStatsBar(
            streakDays: 999999,
            gems: 999999999,
            hearts: 99999,
            onStreakTap: () {},
            onGemsTap: () {},
            onHeartsTap: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final maxStreakTextRect = tester.getRect(find.text('999999'));
    final maxXpIconRect = tester.getRect(find.byType(XpLightningIcon));
    final maxXpTextRect = tester.getRect(find.text('999999999'));
    final maxHeartsIconRect = tester.getRect(find.byIcon(Icons.favorite_rounded));
    final maxHeartsTextRect = tester.getRect(find.text('99999'));

    expect(maxStreakTextRect.right, lessThan(maxXpIconRect.left));
    expect(maxXpTextRect.right, lessThan(maxHeartsIconRect.left));
    expect(maxHeartsTextRect.right, lessThanOrEqualTo(320.0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('WalkthroughScreen renders step 0 with language selection and advances on choice', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: WalkthroughScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify initial Step 0 with Inspector Shinde greeting
    expect(find.textContaining('जय हिंद, भावी अधिकाऱ्यांनो!'), findsOneWidget);
    expect(find.text('🚩 मराठी'), findsOneWidget);
    expect(find.text('🌐 English'), findsOneWidget);
    expect(find.text('वगळा'), findsOneWidget);

    // Tap English option to advance to Step 1 in English
    await tester.tap(find.text('🌐 English'));
    await tester.pumpAndSettle();

    // Verify Step 1 is in English
    expect(find.text('MISSION: KHAKI UNIFORM'), findsOneWidget);
    expect(find.textContaining('Maharashtra Police Official PYQ Papers'), findsOneWidget);
    expect(find.text('SKIP'), findsOneWidget);
    expect(find.text('Continue ➔'), findsOneWidget);
  });

  testWidgets('WalkthroughScreen advances through steps and completes on final step', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: WalkthroughScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Select Marathi (default) and advance to step 1
    await tester.tap(find.text('🚩 मराठी'));
    await tester.pumpAndSettle();
    expect(find.text('मिशन: खाकी वर्दी'), findsOneWidget);

    // Step 1 -> Step 2
    await tester.tap(find.text('पुढे ➔'));
    await tester.pumpAndSettle();
    expect(find.text('रोडमॅप सिस्टीम'), findsOneWidget);

    // Step 2 -> Step 3
    await tester.tap(find.text('पुढे ➔'));
    await tester.pumpAndSettle();
    expect(find.text('हार्ट्स आणि ऊर्जा'), findsOneWidget);

    // Step 3 -> Step 4
    await tester.tap(find.text('पुढे ➔'));
    await tester.pumpAndSettle();
    expect(find.text('खाकीची शिस्त'), findsOneWidget);

    // Step 4 -> Step 5
    await tester.tap(find.text('पुढे ➔'));
    await tester.pumpAndSettle();
    expect(find.text('लीग व साप्ताहिक परीक्षा'), findsOneWidget);

    // Step 5 -> Step 6 (Final CTA)
    await tester.tap(find.text('पुढे ➔'));
    await tester.pumpAndSettle();
    expect(find.text('अभिनंदन कॅडेट!'), findsOneWidget);
    expect(find.text('मिशन सुरू करा! 🚀'), findsOneWidget);
  });
}
