class UserPreferences {
  final String languageCode;
  final String learningMode;

  const UserPreferences({
    required this.languageCode,
    required this.learningMode,
  });

  UserPreferences copyWith({String? languageCode, String? learningMode}) {
    return UserPreferences(
      languageCode: languageCode ?? this.languageCode,
      learningMode: learningMode ?? this.learningMode,
    );
  }
}
