import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/core/widgets/component_error_boundary.dart';

void main() {
  group('ComponentErrorBoundary Widget Tests', () {
    testWidgets('renders child normally when no error occurs', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ComponentErrorBoundary(
              componentName: 'TestCard',
              child: Text('Normal Content'),
            ),
          ),
        ),
      );

      expect(find.text('Normal Content'), findsOneWidget);
      expect(find.text('पुन्हा प्रयत्न करा'), findsNothing);
    });

    testWidgets('catches error thrown in builder and displays fallback UI', (WidgetTester tester) async {
      bool shouldThrow = true;
      int retryCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return ComponentErrorBoundary(
                  componentName: 'HeatmapSection',
                  onRetry: () {
                    retryCount++;
                    setState(() {
                      shouldThrow = false;
                    });
                  },
                  builder: (context) {
                    if (shouldThrow) {
                      throw StateError('Simulated crash');
                    }
                    return const Text('Recovered Content');
                  },
                );
              },
            ),
          ),
        ),
      );

      // Fallback card should be displayed instead of crashing
      expect(find.text('या विभागात त्रुटी आली (HeatmapSection)'), findsOneWidget);
      expect(find.text('पुन्हा प्रयत्न करा'), findsOneWidget);
      expect(find.text('Recovered Content'), findsNothing);

      // Tap Retry
      await tester.tap(find.text('पुन्हा प्रयत्न करा'));
      await tester.pumpAndSettle();

      expect(retryCount, 1);
      expect(find.text('Recovered Content'), findsOneWidget);
      expect(find.text('पुन्हा प्रयत्न करा'), findsNothing);
    });

    testWidgets('uses custom fallbackBuilder when provided', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ComponentErrorBoundary(
              componentName: 'CustomBoundary',
              fallbackBuilder: (context, error, retry) {
                return Container(
                  key: const ValueKey('custom_fallback'),
                  child: Text('Custom Error: $error'),
                );
              },
              builder: (context) {
                throw Exception('Custom simulated failure');
              },
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('custom_fallback')), findsOneWidget);
      expect(find.textContaining('Custom simulated failure'), findsOneWidget);
    });

    testWidgets('SafeErrorFallbackWidget renders cleanly without crash', (WidgetTester tester) async {
      final details = FlutterErrorDetails(
        exception: Exception('Global build crash'),
        library: 'widgets',
        context: ErrorDescription('during layout'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SafeErrorFallbackWidget(details: details),
          ),
        ),
      );

      expect(find.text('काहीतरी चूक झाली (लोडिंग त्रुटी)'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });
  });
}
