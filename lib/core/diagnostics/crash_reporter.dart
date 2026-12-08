import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Sends uncaught and selected caught errors to Firebase Crashlytics.
///
/// Stays a no-op until [install] runs (desktop, tests, or Firebase missing),
/// so callers can report errors without checking the platform.
class CrashReporter {
  CrashReporter._();

  static bool _enabled = false;

  /// Turns on collection and installs the global Flutter and platform error
  /// handlers. Call once, right after `Firebase.initializeApp`.
  ///
  /// Debug builds keep the default console handlers and send nothing.
  static Future<void> install() async {
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
    if (kDebugMode) return;

    _enabled = true;
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  }

  /// Records a caught error that the app recovered from (non-fatal).
  static void recordNonFatal(Object error, StackTrace stack, {String? reason}) {
    debugPrint('[CrashReporter] ${reason ?? 'non-fatal'}: $error');
    if (!_enabled) return;
    FirebaseCrashlytics.instance.recordError(error, stack, reason: reason);
  }
}
