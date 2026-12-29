
import 'package:shared_preferences/shared_preferences.dart';

class SpeakingChallengeService {
  static const String _completedDaysKey =
      'fluentup_speaking_challenge_completed_days';

  static Future<Set<int>> getCompletedDays() async {
    final prefs = await SharedPreferences.getInstance();

    final savedDays = prefs.getStringList(_completedDaysKey) ?? [];

    return savedDays
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
  }

  static Future<bool> isDayCompleted(int day) async {
    final completedDays = await getCompletedDays();
    return completedDays.contains(day);
  }

  static Future<void> completeDay(int day) async {
    final prefs = await SharedPreferences.getInstance();

    final completedDays = await getCompletedDays();

    completedDays.add(day);

    await prefs.setStringList(
      _completedDaysKey,
      completedDays.map((day) => day.toString()).toList(),
    );
  }

  static Future<void> undoDay(int day) async {
    final prefs = await SharedPreferences.getInstance();

    final completedDays = await getCompletedDays();

    completedDays.remove(day);

    await prefs.setStringList(
      _completedDaysKey,
      completedDays.map((day) => day.toString()).toList(),
    );
  }

  static Future<int> getCompletedCount() async {
    final completedDays = await getCompletedDays();
    return completedDays.length;
  }

  static Future<void> resetChallenge() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_completedDaysKey);
  }
}
