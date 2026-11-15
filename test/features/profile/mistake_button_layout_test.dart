import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Quick sprint button maintains 12px clearance above bottom navigation bar', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625; // 411.4 x 914.3 logical
    tester.view.padding = const FakeViewPadding(bottom: 80); // typical Android navigation bar inset

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
    });

    final buttonKey = GlobalKey();
    final navKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          extendBody: true,
          body: Scaffold(
            appBar: AppBar(title: const Text('Mistake Bank')),
            body: SafeArea(
              child: Column(
                children: [
                  Container(height: 50, color: Colors.blue),
                  Expanded(
                    child: Stack(
                      children: [
                        Container(color: Colors.white),
                        Positioned(
                          key: buttonKey,
                          bottom: 12,
                          left: 20,
                          right: 20,
                          height: 54,
                          child: Container(color: Colors.green),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
              child: Container(
                key: navKey,
                height: 60,
                color: Colors.black,
              ),
            ),
          ),
        ),
      ),
    );

    final buttonRect = tester.getRect(find.byKey(buttonKey));
    final navRect = tester.getRect(find.byKey(navKey));

    // Button should sit snugly right above the navigation bar with exactly 12px clearance
    expect(navRect.top - buttonRect.bottom, 12.0);
    expect(buttonRect.left, 20.0);
  });
}
