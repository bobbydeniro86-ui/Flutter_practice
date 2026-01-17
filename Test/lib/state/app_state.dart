import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../generator/expression.dart';
import '../generator/expression_generator.dart';

enum UsageMode { manual, paced }

enum SolutionMode { none, briefFade }

class PaceInterval {
  final Duration duration;
  const PaceInterval(this.duration);

  static const PaceInterval s050 = PaceInterval(Duration(milliseconds: 500));
  static const PaceInterval s100 = PaceInterval(Duration(milliseconds: 1000));
  static const PaceInterval s150 = PaceInterval(Duration(milliseconds: 1500));
  static const PaceInterval s200 = PaceInterval(Duration(milliseconds: 2000));
}

class InheritedAppState extends InheritedWidget {
  final AppState state;
  final VoidCallback onTickConfigChanged;

  const InheritedAppState({
    super.key,
    required this.state,
    required this.onTickConfigChanged,
    required super.child,
  });

  static InheritedAppState of(BuildContext context) {
    final InheritedAppState? result = context.dependOnInheritedWidgetOfExactType<InheritedAppState>();
    assert(result != null, 'No InheritedAppState found in context');
    return result!;
  }

  @override
  bool updateShouldNotify(covariant InheritedAppState oldWidget) => state != oldWidget.state;
}

class AppState extends ChangeNotifier {
  static const _keyMode = 'mode';
  static const _keyIntervalMs = 'interval_ms';
  static const _keyOperators = 'operators';
  static const _keyADigits = 'a_digits';
  static const _keyBDigits = 'b_digits';
  static const _keySameRange = 'same_range';
  static const _keySubtractionNonNegative = 'subtraction_non_negative';
  static const _keySolutionMode = 'solution_mode';
  static const _keySolutionFadeMs = 'solution_fade_ms';

  UsageMode mode = UsageMode.manual;
  bool paused = false;
  PaceInterval interval = PaceInterval.s100;

  // Settings
  final Set<Operator> operators = {Operator.add};
  Set<DigitSize> aDigits = {DigitSize.d2};
  Set<DigitSize> bDigits = {DigitSize.d2};
  bool sameRange = false;
  bool subtractionNonNegative = false;
  SolutionMode solutionMode = SolutionMode.none;
  Duration solutionFade = const Duration(milliseconds: 100);

  // Current
  final ExpressionGenerator _gen = ExpressionGenerator();
  Expression? _current;
  Expression? _previous;
  bool _showingSolution = false;
  Timer? _solutionTimer;

  Expression? get current => _current;
  Expression? get previous => _previous;
  bool get showingSolution => _showingSolution;

