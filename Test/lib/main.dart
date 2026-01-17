import 'dart:async';
import 'package:flutter/cupertino.dart';

import 'design/design.dart';
import 'state/app_state.dart';
import 'ui/main_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = await AppState.load();
  runApp(ArithmeticApp(state: state));
}

class ArithmeticApp extends StatefulWidget {
  final AppState state;
  const ArithmeticApp({super.key, required this.state});

  @override
  State<ArithmeticApp> createState() => _ArithmeticAppState();
}

class _ArithmeticAppState extends State<ArithmeticApp> {
  Timer? _pacedTimer;

  AppState get _state => widget.state;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void dispose() {
    _pacedTimer?.cancel();
    _state.dispose();
    super.dispose();
  }

  void _syncTimer() {
    _pacedTimer?.cancel();
    if (_state.mode == UsageMode.paced && !_state.paused) {
      _pacedTimer = Timer.periodic(_state.interval.duration, (_) {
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
