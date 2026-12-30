
import 'package:shared_preferences/shared_preferences.dart';

import 'spaced_repetition_service.dart';

// DAILY PROGRESS MODEL

class ProgressSummary {
  final int wordsLearned;
  final int dailyGoal;
  final int activitiesCompleted;
  final int currentStreak;

  const ProgressSummary({
    required this.wordsLearned,
    required this.dailyGoal,
    required this.activitiesCompleted,
    required this.currentStreak,
  });

  double get progressPercentage {
    if (dailyGoal == 0) return 0;
    return (wordsLearned / dailyGoal).clamp(0.0, 1.0).toDouble();
  }

  bool get goalCompleted => wordsLearned >= dailyGoal;
}

// SPEAKING ANALYTICS MODEL

class SpeakingAnalyticsSummary {
  final int totalSessions;
  final int totalWords;
  final int totalDurationSeconds;
  final int todaySessions;
  final int todayWords;
  final int todayDurationSeconds;

  const SpeakingAnalyticsSummary({
    required this.totalSessions,
    required this.totalWords,
    required this.totalDurationSeconds,
    required this.todaySessions,
    required this.todayWords,
    required this.todayDurationSeconds,
  });

  double get averageWordsPerMinute {
    if (totalDurationSeconds == 0) return 0;
    return totalWords / (totalDurationSeconds / 60);
  }

  double get todayWordsPerMinute {
    if (todayDurationSeconds == 0) return 0;
    return todayWords / (todayDurationSeconds / 60);
  }

  double get totalMinutes => totalDurationSeconds / 60;
  double get todayMinutes => todayDurationSeconds / 60;
}

class SpeakingDailyAnalytics {
  final String dayLabel;
  final int sessions;
  final int words;
  final int durationSeconds;

  const SpeakingDailyAnalytics({
    required this.dayLabel,
    required this.sessions,
    required this.words,
    required this.durationSeconds,
  });
}

// VOCABULARY REVIEW ANALYTICS MODEL

class VocabularyReviewSummary {
  final int totalReviews;
  final int masteredWords;
  final int dueWords;
  final int todayReviews;

  const VocabularyReviewSummary({
    required this.totalReviews,
    required this.masteredWords,
    required this.dueWords,
    required this.todayReviews,
  });
}

// ACHIEVEMENT MODEL

class Achievement {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final int target;
  final int progress;
  final bool unlocked;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.target,
    required this.progress,
    required this.unlocked,
  });

  double get progressPercentage {
    if (target <= 0) return 0;
    return (progress / target).clamp(0.0, 1.0).toDouble();
  }
}

class ProgressService {
  // Default goal used when no custom goal has been saved.
  static const int dailyGoal = 10;

  // Settings daily goal key.
  static const String _dailyGoalKey = 'daily_goal';

  static const String _activeDaysKey = 'fluentup_active_days';

  static const String _totalWordsLearnedKey =
      'fluentup_total_words_learned';

  static const String _totalActivitiesKey =
      'fluentup_total_activities';

  // SPEAKING ANALYTICS KEYS

  static const String _totalSpeakingSessionsKey =
      'fluentup_total_speaking_sessions';

  static const String _totalSpeakingWordsKey =
      'fluentup_total_speaking_words';

  static const String _totalSpeakingDurationKey =
      'fluentup_total_speaking_duration';

  static String _todaySpeakingSessionsKey(String date) =>
      'fluentup_speaking_sessions_$date';

  static String _todaySpeakingWordsKey(String date) =>
      'fluentup_speaking_words_$date';

  static String _todaySpeakingDurationKey(String date) =>
      'fluentup_speaking_duration_$date';

  // VOCABULARY REVIEW KEYS

  static const String _totalVocabularyReviewsKey =
      'fluentup_total_vocabulary_reviews';

  static String _todayVocabularyReviewsKey(String date) =>
      'fluentup_vocabulary_reviews_$date';

  // DATE HELPERS

  static String _todayKey() {
    return _formatDate(DateTime.now());
  }

  static String _wordsKey(String date) =>
      'fluentup_words_$date';

  static String _activitiesKey(String date) =>
      'fluentup_activities_$date';

  // GET SAVED DAILY GOAL

