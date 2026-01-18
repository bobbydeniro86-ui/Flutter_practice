import 'dart:math';

import 'expression.dart';

enum DigitSize { d1, d2, d3, d4 }

/// Absolute fallback expression if all generation fails
const _fallbackExpression = Expression(a: 12, b: 34, op: Operator.add);

class GeneratorConfig {
  final Set<Operator> operators;
  final Set<DigitSize> aDigits;
  final Set<DigitSize> bDigits;
  final bool sameRange;
  final bool subtractionNonNegative;
  final bool showSolutionFade;

  const GeneratorConfig({
    required this.operators,
    required this.aDigits,
    required this.bDigits,
    required this.sameRange,
    required this.subtractionNonNegative,
    required this.showSolutionFade,
  });

  Set<DigitSize> get normalizedADigits => _expandAdjacency(aDigits);
  Set<DigitSize> get normalizedBDigits => sameRange ? normalizedADigits : _expandAdjacency(bDigits);

  static Set<DigitSize> _expandAdjacency(Set<DigitSize> input) {
    if (input.isEmpty) {
      return {DigitSize.d2};
    }
    final values = input.map((e) => e.index).toList()..sort();
    final minIdx = values.first;
    final maxIdx = values.last;
    return {for (var i = minIdx; i <= maxIdx; i++) DigitSize.values[i]};
  }
}

class ExpressionGenerator {
  final Random _rng;

  ExpressionGenerator({Random? rng}) : _rng = rng ?? Random();

  Expression next(GeneratorConfig config) {
    // Guard: ensure we have at least one operator
    final ops = config.operators.isEmpty
        ? {Operator.add, Operator.subtract, Operator.multiply, Operator.divide}
        : config.operators;
    final shuffledOps = ops.toList()..shuffle(_rng);
    for (final op in shuffledOps) {
      final expr = _tryGenerateForOperator(config, op);
      if (expr != null) return expr;
    }
    // Fallback: force addition with widened ranges (with max iterations)
    return _forceAddition(config) ?? _fallbackExpression;
  }

