
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ReviewSchedule {
  final int wordId;
  final int intervalDays;
  final int reviewCount;
  final int easeFactor;
  final DateTime nextReviewDate;
  final DateTime lastReviewedDate;
  final bool mastered;

  const ReviewSchedule({
    required this.wordId,
    required this.intervalDays,
    required this.reviewCount,
    required this.easeFactor,
    required this.nextReviewDate,
    required this.lastReviewedDate,
    required this.mastered,
  });

  Map<String, dynamic> toJson() {
    return {
      'wordId': wordId,
      'intervalDays': intervalDays,
      'reviewCount': reviewCount,
      'easeFactor': easeFactor,
      'nextReviewDate': nextReviewDate.toIso8601String(),
      'lastReviewedDate': lastReviewedDate.toIso8601String(),
      'mastered': mastered,
    };
  }

  factory ReviewSchedule.fromJson(Map<String, dynamic> json) {
    return ReviewSchedule(
      wordId: json['wordId'] as int,
      intervalDays: json['intervalDays'] as int,
      reviewCount: json['reviewCount'] as int,
      easeFactor: json['easeFactor'] as int,
      nextReviewDate: DateTime.parse(json['nextReviewDate']),
      lastReviewedDate: DateTime.parse(json['lastReviewedDate']),
      mastered: json['mastered'] as bool? ?? false,
    );
  }
}

class SpacedRepetitionService {
  static const String _storageKey = 'fluentup_review_schedules';

  static Future<Map<int, ReviewSchedule>> _loadSchedules() async {
    final prefs = await SharedPreferences.getInstance();

    final storedData = prefs.getString(_storageKey);

    if (storedData == null || storedData.isEmpty) {
      return {};
    }

    try {
      final decoded = jsonDecode(storedData) as Map<String, dynamic>;

      final schedules = <int, ReviewSchedule>{};

      for (final entry in decoded.entries) {
        final schedule = ReviewSchedule.fromJson(
          Map<String, dynamic>.from(entry.value),
        );

        schedules[schedule.wordId] = schedule;
      }

      return schedules;
    } catch (_) {
      return {};
    }
  }

  static Future<void> _saveSchedules(
    Map<int, ReviewSchedule> schedules,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final data = <String, dynamic>{};

    for (final entry in schedules.entries) {
      data[entry.key.toString()] = entry.value.toJson();
    }

    await prefs.setString(
      _storageKey,
      jsonEncode(data),
    );
  }

  static Future<void> recordReview({
    required int wordId,
    required bool remembered,
  }) async {
    final schedules = await _loadSchedules();

    final previous = schedules[wordId];

    final now = DateTime.now();

    int intervalDays;
    int reviewCount;
    int easeFactor;

    if (previous == null) {
      reviewCount = 1;
      easeFactor = 250;
      intervalDays = remembered ? 1 : 0;
    } else {
      reviewCount = previous.reviewCount + 1;
      easeFactor = previous.easeFactor;

      if (!remembered) {
        reviewCount = 0;
        intervalDays = 1;
        easeFactor = (easeFactor - 20).clamp(130, 300);
      } else {
        if (reviewCount == 1) {
          intervalDays = 1;
        } else if (reviewCount == 2) {
          intervalDays = 3;
        } else {
          intervalDays =
              ((previous.intervalDays * easeFactor) / 100).round();

          if (intervalDays < 1) {
            intervalDays = 1;
          }
        }

        easeFactor = (easeFactor + 10).clamp(130, 300);
      }
    }

    final schedule = ReviewSchedule(
      wordId: wordId,
      intervalDays: intervalDays,
      reviewCount: reviewCount,
      easeFactor: easeFactor,
      nextReviewDate: DateTime(
        now.year,
        now.month,
        now.day,
      ).add(Duration(days: intervalDays)),
      lastReviewedDate: now,
      mastered: remembered && reviewCount >= 3,
    );

    schedules[wordId] = schedule;

    await _saveSchedules(schedules);
  }

  static Future<List<int>> getDueWordIds() async {
    final schedules = await _loadSchedules();

    final today = DateTime.now();

    final dueWords = schedules.values.where((schedule) {
      return !schedule.nextReviewDate.isAfter(today);
    }).toList();

    dueWords.sort(
      (a, b) => a.nextReviewDate.compareTo(b.nextReviewDate),
    );

    return dueWords.map((schedule) => schedule.wordId).toList();
  }

  static Future<ReviewSchedule?> getSchedule(int wordId) async {
    final schedules = await _loadSchedules();

    return schedules[wordId];
  }

  static Future<int> getDueCount() async {
    final dueWords = await getDueWordIds();

    return dueWords.length;
  }

  static Future<int> getMasteredCount() async {
    final schedules = await _loadSchedules();

    return schedules.values
        .where((schedule) => schedule.mastered)
        .length;
  }
}
