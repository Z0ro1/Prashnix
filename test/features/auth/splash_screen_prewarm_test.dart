import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prashnix/features/auth/presentation/screens/splash_screen.dart';
import 'package:prashnix/core/navigation/app_router.dart';
import 'package:prashnix/features/skill_tree/presentation/providers/skill_tree_provider.dart';

class TestRouterNotifier extends RouterNotifier {
  TestRouterNotifier(super.ref);

  @override
  Future<bool> checkIsOnboarded(String userId) async => true;
}

void main() {
  testWidgets('SplashScreen renders neon charging bar and status text', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SplashScreen(),
        ),
      ),
    );

    // Initial frame check
    expect(find.text('PRASHNIX'), findsOneWidget);
    expect(find.text('सत्र सुरू करत आहे...'), findsOneWidget);

    // Advance time slightly to let animation breathe
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(SplashScreen), findsOneWidget);
  });
}
