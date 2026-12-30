
class UserPreferences {
  final String languageCode;
  final String learningMode;
  final int dailyWordGoal;
  final int dailyStudyMinutes;
  final List<String> learningGoals;
  final int assessmentScore;
  final bool assessmentCompleted;

  const UserPreferences({
    required this.languageCode,
    required this.learningMode,
    this.dailyWordGoal = 10,
    this.dailyStudyMinutes = 15,
    this.learningGoals = const ['vocabulary', 'speaking'],
    this.assessmentScore = 0,
    this.assessmentCompleted = false,
  });

  UserPreferences copyWith({
    String? languageCode,
    String? learningMode,
    int? dailyWordGoal,
    int? dailyStudyMinutes,
    List<String>? learningGoals,
    int? assessmentScore,
    bool? assessmentCompleted,
  }) {
    return UserPreferences(
      languageCode: languageCode ?? this.languageCode,
      learningMode: learningMode ?? this.learningMode,
      dailyWordGoal: dailyWordGoal ?? this.dailyWordGoal,
      dailyStudyMinutes: dailyStudyMinutes ?? this.dailyStudyMinutes,
      learningGoals: learningGoals ?? this.learningGoals,
      assessmentScore: assessmentScore ?? this.assessmentScore,
      assessmentCompleted:
          assessmentCompleted ?? this.assessmentCompleted,
    );
  }
}
