class WordEntry {
  String word;
  bool viewed;
  int? lastViewedTime; // Unix timestamp in milliseconds

  WordEntry({required this.word, this.viewed = false, this.lastViewedTime});

  Map<String, dynamic> toJson() =>
      {'word': word, 'viewed': viewed, 'lastViewedTime': lastViewedTime};

  factory WordEntry.fromJson(Map<String, dynamic> j) => WordEntry(
        word: j['word'] as String,
        viewed: j['viewed'] as bool? ?? false,
        lastViewedTime: j['lastViewedTime'] as int?,
      );
}