  static Future<AppState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final state = AppState();
    state._restoreFromPrefs(prefs);
    state.generateInitial();
    return state;
  }

  void generateInitial() {
    _current = _gen.next(_cfg());
    notifyListeners();
  }

  void advance() {
    if (solutionMode == SolutionMode.briefFade && _current != null) {
      _previous = _current;
      _showingSolution = true;
      notifyListeners();
      _solutionTimer?.cancel();
      _solutionTimer = Timer(solutionFade, () {
        _showingSolution = false;
        _current = _gen.next(_cfg());
        notifyListeners();
      });
    } else {
      _current = _gen.next(_cfg());
      notifyListeners();
    }
  }

  void refreshAfterSettings() {
    _solutionTimer?.cancel();
    _showingSolution = false;
    _previous = null;
    _current = _gen.next(_cfg());
    notifyListeners();
  }

  void togglePauseByTwoFingerTap() {
    if (mode == UsageMode.paced) {
      paused = !paused;
      notifyListeners();
    }
  }

  void setMode(UsageMode m) {
    mode = m;
    paused = false;
    notifyListeners();
    unawaited(_persist());
  }

  void setInterval(PaceInterval i) {
    interval = i;
    notifyListeners();
    unawaited(_persist());
  }

  void setOperators(Set<Operator> ops) {
    if (ops.isEmpty) {
      operators
        ..clear()
        ..addAll({Operator.add, Operator.subtract, Operator.multiply, Operator.divide});
    } else {
      operators
        ..clear()
        ..addAll(ops);
    }
    notifyListeners();
    unawaited(_persist());
  }

  void setADigits(Set<DigitSize> sizes) {
    aDigits = sizes;
    notifyListeners();
    unawaited(_persist());
  }

  void setBDigits(Set<DigitSize> sizes) {
    bDigits = sizes;
    notifyListeners();
    unawaited(_persist());
  }

  void setSameRange(bool value) {
    sameRange = value;
    notifyListeners();
    unawaited(_persist());
  }

  void setSubtractionNonNegative(bool value) {
    subtractionNonNegative = value;
    notifyListeners();
    unawaited(_persist());
  }

  void setSolutionMode(SolutionMode m) {
    solutionMode = m;
    notifyListeners();
    unawaited(_persist());
  }

  void setSolutionFade(Duration d) {
    solutionFade = d;
    notifyListeners();
    unawaited(_persist());
  }

  GeneratorConfig _cfg() => GeneratorConfig(
        operators: operators,
        aDigits: aDigits,
        bDigits: bDigits,
        sameRange: sameRange,
        subtractionNonNegative: subtractionNonNegative,
        showSolutionFade: solutionMode == SolutionMode.briefFade,
      );

  void _restoreFromPrefs(SharedPreferences prefs) {
    final storedMode = prefs.getInt(_keyMode);
    if (storedMode != null && storedMode >= 0 && storedMode < UsageMode.values.length) {
      mode = UsageMode.values[storedMode];
    }

    final intervalMs = prefs.getInt(_keyIntervalMs);
    interval = _intervalFromMillis(intervalMs);

    final storedOps = _decodeEnumList(prefs.getStringList(_keyOperators), Operator.values);
    if (storedOps.isNotEmpty) {
      operators
        ..clear()
        ..addAll(storedOps);
    }

    final storedADigits = _decodeEnumList(prefs.getStringList(_keyADigits), DigitSize.values);
    if (storedADigits.isNotEmpty) {
      aDigits = storedADigits.toSet();
    }

    final storedBDigits = _decodeEnumList(prefs.getStringList(_keyBDigits), DigitSize.values);
    if (storedBDigits.isNotEmpty) {
      bDigits = storedBDigits.toSet();
    }

    sameRange = prefs.getBool(_keySameRange) ?? sameRange;
    subtractionNonNegative = prefs.getBool(_keySubtractionNonNegative) ?? subtractionNonNegative;

    final solutionModeIndex = prefs.getInt(_keySolutionMode);
    if (solutionModeIndex != null && solutionModeIndex >= 0 && solutionModeIndex < SolutionMode.values.length) {
      solutionMode = SolutionMode.values[solutionModeIndex];
    }

    final solutionFadeMs = prefs.getInt(_keySolutionFadeMs);
    if (solutionFadeMs != null && solutionFadeMs > 0) {
      solutionFade = Duration(milliseconds: solutionFadeMs);
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyMode, mode.index);
    await prefs.setInt(_keyIntervalMs, interval.duration.inMilliseconds);
    await prefs.setStringList(
      _keyOperators,
      operators.map((o) => o.index.toString()).toList(),
    );
    await prefs.setStringList(
      _keyADigits,
      aDigits.map((d) => d.index.toString()).toList(),
    );
    await prefs.setStringList(
      _keyBDigits,
      bDigits.map((d) => d.index.toString()).toList(),
    );
    await prefs.setBool(_keySameRange, sameRange);
    await prefs.setBool(_keySubtractionNonNegative, subtractionNonNegative);
    await prefs.setInt(_keySolutionMode, solutionMode.index);
    await prefs.setInt(_keySolutionFadeMs, solutionFade.inMilliseconds);
  }

  PaceInterval _intervalFromMillis(int? ms) {
    return switch (ms) {
      500 => PaceInterval.s050,
      1000 => PaceInterval.s100,
      1500 => PaceInterval.s150,
      2000 => PaceInterval.s200,
      _ => PaceInterval.s100,
    };
  }

  List<T> _decodeEnumList<T>(List<String>? raw, List<T> values) {
    if (raw == null) return [];
    return raw
        .map((s) => int.tryParse(s))
        .where((i) => i != null && i >= 0 && i < values.length)
        .map((i) => values[i!])
        .toList();
  }
}
