import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/event.dart';
import 'date_math.dart';

class EventStore {
  static const String _eventsKey = 'events_v1';
  static const String _referenceDateKey = 'reference_date_iso';
  static const int _schemaVersion = 1;
  final Uuid _uuid = const Uuid();

  Future<List<EventRecord>> loadEvents() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_eventsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final Map<String, dynamic> decoded =
          jsonDecode(raw) as Map<String, dynamic>;
      final List<dynamic> items = decoded['events'] as List<dynamic>? ?? [];
      return EventRecord.listFromJson(items);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveEvents(List<EventRecord> events) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> payload = {
      'version': _schemaVersion,
      'events': EventRecord.listToJson(events),
    };
    await prefs.setString(_eventsKey, jsonEncode(payload));
  }

  Future<DateTime?> loadReferenceDate() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_referenceDateKey);
    if (raw == null) return null;
    try {
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveReferenceDate(DateTime date) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _referenceDateKey, date.toIso8601String().split('T').first);
  }

  EventRecord createEvent(String name, DateTime date) {
    return EventRecord(
      id: _uuid.v4(),
      name: name.trim(),
      date: DateMath.stripTime(date),
      createdAt: DateTime.now(),
    );
  }
}
