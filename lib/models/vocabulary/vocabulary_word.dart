class VocabularyWord {
  final int id;
  final String word;
  final String pronunciation;
  final String meaning;
  final String example;
  final List<String> synonyms;
  final List<String> antonyms;
  final String level;
  final Map<String, String> translations;

  const VocabularyWord({
    required this.id,
    required this.word,
    required this.pronunciation,
    required this.meaning,
    required this.example,
    required this.synonyms,
    required this.antonyms,
    required this.level,
    required this.translations,
  });
}
