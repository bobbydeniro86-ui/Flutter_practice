import 'dart:async';
import 'package:flutter/cupertino.dart';

import 'design/design.dart';
import 'state/app_state.dart';
import 'ui/main_screen.dart';

Future<void> main() async {
  // Catch all Flutter framework errors
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exception}\n${details.stack}');
  };

  // Catch all async errors not caught elsewhere
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      final state = await AppState.load();
      runApp(ArithmeticApp(state: state));
    },
    (error, stack) {
      debugPrint('Uncaught error: $error\n$stack');
    },
  );
}

class ArithmeticApp extends StatefulWidget {
  final AppState state;
  const ArithmeticApp({super.key, required this.state});

  @override
  State<ArithmeticApp> createState() => _ArithmeticAppState();
}

class _ArithmeticAppState extends State<ArithmeticApp> {
  Timer? _pacedTimer;
  bool _disposed = false;

  AppState get _state => widget.state;

  @override
  void initState() {
    super.initState();
    // Listen for state changes to resync timer when paused state changes
    _state.addListener(_onStateChanged);
    _syncTimer();
  }

  @override
  void dispose() {
    _disposed = true;
    _pacedTimer?.cancel();
    _pacedTimer = null;
    _state.removeListener(_onStateChanged);
    // Note: Don't dispose _state here - it's owned by the widget
    super.dispose();
  }

  void _onStateChanged() {
    if (_disposed || !mounted) return;
    // Resync timer when pause state changes
    _syncTimer();
  }

  void _syncTimer() {
    if (_disposed) return;
    _pacedTimer?.cancel();
    _pacedTimer = null;
    if (_state.mode == UsageMode.paced && !_state.paused) {
      _pacedTimer = Timer.periodic(_state.interval.duration, (_) {
        if (_disposed || _state.isDisposed) return;
        _state.advance();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: Design.primaryText,
        scaffoldBackgroundColor: Design.background,
        textTheme: const CupertinoTextThemeData(
          textStyle: TextStyle(
            color: Design.primaryText,
            fontSize: 18,
            height: 1.1,
          ),
        ),
      ),
      home: InheritedAppState(
        state: _state,
        onTickConfigChanged: _syncTimer,
        child: const MainScreen(),
      ),
    );
  }
}
