import 'package:age/controllers/date_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DateMath.calculateRelative', () {
    test('forward month clamp rolls to next month first day', () {
      final DateTime reference = DateTime(2024, 1, 31);
      final DateTime event = DateTime(2024, 3, 1);

      final RelativeTimeResult result =
          DateMath.calculateRelative(reference, event);

      expect(result.direction, TimeDirection.future);
      expect(result.years, 0);
      expect(result.months, 1);
      expect(result.days, 0);
      expect(DateMath.formatRelative(result), '1M 0D'.trim());
    });

    test('past direction reports ago', () {
      final DateTime reference = DateTime(2024, 8, 20);
      final DateTime event = DateTime(2023, 7, 18);

      final RelativeTimeResult result =
          DateMath.calculateRelative(reference, event);

      expect(result.direction, TimeDirection.past);
      expect(result.years, 1);
      expect(result.months, 1);
      expect(result.days, 2);
    });

    test('same day returns zeroed result', () {
      final DateTime reference = DateTime(2025, 12, 25);
      final RelativeTimeResult result =
          DateMath.calculateRelative(reference, reference);

      expect(result.direction, TimeDirection.same);
      expect(result.years, 0);
      expect(result.months, 0);
      expect(result.days, 0);
    });
  });

  group('DateMath.normalizeDate', () {
    test('invalid day rolls forward to next month', () {
      final DateTime normalized = DateMath.normalizeDate(2024, 2, 31);
      expect(normalized.year, 2024);
      expect(normalized.month, 3);
      expect(normalized.day, 1);
    });

    test('upper bound clamps to max year end', () {
      final DateTime normalized =
          DateMath.normalizeDate(DateMath.maxYear + 1, 15, 99);
      expect(normalized.year, DateMath.maxYear);
      expect(normalized.month, 12);
      expect(normalized.day, 31);
    });
  });
}
