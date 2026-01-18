import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/word_entry.dart';

/// Thread-safe storage for vocabulary data with comprehensive error handling.
/// 
/// All operations are defensive and will never throw - they return safe defaults
/// on failure and log errors in debug mode.
class VocabStorage {
  static const _storageKey = 'vocab_words';
  static const _revisionModeKey = 'revision_mode';
  static const _maxWords = 50000; // Prevent memory issues
  static const _maxWordLength = 500; // Prevent storage bloat
  
  // Mutex to prevent concurrent writes
  static bool _isSaving = false;
  static final List<Future<void> Function()> _saveQueue = [];

  /// Loads words from storage with comprehensive error recovery.
  /// Returns empty list on any failure - never throws.
  static Future<List<WordEntry>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(seconds: 10));
      final raw = prefs.getString(_storageKey);
      
      if (raw == null || raw.isEmpty) return [];
      
      // Prevent processing extremely large data
      if (raw.length > 10 * 1024 * 1024) { // 10MB limit
        if (kDebugMode) debugPrint('VocabStorage: Data too large, returning empty');
        return [];
      }
      
      final List<dynamic> list = jsonDecode(raw);
      
      final words = <WordEntry>[];
      for (final e in list) {
        if (e is! Map<String, dynamic>) continue;
        
        try {
          final entry = WordEntry.fromJson(e);
          // Skip invalid entries
          if (entry.word.isEmpty || entry.word == '_invalid_') continue;
          // Skip excessively long words
          if (entry.word.length > _maxWordLength) continue;
          words.add(entry);
        } catch (entryError) {
          if (kDebugMode) debugPrint('VocabStorage: Skipping invalid entry: $entryError');
          continue;
        }
        
        // Enforce max words limit
        if (words.length >= _maxWords) break;
      }
      
      return words;
    } on FormatException catch (e) {
      if (kDebugMode) debugPrint('VocabStorage.load JSON error: $e');
      return [];
    } on TimeoutException catch (e) {
      if (kDebugMode) debugPrint('VocabStorage.load timeout: $e');
      return [];
    } catch (e) {
      if (kDebugMode) debugPrint('VocabStorage.load error: $e');
      return [];
    }
  }

  /// Saves words to storage with queue management to prevent race conditions.
  /// Silently fails on error - never throws.
  static Future<void> save(List<WordEntry> words) async {
    // Queue the save operation
    final completer = Completer<void>();
    
    Future<void> doSave() async {
      try {
        // Validate and sanitize input
        final safeWords = words
            .where((w) => w.word.isNotEmpty && w.word != '_invalid_')
            .where((w) => w.word.length <= _maxWordLength)
            .take(_maxWords)
            .toList();
        
        final prefs = await SharedPreferences.getInstance()
            .timeout(const Duration(seconds: 10));
        final raw = jsonEncode(safeWords.map((w) => w.toJson()).toList());
        
        // Prevent saving extremely large data
        if (raw.length > 10 * 1024 * 1024) {
          if (kDebugMode) debugPrint('VocabStorage: Save data too large, truncating');
          // Save only first half
          final truncated = safeWords.take(safeWords.length ~/ 2).toList();
          final truncatedRaw = jsonEncode(truncated.map((w) => w.toJson()).toList());
          await prefs.setString(_storageKey, truncatedRaw);
        } else {
          await prefs.setString(_storageKey, raw);
        }
      } on TimeoutException catch (e) {
        if (kDebugMode) debugPrint('VocabStorage.save timeout: $e');
      } catch (e) {
        if (kDebugMode) debugPrint('VocabStorage.save error: $e');
      }
      completer.complete();
    }
    
    _saveQueue.add(doSave);
    
    // Process queue if not already processing
    if (!_isSaving) {
      _isSaving = true;
      while (_saveQueue.isNotEmpty) {
        final task = _saveQueue.removeAt(0);
        await task();
      }
      _isSaving = false;
    }
    
    return completer.future;
  }

  /// Loads revision mode preference. Returns false on any failure.
  static Future<bool> loadRevisionMode() async {
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(seconds: 5));
      return prefs.getBool(_revisionModeKey) ?? false;
    } catch (e) {
      if (kDebugMode) debugPrint('VocabStorage.loadRevisionMode error: $e');
      return false;
    }
  }

  /// Saves revision mode preference. Silently fails on error.
  static Future<void> saveRevisionMode(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(seconds: 5));
      await prefs.setBool(_revisionModeKey, enabled);
    } catch (e) {
      if (kDebugMode) debugPrint('VocabStorage.saveRevisionMode error: $e');
    }
  }
  
  /// Clears all stored data. Use with caution.
  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(seconds: 5));
      await prefs.remove(_storageKey);
      await prefs.remove(_revisionModeKey);
    } catch (e) {
      if (kDebugMode) debugPrint('VocabStorage.clear error: $e');
    }
  }
}
