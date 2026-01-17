class WordEntry {
  String word;

  WordEntry({required this.word});

  Map<String, dynamic> toJson() => {'word': word};

  factory WordEntry.fromJson(Map<String, dynamic> j) =>
      WordEntry(word: j['word'] as String);
}
