/// Represents a vocabulary word entry with viewing state.
/// 
/// All fields are validated and sanitized. Invalid data results in
/// safe defaults rather than crashes.
class WordEntry {
  static const int maxWordLength = 500;
  static const String invalidMarker = '_invalid_';
  
  String _word;
  bool viewed;
  int? lastViewedTime; // Unix timestamp in milliseconds

  WordEntry({
    required String word, 
    this.viewed = false, 
    this.lastViewedTime,
  }) : _word = _sanitizeWord(word);
  
  /// The word text, always non-empty and sanitized.
  String get word => _word;
  
  /// Sets the word, applying sanitization.
  set word(String value) {
    _word = _sanitizeWord(value);
  }
  
  /// Sanitizes a word input, returning a safe string.
  static String _sanitizeWord(String input) {
    // Trim and normalize whitespace
    var sanitized = input.trim();
    
    // Handle empty input
    if (sanitized.isEmpty) {
      return invalidMarker;
    }
    
    // Truncate excessively long words
    if (sanitized.length > maxWordLength) {
      sanitized = sanitized.substring(0, maxWordLength);
    }
    
    // Remove control characters and null bytes
    sanitized = sanitized.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');
    
    // Final empty check after sanitization
    if (sanitized.isEmpty) {
      return invalidMarker;
    }
    
    return sanitized;
  }
  
  /// Whether this entry is valid and should be displayed/used.
  bool get isValid => _word.isNotEmpty && _word != invalidMarker;

  /// Converts to JSON for storage.
  Map<String, dynamic> toJson() => {
    'word': _word,
    'viewed': viewed,
    'lastViewedTime': lastViewedTime,
  };

  /// Creates from JSON with comprehensive error handling.
  /// Returns an invalid entry rather than throwing on bad data.
  factory WordEntry.fromJson(Map<String, dynamic> j) {
    try {
      // Safely extract word with type checking
      final rawWord = j['word'];
      final word = (rawWord is String) ? rawWord : invalidMarker;
      
      // Safely extract viewed with type checking and default
      final rawViewed = j['viewed'];
      final viewed = (rawViewed is bool) ? rawViewed : false;
      
      // Safely extract lastViewedTime with type checking
      final rawTime = j['lastViewedTime'];
      int? lastViewedTime;
      if (rawTime is int) {
        lastViewedTime = rawTime;
      } else if (rawTime is double) {
        lastViewedTime = rawTime.toInt();
      }
      
      // Validate timestamp is reasonable (not in distant future or negative)
      if (lastViewedTime != null) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final oneYearFromNow = now + (365 * 24 * 60 * 60 * 1000);
        if (lastViewedTime < 0 || lastViewedTime > oneYearFromNow) {
          lastViewedTime = null;
        }
      }
      
      return WordEntry(
        word: word,
        viewed: viewed,
        lastViewedTime: lastViewedTime,
      );
    } catch (e) {
      // Return invalid entry on any parsing error
      return WordEntry(word: invalidMarker);
    }
  }
  
  /// Creates an invalid placeholder entry.
  factory WordEntry.invalid() => WordEntry(word: invalidMarker);
  
  @override
  String toString() => 'WordEntry(word: $_word, viewed: $viewed)';
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WordEntry &&
          runtimeType == other.runtimeType &&
          _word == other._word;

  @override
  int get hashCode => _word.hashCode;
}
