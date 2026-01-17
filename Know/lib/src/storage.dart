import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models/word_list.dart';

class VocabStorage {
  static const _storageKey = 'vocab_lists';
  static const _selectedListKey = 'selected_list_id';

  static Future<List<WordList>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> list = jsonDecode(raw);
      return list
          .map((e) => WordList.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<WordList> lists) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(lists.map((l) => l.toJson()).toList());
    await prefs.setString(_storageKey, raw);
  }

  static Future<void> saveSelectedListId(String? listId) async {
    final prefs = await SharedPreferences.getInstance();
    if (listId == null) {
      await prefs.remove(_selectedListKey);
    } else {
      await prefs.setString(_selectedListKey, listId);
    }
  }

  static Future<String?> loadSelectedListId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_selectedListKey);
  }
}
