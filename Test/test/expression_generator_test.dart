import 'package:flutter_test/flutter_test.dart';
import 'package:quant/generator/expression.dart';
import 'package:quant/generator/expression_generator.dart';

void main() {
  group('ExpressionGenerator', () {
    final gen = ExpressionGenerator();

    GeneratorConfig base() => GeneratorConfig(
          operators: {Operator.add, Operator.subtract, Operator.multiply, Operator.divide},
          aDigits: {DigitSize.d2},
          bDigits: {DigitSize.d2},
          sameRange: true,
          subtractionNonNegative: true,
          showSolutionFade: false,
        );

    test('respects division rules', () {
      final cfg = base();
      // Generate several and ensure division expressions adhere to constraints
      for (int i = 0; i < 200; i++) {
        final e = gen.next(cfg);
        if (e.op == Operator.divide) {
          expect(e.a >= e.b, true);
          expect(e.b > 1, true);
          expect(e.a % e.b, 0);
          expect(e.a != e.b, true);
          expect(e.a ~/ e.b > 9, true);
        }
      }
    });

    test('avoids trivial single-digit pairs when multi-digit enabled', () {
      final cfg = base();
      for (int i = 0; i < 200; i++) {
        final e = gen.next(cfg);
        expect(!(e.a <= 9 && e.b <= 9), true);
        expect(e.a != 1 && e.b != 1, true);
        expect(e.a != 0 && e.b != 0, true);
      }
    });

    test('subtraction non-negative when enabled', () {
      final cfg = base();
      for (int i = 0; i < 200; i++) {
        final e = gen.next(cfg);
        if (e.op == Operator.subtract) {
          expect(e.a >= e.b, true);
        }
      }
    });
  });
}
