import 'package:shared_preferences/shared_preferences.dart';

import '../data/vocabulary_data.dart';
import '../models/vocabulary/vocabulary_word.dart';

class WordBookmarkService {
  static const String _bookmarkKey = 'fluentup_bookmarked_word_ids';

  /// Returns all saved word IDs.
  static Future<Set<int>> getBookmarkedIds() async {
    final prefs = await SharedPreferences.getInstance();

    final savedIds = prefs.getStringList(_bookmarkKey) ?? [];

    return savedIds
        .map((id) => int.tryParse(id))
        .whereType<int>()
        .toSet();
  }

  /// Returns the actual bookmarked vocabulary words.
  static Future<List<VocabularyWord>> getBookmarkedWords() async {
    final ids = await getBookmarkedIds();

    return VocabularyData.dailyWords
        .where((word) => ids.contains(word.id))
        .toList();
  }

  /// Checks whether a word is bookmarked.
  static Future<bool> isBookmarked(int wordId) async {
    final ids = await getBookmarkedIds();
    return ids.contains(wordId);
  }

  /// Adds or removes a bookmark.
  /// Returns true when bookmarked, false when removed.
  static Future<bool> toggleBookmark(int wordId) async {
    final prefs = await SharedPreferences.getInstance();

    final savedIds = prefs.getStringList(_bookmarkKey) ?? [];

    final ids = savedIds
        .map((id) => int.tryParse(id))
        .whereType<int>()
        .toSet();

    bool isNowBookmarked;

    if (ids.contains(wordId)) {
      ids.remove(wordId);
      isNowBookmarked = false;
    } else {
      ids.add(wordId);
      isNowBookmarked = true;
    }

    final sortedIds = ids.toList()..sort();

    await prefs.setStringList(
      _bookmarkKey,
      sortedIds.map((id) => id.toString()).toList(),
    );

    return isNowBookmarked;
  }

  /// Removes a particular bookmark.
  static Future<void> removeBookmark(int wordId) async {
    final prefs = await SharedPreferences.getInstance();

    final ids = await getBookmarkedIds();
    ids.remove(wordId);

    await prefs.setStringList(
      _bookmarkKey,
      ids.map((id) => id.toString()).toList(),
    );
  }

  /// Removes all bookmarks.
  static Future<void> clearBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_bookmarkKey);
  }
}