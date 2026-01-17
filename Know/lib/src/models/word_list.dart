import 'word_entry.dart';

class WordList {
  String id;
  String name;
  DateTime createdAt;
  List<WordEntry> words;

  WordList({
    required this.id,
    required this.name,
    required this.createdAt,
    List<WordEntry>? words,
  }) : words = words ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'words': words.map((w) => w.toJson()).toList(),
      };

  factory WordList.fromJson(Map<String, dynamic> j) => WordList(
        id: j['id'] as String,
        name: j['name'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        words: (j['words'] as List<dynamic>?)
                ?.map((e) => WordEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );
}
