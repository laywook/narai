import '../../dictionary/domain/dictionary.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';

/// Dictionary Pack values that would also be valid answers to the same
/// prompt, so they must never be stored as Decoys. Returns null while the
/// pack cannot answer.
class DecoyGuard {
  const DecoyGuard(this.readings);

  final ReadingSource readings;

  Future<Set<String>?> forbiddenFor(Entry entry, Face answerFace) async {
    switch (answerFace) {
      case Face.reading:
        return _otherReadings(entry);
      case Face.kanji:
        return _homophones(entry);
      case Face.gloss:
        return const <String>{};
    }
  }

  Future<Set<String>?> _otherReadings(Entry entry) async {
    try {
      final words = await readings.search(entry.kanji);
      // Some kana words and spellings such as 行けない are only searchable
      // words; Readings outside the JLPT list are only in the forms table.
      return {
        for (final word in words) word.reading,
        ...await readings.readingsOf(entry.kanji),
      }..remove(entry.reading);
    } on DictionaryNotReady {
      return null;
    }
  }

  Future<Set<String>?> _homophones(Entry entry) async {
    try {
      final words = await readings.homophones(entry.reading);
      return {
        for (final word in words)
          if (word.headword != entry.kanji) word.headword,
      };
    } on DictionaryNotReady {
      return null;
    }
  }
}
