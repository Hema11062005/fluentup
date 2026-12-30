
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/vocabulary_data.dart';
import '../models/vocabulary/vocabulary_word.dart';

class DailyVocabularyService {
  static const int dailyWordLimit = 10;

  static String _todayKey() {
    final now = DateTime.now();

    return '${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  static String _assignmentKey(String level, String date) {
    return 'fluentup_daily_assignment_${level.toLowerCase()}_$date';
  }

  static String _orderKey(String level) {
    return 'fluentup_word_order_${level.toLowerCase()}';
  }

  static String _cursorKey(String level) {
    return 'fluentup_word_cursor_${level.toLowerCase()}';
  }

  static Future<List<VocabularyWord>> getDailyWords(
    String level,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final normalizedLevel = level.toLowerCase();
    final today = _todayKey();

    final availableWords = VocabularyData.getWordsByLevel(
      normalizedLevel,
    );

    if (availableWords.isEmpty) {
      return [];
    }

    final savedAssignment = prefs.getStringList(
      _assignmentKey(normalizedLevel, today),
    );

    if (savedAssignment != null) {
      final savedIds = savedAssignment
          .map((id) => int.tryParse(id))
          .whereType<int>()
          .toList();

      return savedIds
          .map((id) => VocabularyData.getWordById(id))
          .whereType<VocabularyWord>()
          .where(
            (word) => word.level.toLowerCase() == normalizedLevel,
          )
          .toList();
    }

    final allIds = availableWords
        .map((word) => word.id.toString())
        .toList();

    var wordOrder = prefs.getStringList(
      _orderKey(normalizedLevel),
    );

    var cursor = prefs.getInt(
          _cursorKey(normalizedLevel),
        ) ??
        0;

    if (wordOrder == null ||
        wordOrder.length != allIds.length ||
        !allIds.toSet().containsAll(wordOrder) ||
        cursor >= wordOrder.length) {
      wordOrder = List<String>.from(allIds);
      wordOrder.shuffle(Random());

      cursor = 0;

      await prefs.setStringList(
        _orderKey(normalizedLevel),
        wordOrder,
      );
    }

    final remainingWords = wordOrder.length - cursor;

    final selectionCount = min(
      dailyWordLimit,
      remainingWords,
    );

    final selectedIds = wordOrder.sublist(
      cursor,
      cursor + selectionCount,
    );

    await prefs.setInt(
      _cursorKey(normalizedLevel),
      cursor + selectionCount,
    );

    await prefs.setStringList(
      _assignmentKey(normalizedLevel, today),
      selectedIds,
    );

    return selectedIds
        .map((id) => VocabularyData.getWordById(int.parse(id)))
        .whereType<VocabularyWord>()
        .toList();
  }

  // Retrieve vocabulary words using their IDs.
  // Used by the Spaced Repetition System.
  static List<VocabularyWord> getWordsByIds(
    List<int> wordIds,
  ) {
    return wordIds
        .map((id) => VocabularyData.getWordById(id))
        .whereType<VocabularyWord>()
        .toList();
  }

  // Clear only today's assignment.
  // This does not reset the vocabulary rotation.
  static Future<void> clearTodayAssignment(
    String level,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(
      _assignmentKey(level.toLowerCase(), _todayKey()),
    );
  }
}
