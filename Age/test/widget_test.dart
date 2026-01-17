import 'package:age/controllers/date_math.dart';
import 'package:age/models/event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('EventRecord serializes and deserializes', () {
    final EventRecord original = EventRecord(
      id: 'abc',
      name: 'Sample',
      date: DateTime(2025, 12, 25),
      createdAt: DateTime(2025, 1, 1),
    );

    final Map<String, dynamic> json = original.toJson();
    final EventRecord roundTrip = EventRecord.fromJson(json);

    expect(roundTrip.id, original.id);
    expect(roundTrip.name, original.name);
    expect(roundTrip.date, original.date);
    expect(roundTrip.createdAt, original.createdAt);
  });

  test('Relative time formatting hides zero segments', () {
    const RelativeTimeResult relative = RelativeTimeResult(
        years: 0, months: 2, days: 5, direction: TimeDirection.future);

    expect(DateMath.formatRelative(relative), '2M 5D');
  });
}
