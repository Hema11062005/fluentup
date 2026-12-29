
import 'package:shared_preferences/shared_preferences.dart';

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

    return (wordsLearned / dailyGoal).clamp(0.0, 1.0);
  }

  bool get goalCompleted => wordsLearned >= dailyGoal;
}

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

class ProgressService {
  static const int dailyGoal = 10;

  static const String _activeDaysKey = 'fluentup_active_days';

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

  // DATE HELPERS

  static String _todayKey() {
    final now = DateTime.now();

    final year = now.year.toString();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  static String _wordsKey(String date) {
    return 'fluentup_words_$date';
  }

  static String _activitiesKey(String date) {
    return 'fluentup_activities_$date';
  }

  // RECORD A LEARNED WORD

  static Future<void> recordWordLearned(int wordId) async {
    final prefs = await SharedPreferences.getInstance();

    final today = _todayKey();

    final words = prefs.getStringList(_wordsKey(today)) ?? [];

    final wordIdString = wordId.toString();

    if (words.contains(wordIdString)) {
      return;
    }

    words.add(wordIdString);

    await prefs.setStringList(_wordsKey(today), words);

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

    await _recordActiveDay(prefs, today);
  }

  // RECORD A SPEAKING SESSION
  // This method records analytics only.
  // Call recordActivity() separately when the activity is completed.

  static Future<void> recordSpeakingSession({
    required int wordsSpoken,
    required int durationSeconds,
  }) async {
    final safeWords = wordsSpoken < 0 ? 0 : wordsSpoken;
    final safeDuration = durationSeconds < 0 ? 0 : durationSeconds;

    if (safeWords == 0 && safeDuration == 0) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();

    // All-time totals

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

    // Today's totals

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

  // SAVE AN ACTIVE DAY

  static Future<void> _recordActiveDay(
    SharedPreferences prefs,
    String today,
  ) async {
    final activeDays = prefs.getStringList(_activeDaysKey) ?? [];

    if (!activeDays.contains(today)) {
      activeDays.add(today);

      await prefs.setStringList(
        _activeDaysKey,
        activeDays,
      );
    }
  }

  // GET TODAY'S PROGRESS

  static Future<ProgressSummary> getTodayProgress() async {
    final prefs = await SharedPreferences.getInstance();

    final today = _todayKey();

    final words = prefs.getStringList(_wordsKey(today)) ?? [];

    final activities = prefs.getInt(_activitiesKey(today)) ?? 0;

    final streak = await getCurrentStreak();

    return ProgressSummary(
      wordsLearned: words.length,
      dailyGoal: dailyGoal,
      activitiesCompleted: activities,
      currentStreak: streak,
    );
  }

  // CALCULATE CURRENT STREAK

  static Future<int> getCurrentStreak() async {
    final prefs = await SharedPreferences.getInstance();

    final activeDays = prefs.getStringList(_activeDaysKey) ?? [];

    final activeDates = activeDays.toSet();

    final today = DateTime.now();

    DateTime checkDate = DateTime(
      today.year,
      today.month,
      today.day,
    );

    final todayString = _formatDate(checkDate);

    if (!activeDates.contains(todayString)) {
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

    await prefs.remove(_wordsKey(today));
    await prefs.remove(_activitiesKey(today));

    await prefs.remove(_todaySpeakingSessionsKey(today));
    await prefs.remove(_todaySpeakingWordsKey(today));
    await prefs.remove(_todaySpeakingDurationKey(today));

    final activeDays = prefs.getStringList(_activeDaysKey) ?? [];

    activeDays.remove(today);

    await prefs.setStringList(
      _activeDaysKey,
      activeDays,
    );
  }
}

