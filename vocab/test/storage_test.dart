import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_dec_14_app/src/storage.dart';
import 'package:flutter_dec_14_app/src/models/word_entry.dart';

void main() {
  test('VocabStorage save/load roundtrip', () async {
    SharedPreferences.setMockInitialValues({});

    final words = [
      WordEntry(word: 'apple', viewed: false, lastViewedTime: 0),
      WordEntry(word: 'banana', viewed: true, lastViewedTime: 123456789),
    ];

    await VocabStorage.save(words);
    final loaded = await VocabStorage.load();

    expect(loaded.length, equals(2));
    expect(loaded[0].word, equals('apple'));
    expect(loaded[1].viewed, isTrue);
    expect(loaded[1].lastViewedTime, equals(123456789));
  });
}
