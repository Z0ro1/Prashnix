import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:prashnix/core/database/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  databaseFactory = databaseFactorySqflitePlugin;

  const MethodChannel pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  const MethodChannel sqfliteChannel = MethodChannel('com.tekartik.sqflite');

  int openCount = 0;

  setUp(() {
    openCount = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (MethodCall methodCall) async {
      if (methodCall.method == 'getApplicationDocumentsDirectory') {
        return '/mock/documents';
      }
      return null;
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(sqfliteChannel, (MethodCall methodCall) async {
      if (methodCall.method == 'openDatabase') {
        openCount++;
        // Simulate a small async I/O delay so concurrent callers overlap
        await Future.delayed(const Duration(milliseconds: 50));
        return 1; // database id
      }
      if (methodCall.method == 'closeDatabase') {
        return null;
      }
      if (methodCall.method == 'execute' || methodCall.method == 'query') {
        return [];
      }
      return null;
    });
  });

  tearDown(() async {
    await DatabaseService().close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(sqfliteChannel, null);
  });

  group('DatabaseService Concurrency and Race Condition Tests', () {
    test('Concurrent callers await the single openDatabase future without race conditions', () async {
      // 10 concurrent requests at the exact same instant
      final futures = List.generate(10, (_) => DatabaseService().database);
      final results = await Future.wait(futures);

      expect(results.length, 10);
      // Verify that openDatabase was called exactly ONCE despite 10 concurrent requests
      expect(openCount, 1);
      final firstDb = results.first;
      for (final db in results) {
        expect(identical(db, firstDb), isTrue);
      }
    });

    test('close() safely resets the memoized future allowing clean re-open', () async {
      await DatabaseService().database;
      expect(openCount, 1);

      await DatabaseService().close();

      // Opening again triggers a clean new open
      await DatabaseService().database;
      expect(openCount, 2);
    });
  });
}
