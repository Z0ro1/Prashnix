import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/core/services/crashlytics_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CrashlyticsService Tests', () {
    test('CrashlyticsService provides singleton instance', () {
      final s1 = CrashlyticsService();
      final s2 = CrashlyticsService();
      expect(identical(s1, s2), isTrue);
    });

    test('recordFlutterError handles error details gracefully when offline/uninitialized', () {
      final service = CrashlyticsService();
      final details = FlutterErrorDetails(
        exception: Exception('Test Flutter Error'),
        stack: StackTrace.current,
        library: 'prashnix test',
      );

      // Should not throw even before Firebase is initialized in test environment
      expect(() => service.recordFlutterError(details), returnsNormally);
    });

    test('recordAsyncError handles unhandled platform errors gracefully', () {
      final service = CrashlyticsService();
      expect(
        () => service.recordAsyncError(
          Exception('Async Error'),
          StackTrace.current,
          fatal: true,
        ),
        returnsNormally,
      );
    });

    test('testNonFatalError runs gracefully without crashing app', () async {
      final service = CrashlyticsService();
      await expectLater(service.testNonFatalError(), completes);
    });

    test('testCrash throws StateError when called in uninitialized test environment', () {
      final service = CrashlyticsService();
      expect(
        () => service.testCrash(),
        throwsA(isA<StateError>()),
      );
    });
  });
}
