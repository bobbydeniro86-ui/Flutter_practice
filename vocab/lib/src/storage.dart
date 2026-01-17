import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models/word_entry.dart';

class VocabStorage {
  static const _storageKey = 'vocab_words';
  static const _revisionModeKey = 'revision_mode';

  static Future<List<WordEntry>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> list = jsonDecode(raw);
      return list
          .map((e) => WordEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<WordEntry> words) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(words.map((w) => w.toJson()).toList());
    await prefs.setString(_storageKey, raw);
  }

  static Future<bool> loadRevisionMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_revisionModeKey) ?? false;
  }

  static Future<void> saveRevisionMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_revisionModeKey, enabled);
  }
}