  static Future<int> getDailyGoal() async {
    final prefs = await SharedPreferences.getInstance();

    final savedGoal = prefs.getInt(_dailyGoalKey);

    if (savedGoal == null) {
      return dailyGoal;
    }

    // Keep the goal within the Settings slider range.
    return savedGoal.clamp(5, 30);
  }

  // RECORD A LEARNED WORD

  static Future<void> recordWordLearned(int wordId) async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();

    final words = prefs.getStringList(_wordsKey(today)) ?? [];
    final wordIdString = wordId.toString();

    if (words.contains(wordIdString)) return;

    words.add(wordIdString);

    await prefs.setStringList(_wordsKey(today), words);

    final totalWords = prefs.getInt(_totalWordsLearnedKey) ?? 0;

    await prefs.setInt(
      _totalWordsLearnedKey,
      totalWords + 1,
    );

    await _recordActiveDay(prefs, today);
  }

  // RECORD A COMPLETED ACTIVITY

  static Future<void> recordActivity() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();

    final currentCount = prefs.getInt(_activitiesKey(today)) ?? 0;

    await prefs.setInt(
      _activitiesKey(today),
      currentCount + 1,
    );

    final totalActivities =
        prefs.getInt(_totalActivitiesKey) ?? 0;

    await prefs.setInt(
      _totalActivitiesKey,
      totalActivities + 1,
    );

    await _recordActiveDay(prefs, today);
  }

  // RECORD A VOCABULARY REVIEW

  static Future<void> recordVocabularyReview({
    required int wordId,
    required bool remembered,
  }) async {
    await SpacedRepetitionService.recordReview(
      wordId: wordId,
      remembered: remembered,
    );

    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();

    final totalReviews =
        prefs.getInt(_totalVocabularyReviewsKey) ?? 0;

    await prefs.setInt(
      _totalVocabularyReviewsKey,
      totalReviews + 1,
    );

    final todayReviews =
        prefs.getInt(_todayVocabularyReviewsKey(today)) ?? 0;

    await prefs.setInt(
      _todayVocabularyReviewsKey(today),
      todayReviews + 1,
    );

    await _recordActiveDay(prefs, today);
  }

  // GET VOCABULARY REVIEW ANALYTICS

  static Future<VocabularyReviewSummary>
      getVocabularyReviewAnalytics() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();

    final totalReviews =
        prefs.getInt(_totalVocabularyReviewsKey) ?? 0;

    final todayReviews =
        prefs.getInt(_todayVocabularyReviewsKey(today)) ?? 0;

    final masteredWords =
        await SpacedRepetitionService.getMasteredCount();

    final dueWords =
        await SpacedRepetitionService.getDueCount();

    return VocabularyReviewSummary(
      totalReviews: totalReviews,
      masteredWords: masteredWords,
      dueWords: dueWords,
      todayReviews: todayReviews,
    );
  }

  // RECORD A SPEAKING SESSION

  static Future<void> recordSpeakingSession({
    required int wordsSpoken,
    required int durationSeconds,
  }) async {
    final safeWords = wordsSpoken < 0 ? 0 : wordsSpoken;
    final safeDuration =
        durationSeconds < 0 ? 0 : durationSeconds;

    if (safeWords == 0 && safeDuration == 0) return;

    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();

    final totalSessions =
        prefs.getInt(_totalSpeakingSessionsKey) ?? 0;

    final totalWords =
        prefs.getInt(_totalSpeakingWordsKey) ?? 0;

    final totalDuration =
        prefs.getInt(_totalSpeakingDurationKey) ?? 0;

    await prefs.setInt(
      _totalSpeakingSessionsKey,
      totalSessions + 1,
    );

    await prefs.setInt(
      _totalSpeakingWordsKey,
      totalWords + safeWords,
    );

    await prefs.setInt(
      _totalSpeakingDurationKey,
      totalDuration + safeDuration,
    );

    final todaySessions =
        prefs.getInt(_todaySpeakingSessionsKey(today)) ?? 0;

    final todayWords =
        prefs.getInt(_todaySpeakingWordsKey(today)) ?? 0;

    final todayDuration =
        prefs.getInt(_todaySpeakingDurationKey(today)) ?? 0;

    await prefs.setInt(
      _todaySpeakingSessionsKey(today),
      todaySessions + 1,
    );

    await prefs.setInt(
      _todaySpeakingWordsKey(today),
      todayWords + safeWords,
    );

    await prefs.setInt(
      _todaySpeakingDurationKey(today),
      todayDuration + safeDuration,
    );

    await _recordActiveDay(prefs, today);
  }

  // GET SPEAKING ANALYTICS

  static Future<SpeakingAnalyticsSummary>
      getSpeakingAnalytics() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();

    return SpeakingAnalyticsSummary(
      totalSessions:
          prefs.getInt(_totalSpeakingSessionsKey) ?? 0,
      totalWords:
          prefs.getInt(_totalSpeakingWordsKey) ?? 0,
      totalDurationSeconds:
          prefs.getInt(_totalSpeakingDurationKey) ?? 0,
      todaySessions:
          prefs.getInt(_todaySpeakingSessionsKey(today)) ?? 0,
      todayWords:
          prefs.getInt(_todaySpeakingWordsKey(today)) ?? 0,
      todayDurationSeconds:
          prefs.getInt(_todaySpeakingDurationKey(today)) ?? 0,
    );
  }

  // LAST 7 DAYS SPEAKING ANALYTICS

  static Future<List<SpeakingDailyAnalytics>>
      getLast7DaysSpeakingAnalytics() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final result = <SpeakingDailyAnalytics>[];

    const weekdays = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];

    for (int i = 6; i >= 0; i--) {
      final date = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: i));

      final dateKey = _formatDate(date);

      result.add(
        SpeakingDailyAnalytics(
          dayLabel: weekdays[date.weekday - 1],
          sessions:
              prefs.getInt(_todaySpeakingSessionsKey(dateKey)) ?? 0,
          words:
              prefs.getInt(_todaySpeakingWordsKey(dateKey)) ?? 0,
          durationSeconds:
              prefs.getInt(_todaySpeakingDurationKey(dateKey)) ?? 0,
        ),
      );
    }

    return result;
  }

  // GET ACHIEVEMENTS

  static Future<List<Achievement>> getAchievements() async {
    final prefs = await SharedPreferences.getInstance();

    final totalWords =
        prefs.getInt(_totalWordsLearnedKey) ?? 0;

    final totalActivities =
        prefs.getInt(_totalActivitiesKey) ?? 0;

    final totalSessions =
        prefs.getInt(_totalSpeakingSessionsKey) ?? 0;

    final totalReviews =
        prefs.getInt(_totalVocabularyReviewsKey) ?? 0;

    final masteredWords =
        await SpacedRepetitionService.getMasteredCount();

    final streak = await getCurrentStreak();

    return [
      Achievement(
        id: 'first_steps',
        title: 'First Steps',
        description: 'Complete your first learning activity.',
        emoji: '🌱',
        target: 1,
        progress: totalActivities,
        unlocked: totalActivities >= 1,
      ),
      Achievement(
        id: 'word_collector',
        title: 'Word Collector',
        description: 'Learn 50 English words.',
        emoji: '📚',
        target: 50,
        progress: totalWords,
        unlocked: totalWords >= 50,
      ),
      Achievement(
        id: 'vocabulary_master',
        title: 'Vocabulary Master',
        description: 'Learn 100 English words.',
        emoji: '🏆',
        target: 100,
        progress: totalWords,
        unlocked: totalWords >= 100,
      ),
      Achievement(
        id: 'speaking_starter',
        title: 'Speaking Starter',
        description: 'Complete your first speaking session.',
        emoji: '🎤',
        target: 1,
        progress: totalSessions,
        unlocked: totalSessions >= 1,
      ),
      Achievement(
        id: 'consistency_champion',
        title: 'Consistency Champion',
        description: 'Maintain a 7-day learning streak.',
        emoji: '🔥',
        target: 7,
        progress: streak,
        unlocked: streak >= 7,
      ),
      Achievement(
        id: 'speaking_pro',
        title: 'Speaking Pro',
        description: 'Complete 30 speaking sessions.',
        emoji: '⭐',
        target: 30,
        progress: totalSessions,
        unlocked: totalSessions >= 30,
      ),
      Achievement(
        id: 'revision_rookie',
        title: 'Revision Rookie',
        description: 'Complete 10 vocabulary reviews.',
        emoji: '🔄',
        target: 10,
        progress: totalReviews,
        unlocked: totalReviews >= 10,
      ),
      Achievement(
        id: 'memory_builder',
        title: 'Memory Builder',
        description: 'Complete 50 vocabulary reviews.',
        emoji: '🧠',
        target: 50,
        progress: totalReviews,
        unlocked: totalReviews >= 50,
      ),
      Achievement(
        id: 'memory_champion',
        title: 'Memory Champion',
        description: 'Master 25 vocabulary words.',
        emoji: '🏅',
        target: 25,
        progress: masteredWords,
        unlocked: masteredWords >= 25,
      ),
      Achievement(
        id: 'revision_legend',
        title: 'Revision Legend',
        description: 'Complete 100 vocabulary reviews.',
        emoji: '👑',
        target: 100,
        progress: totalReviews,
        unlocked: totalReviews >= 100,
      ),
    ];
  }

  // SAVE AN ACTIVE DAY

  static Future<void> _recordActiveDay(
    SharedPreferences prefs,
    String today,
  ) async {
    final activeDays =
        prefs.getStringList(_activeDaysKey) ?? [];

    if (!activeDays.contains(today)) {
      activeDays.add(today);
      await prefs.setStringList(_activeDaysKey, activeDays);
    }
  }

  // GET TODAY'S PROGRESS

  static Future<ProgressSummary> getTodayProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();

    final words = prefs.getStringList(_wordsKey(today)) ?? [];
    final activities = prefs.getInt(_activitiesKey(today)) ?? 0;
    final streak = await getCurrentStreak();

    // Read the daily goal saved in Settings.
    final savedGoal = prefs.getInt(_dailyGoalKey);
    final currentGoal = savedGoal == null
        ? dailyGoal
        : savedGoal.clamp(5, 30);

    return ProgressSummary(
      wordsLearned: words.length,
      dailyGoal: currentGoal,
      activitiesCompleted: activities,
      currentStreak: streak,
    );
  }

  // CURRENT STREAK

  static Future<int> getCurrentStreak() async {
    final prefs = await SharedPreferences.getInstance();

    final activeDays =
        prefs.getStringList(_activeDaysKey) ?? [];

    final activeDates = activeDays.toSet();

    final today = DateTime.now();

    DateTime checkDate = DateTime(
      today.year,
      today.month,
      today.day,
    );

    if (!activeDates.contains(_formatDate(checkDate))) {
      checkDate = checkDate.subtract(
        const Duration(days: 1),
      );
    }

    int streak = 0;

    while (activeDates.contains(_formatDate(checkDate))) {
      streak++;
      checkDate = checkDate.subtract(
        const Duration(days: 1),
      );
    }

    return streak;
  }

  // FORMAT DATE

  static String _formatDate(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // RESET TODAY'S PROGRESS (FOR TESTING)

  static Future<void> resetTodayProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();

    final todayWords =
        prefs.getStringList(_wordsKey(today)) ?? [];

    final totalWords =
        prefs.getInt(_totalWordsLearnedKey) ?? 0;

    await prefs.setInt(
      _totalWordsLearnedKey,
      (totalWords - todayWords.length)
          .clamp(0, totalWords)
          .toInt(),
    );

    final todayActivities =
        prefs.getInt(_activitiesKey(today)) ?? 0;

    final totalActivities =
        prefs.getInt(_totalActivitiesKey) ?? 0;

    await prefs.setInt(
      _totalActivitiesKey,
      (totalActivities - todayActivities)
          .clamp(0, totalActivities)
          .toInt(),
    );

    await prefs.remove(_wordsKey(today));
    await prefs.remove(_activitiesKey(today));

    await prefs.remove(_todaySpeakingSessionsKey(today));
    await prefs.remove(_todaySpeakingWordsKey(today));
    await prefs.remove(_todaySpeakingDurationKey(today));

    // Reset today's review counter.
    // Lifetime vocabulary review total is preserved.
    await prefs.remove(_todayVocabularyReviewsKey(today));

    final activeDays =
        prefs.getStringList(_activeDaysKey) ?? [];

    activeDays.remove(today);

    await prefs.setStringList(_activeDaysKey, activeDays);
  }
}


