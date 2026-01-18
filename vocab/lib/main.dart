import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'src/app.dart';
export 'src/app.dart';

/// Global error handler for uncaught Flutter framework errors
void _handleFlutterError(FlutterErrorDetails details) {
  if (kDebugMode) {
    // In debug mode, print to console
    FlutterError.dumpErrorToConsole(details);
  } else {
    // In release mode, log silently (could send to crash reporting)
    debugPrint('Flutter error: ${details.exceptionAsString()}');
  }
}

/// Global error handler for uncaught async errors
void _handlePlatformError(Object error, StackTrace stack) {
  if (kDebugMode) {
    debugPrint('Uncaught async error: $error');
    debugPrint('Stack trace: $stack');
  }
}

void main() {
  // Ensure Flutter bindings are initialized before any async work
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set up global Flutter error handler
  FlutterError.onError = _handleFlutterError;
  
  // Handle errors that escape the Flutter framework (async errors)
  PlatformDispatcher.instance.onError = (error, stack) {
    _handlePlatformError(error, stack);
    return true; // Prevent app crash
  };
  
  // Run app in guarded zone for additional safety
  runZonedGuarded(
    () => runApp(const VocabTrainerApp()),
    (error, stack) {
      _handlePlatformError(error, stack);
    },
  );
}