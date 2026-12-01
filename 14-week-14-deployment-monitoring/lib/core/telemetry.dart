import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Pembungkus tipis untuk Analytics dan Crashlytics.
///
/// Jika konfigurasi Firebase belum tersedia, event tetap dicatat di log
/// perangkat agar alur telemetry dapat diperiksa tanpa mengirim data.
class Telemetry {
  Telemetry._();

  static bool _firebaseReady = false;
  static final List<String> _events = <String>[];

  static bool get firebaseReady => _firebaseReady;

  static List<String> get events => List<String>.unmodifiable(_events);

  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      _firebaseReady = true;
      debugPrint('TELEMETRY_FIREBASE_READY');
    } catch (error) {
      _firebaseReady = false;
      debugPrint('TELEMETRY_FIREBASE_UNAVAILABLE $error');
    }

    if (const bool.fromEnvironment('SEND_TEST_CRASH')) {
      await recordNonFatal(
        StateError('Uji non-fatal Week 14'),
        StackTrace.current,
      );
    }
  }

  static Future<void> logEvent(
    String name, [
    Map<String, Object>? parameters,
  ]) async {
    final payload = parameters ?? const <String, Object>{};
    _events.add('$name $payload');
    debugPrint('TELEMETRY_EVENT name=$name parameters=$payload');

    if (!_firebaseReady) return;

    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (error) {
      debugPrint('TELEMETRY_EVENT_FAILED $error');
    }
  }

  static Future<void> recordNonFatal(Object error, StackTrace stack) async {
    debugPrint('TELEMETRY_NON_FATAL $error');
    if (!_firebaseReady) return;

    try {
      await FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        fatal: false,
      );
    } catch (failure) {
      debugPrint('TELEMETRY_NON_FATAL_FAILED $failure');
    }
  }

  @visibleForTesting
  static void resetForTest() {
    _firebaseReady = false;
    _events.clear();
  }
}
