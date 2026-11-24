import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import '../config/firebase_options.dart';

/// Centralized service managing Firebase Core and Firebase Crashlytics telemetry.
class CrashlyticsService {
  static final CrashlyticsService _instance = CrashlyticsService._internal();
  factory CrashlyticsService() => _instance;
  CrashlyticsService._internal();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  /// Initializes Firebase and Crashlytics alongside Supabase.
  Future<void> initialize() async {
    try {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      } catch (optionsError) {
        // Fallback to default platform initialization if already configured via google-services.json
        debugPrint('[CrashlyticsService] Options init fallback: $optionsError');
        await Firebase.initializeApp();
      }

      if (!kIsWeb) {
        // Automatically send unhandled fatal/non-fatal crashes
        await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      }

      _isInitialized = true;
      debugPrint('[CrashlyticsService] Firebase & Crashlytics initialized successfully.');
    } catch (e) {
      debugPrint('[CrashlyticsService] Initialization error (running in resilient offline mode): $e');
    }
  }

  /// Records Flutter framework errors (e.g., widget build / layout crashes).
  void recordFlutterError(FlutterErrorDetails details) {
    if (!_isInitialized) return;
    try {
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    } catch (e) {
      debugPrint('[CrashlyticsService] Error recording Flutter fatal error: $e');
    }
  }

  /// Records asynchronous platform / background dispatcher errors.
  void recordAsyncError(Object error, StackTrace stack, {bool fatal = true}) {
    if (!_isInitialized) return;
    try {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: fatal);
    } catch (e) {
      debugPrint('[CrashlyticsService] Error recording async error: $e');
    }
  }

  /// Adds custom key-value metadata for the current session.
  Future<void> setCustomKey(String key, Object value) async {
    if (!_isInitialized) return;
    try {
      await FirebaseCrashlytics.instance.setCustomKey(key, value);
    } catch (e) {
      debugPrint('[CrashlyticsService] Error setting custom key: $e');
    }
  }

  /// Attaches custom user ID for breadcrumbs and issue grouping.
  Future<void> setUserId(String userId) async {
    if (!_isInitialized) return;
    try {
      await FirebaseCrashlytics.instance.setUserIdentifier(userId);
    } catch (e) {
      debugPrint('[CrashlyticsService] Error setting user ID: $e');
    }
  }

  /// Triggers an intentional test crash for verifying Firebase Console integration.
  void testCrash() {
    debugPrint('[CrashlyticsService] Triggering intentional test crash via FirebaseCrashlytics.instance.crash()...');
    if (_isInitialized) {
      FirebaseCrashlytics.instance.setCustomKey('test_crash_timestamp', DateTime.now().toIso8601String());
      FirebaseCrashlytics.instance.log('User initiated test crash from Prashnix settings screen');
      FirebaseCrashlytics.instance.crash();
    } else {
      throw StateError('Intentional Prashnix Test Crash (Firebase not initialized in this environment)');
    }
  }

  /// Triggers an intentional non-fatal error report for verification without crashing the app.
  Future<void> testNonFatalError() async {
    debugPrint('[CrashlyticsService] Recording intentional non-fatal test error...');
    if (_isInitialized) {
      await FirebaseCrashlytics.instance.setCustomKey('test_non_fatal_timestamp', DateTime.now().toIso8601String());
      await FirebaseCrashlytics.instance.log('User initiated non-fatal test error from Prashnix settings screen');
      await FirebaseCrashlytics.instance.recordError(
        Exception('Prashnix Non-Fatal Test Exception for Firebase Crashlytics verification'),
        StackTrace.current,
        reason: 'Manual diagnostic verification from Settings',
        fatal: false,
      );
    } else {
      debugPrint('[CrashlyticsService] Simulated Non-Fatal Test Error recorded.');
    }
  }
}