  Expression? _tryGenerateForOperator(GeneratorConfig cfg, Operator op) {
    const maxAttempts = 60;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final a = _sampleOperand(cfg.normalizedADigits);
      final b = _sampleOperand(cfg.normalizedBDigits);

      if (_isTrivialPair(cfg, a, b, op)) continue;

      switch (op) {
        case Operator.add:
          final pair = _orderRandom(a, b);
          if (!_favorCarry(pair.$1, pair.$2)) continue;
          if (_deAmplifyMultiplesOf10(pair.$1, pair.$2) && _rng.nextBool()) continue;
          return Expression(a: pair.$1, b: pair.$2, op: Operator.add);
        case Operator.subtract:
          if (cfg.subtractionNonNegative) {
            final ordered = _orderNonNegative(a, b);
            if (!_favorBorrow(ordered.$1, ordered.$2)) continue;
            if (ordered.$2 == 0) continue; // exclude x - 0
            return Expression(a: ordered.$1, b: ordered.$2, op: Operator.subtract);
          } else {
            final pair = _orderRandom(a, b);
            if (pair.$1 == pair.$2) continue; // avoid zero results if possible
            if (!_favorBorrow(pair.$1, pair.$2)) continue;
            return Expression(a: pair.$1, b: pair.$2, op: Operator.subtract);
          }
        case Operator.multiply:
          if (a == 1 || b == 1) continue; // exclude ×1
          if (_avoidBothSingleDigit(cfg, a, b)) continue;
          final pair = _orderRandom(a, b);
          if (_deAmplifyPowersOf10(pair.$1, pair.$2) && _rng.nextBool()) continue;
          return Expression(a: pair.$1, b: pair.$2, op: Operator.multiply);
        case Operator.divide:
          final ordered = _orderNonNegative(a, b);
          final A = ordered.$1, B = ordered.$2;
          if (!_divisionValid(A, B)) continue;
          final q = A ~/ B;
          if (q <= 9) continue; // avoid trivial quotients
          return Expression(a: A, b: B, op: Operator.divide);
      }
    }
    return null;
  }

  Expression? _forceAddition(GeneratorConfig cfg) {
    // Add max iterations to prevent infinite loop in edge cases
    const maxAttempts = 500;
    for (var i = 0; i < maxAttempts; i++) {
      final a = _sampleOperand(cfg.normalizedADigits);
      final b = _sampleOperand(cfg.normalizedBDigits);
      if (_isTrivialPair(cfg, a, b, Operator.add)) continue;
      final pair = _orderRandom(a, b);
      if (_favorCarry(pair.$1, pair.$2)) {
        return Expression(a: pair.$1, b: pair.$2, op: Operator.add);
      }
    }
    return null; // Give up after max attempts, caller uses fallback
  }

  int _sampleOperand(Set<DigitSize> sizes) {
    // Guard: default to 2-digit if empty
    final safeSizes = sizes.isNotEmpty ? sizes : {DigitSize.d2};
    final list = safeSizes.toList()..sort((a, b) => a.index.compareTo(b.index));
    final size = list[_rng.nextInt(list.length)];
    final (min, max) = switch (size) {
      DigitSize.d1 => (0, 9),
      DigitSize.d2 => (10, 99),
      DigitSize.d3 => (100, 999),
      DigitSize.d4 => (1000, 9999),
    };
    return min + _rng.nextInt(max - min + 1);
  }

  bool _isTrivialPair(GeneratorConfig cfg, int a, int b, Operator op) {
    final onlyOneDigitSelected = cfg.normalizedADigits.union(cfg.normalizedBDigits).length == 1 && cfg.normalizedADigits.contains(DigitSize.d1) && cfg.normalizedBDigits.contains(DigitSize.d1);
    // Unless only 1-digit ranges are explicitly selected for both, suppress trivial single-digit pairs and involvement of 0 or 1.
    if (!onlyOneDigitSelected) {
      if ((a <= 9 && b <= 9)) return true;
      if (a == 0 || b == 0) return true;
      if (a == 1 || b == 1) return true;
    } else {
      // Even when single-digit is allowed, still apply operator-specific exclusions below.
      if (op == Operator.subtract && b == 0) return true; // exclude x - 0
    }
    return false;
  }

  bool _avoidBothSingleDigit(GeneratorConfig cfg, int a, int b) {
    final anyNot1Digit = cfg.normalizedADigits.contains(DigitSize.d2) || cfg.normalizedADigits.contains(DigitSize.d3) || cfg.normalizedADigits.contains(DigitSize.d4) || cfg.normalizedBDigits.contains(DigitSize.d2) || cfg.normalizedBDigits.contains(DigitSize.d3) || cfg.normalizedBDigits.contains(DigitSize.d4);
    return anyNot1Digit && (a <= 9 && b <= 9);
  }

  (int, int) _orderRandom(int a, int b) {
    return _rng.nextBool() ? (a, b) : (b, a);
  }

  (int, int) _orderNonNegative(int a, int b) {
    return a >= b ? (a, b) : (b, a);
  }

  bool _favorCarry(int a, int b) {
    // Favor carry: last digits sum >= 10 for multi-digit; if single-digit, allow occasionally.
    final ad = a % 10, bd = b % 10;
    final carries = ad + bd >= 10;
    if ((a >= 10 || b >= 10)) {
      return carries || _rng.nextInt(5) == 0; // mostly carry-producing
    }
    return _rng.nextInt(3) == 0; // de-amplify trivial add when single-digit
  }

  bool _favorBorrow(int a, int b) {
    // Favor borrow: last-digit of a < last-digit of b for multi-digit
    final ad = a % 10, bd = b % 10;
    if ((a >= 10 || b >= 10)) {
      return ad < bd || _rng.nextInt(5) == 0;
    }
    return _rng.nextInt(3) == 0;
  }

  bool _deAmplifyMultiplesOf10(int a, int b) {
    // De-amplify clean multiples of 10
    return (a % 10 == 0 && b % 10 == 0) || (a % 10 == 0 || b % 10 == 0);
  }

  bool _deAmplifyPowersOf10(int a, int b) {
    bool powerOf10(int x) => x > 0 && RegExp(r"^10+$").hasMatch(x.toString());
    return powerOf10(a) || powerOf10(b);
  }

  bool _divisionValid(int A, int B) {
    if (B <= 1) return false; // divisor not 0 or 1
    if (A < B) return false;
    if (A == B) return false; // exclude dividend == divisor
    if (A % B != 0) return false; // perfect divisibility
    return true;
  }
}
