import '../data/vocabulary_data.dart';
import '../models/vocabulary/vocabulary_word.dart';

class VocabularySearchService {
  /// Searches all vocabulary words, not only today's assigned words.
  static List<VocabularyWord> search({
    String query = '',
    String? level,
    String? languageCode,
  }) {
    final normalizedQuery = query.trim().toLowerCase();

    return VocabularyData.dailyWords.where((word) {
      // Optional level filter.
      if (level != null &&
          level.isNotEmpty &&
          word.level.toLowerCase() != level.toLowerCase()) {
        return false;
      }

      if (normalizedQuery.isEmpty) {
        return true;
      }

      final translatedMeaning = languageCode == null
          ? ''
          : word.translations[languageCode] ?? '';

      final searchableText = [
        word.word,
        word.meaning,
        word.example,
        word.pronunciation,
        translatedMeaning,
        ...word.synonyms,
        ...word.antonyms,
      ].join(' ').toLowerCase();

      return searchableText.contains(normalizedQuery);
    }).toList();
  }

  static List<VocabularyWord> getAllWords() {
    return List<VocabularyWord>.unmodifiable(
      VocabularyData.dailyWords,
    );
  }

  static List<VocabularyWord> getWordsByLevel(String level) {
    return VocabularyData.getWordsByLevel(level);
  }

  static VocabularyWord? getWordById(int id) {
    return VocabularyData.getWordById(id);
  }
}