import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('inspect community input area geometry', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625; // 411.4 x 914.3 logical
    tester.view.padding = const FakeViewPadding(bottom: 80); // ~30.48 logical bottom inset

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
    });

    final inputKey = GlobalKey();
    final pinkKey = GlobalKey();
    final navKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          extendBody: true,
          body: Scaffold(
            appBar: AppBar(title: const Text('Police Community')),
            body: Column(
              children: [
                Expanded(child: Container(color: Colors.blue)),
                Builder(
                  builder: (context) {
                    final mq = MediaQuery.of(context);
                    debugPrint('Inside inner builder: padding=$mq.padding, viewInsets=$mq.viewInsets');
                    final bottomNavClearance = MediaQuery.of(context).padding.bottom + 12.0;
                    return Container(
                      key: inputKey,
                      padding: EdgeInsets.only(
                        left: 12,
                        right: 12,
                        top: 8,
                        bottom: bottomNavClearance,
                      ),
                      color: Colors.white,
                      child: Container(
                        key: pinkKey,
                        height: 48,
                        color: Colors.pink,
                      ),
                    );
                  },
                ),
              ],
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

    final inputRect = tester.getRect(find.byKey(inputKey));
    final pinkRect = tester.getRect(find.byKey(pinkKey));
    final navRect = tester.getRect(find.byKey(navKey));
    final screenSize = tester.view.physicalSize / tester.view.devicePixelRatio;

    debugPrint('Screen logical height: ${screenSize.height}');
    debugPrint('Nav Rect: $navRect');
    debugPrint('Input Container Rect: $inputRect');
    debugPrint('Pink (Send Button/Text Field) Rect: $pinkRect');
    final gap = navRect.top - pinkRect.bottom;
    debugPrint('Gap between Pink bottom and Nav top: $gap');

    // Verify snug gap above floating navigation bar
    expect(gap, closeTo(12.0, 0.01));
  });
}
