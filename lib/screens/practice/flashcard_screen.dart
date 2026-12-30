
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../core/theme/app_theme.dart';
import '../../models/vocabulary/vocabulary_word.dart';
import '../../services/daily_vocabulary_service.dart';
import '../../services/progress_service.dart';

class FlashcardScreen extends StatefulWidget {
  final String languageCode;
  final String learningMode;

  const FlashcardScreen({
    super.key,
    required this.languageCode,
    required this.learningMode,
  });

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  final FlutterTts flutterTts = FlutterTts();

  List<VocabularyWord> words = [];

  int currentIndex = 0;
  int learnedCount = 0;
  int practiceCount = 0;

  bool isRevealed = false;
  bool isLoading = true;
  bool isSavingReview = false;

  String? errorMessage;

  final Set<int> answeredIds = {};

  @override
  void initState() {
    super.initState();
    _loadDailyWords();
  }

  @override
  void didUpdateWidget(covariant FlashcardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.learningMode != widget.learningMode) {
      _resetSession();
      _loadDailyWords();
    }
  }

  Future<void> _loadDailyWords() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final dailyWords = await DailyVocabularyService.getDailyWords(
        widget.learningMode,
      );

      if (!mounted) return;

      setState(() {
        words = dailyWords;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to load today\'s flashcards.';
        isLoading = false;
      });
    }
  }

  void _resetSession() {
    currentIndex = 0;
    learnedCount = 0;
    practiceCount = 0;
    isRevealed = false;
    isSavingReview = false;
    answeredIds.clear();
    words = [];
  }

  VocabularyWord get currentWord => words[currentIndex];

  Future<void> speakWord() async {
    if (words.isEmpty) return;

    await flutterTts.stop();
    await flutterTts.setLanguage('en-US');
    await flutterTts.setSpeechRate(0.45);
    await flutterTts.speak(currentWord.word);
  }

  // SAVE FLASHCARD REVIEW AND UPDATE PROGRESS

  Future<void> markAnswer(bool learned) async {
    if (words.isEmpty || isSavingReview) return;

    final wordId = currentWord.id;

    if (answeredIds.contains(wordId)) return;

    setState(() {
      isSavingReview = true;
    });

    try {
      await ProgressService.recordVocabularyReview(
        wordId: wordId,
        remembered: learned,
      );

      if (!mounted) return;

      setState(() {
        answeredIds.add(wordId);

        if (learned) {
          learnedCount++;
        } else {
          practiceCount++;
        }

        if (currentIndex < words.length - 1) {
          currentIndex++;
          isRevealed = false;
        }

        isSavingReview = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isSavingReview = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to save your review. Please try again.',
          ),
        ),
      );
    }
  }

  void restartFlashcards() {
    setState(() {
      _resetSession();
    });

    _loadDailyWords();
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Vocabulary Flashcards'),
        backgroundColor: AppTheme.background,
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppTheme.secondary,
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 55,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(height: 16),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loadDailyWords,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (words.isEmpty) {
      return const Center(
        child: Text(
          'No flashcards available for this level.',
        ),
      );
    }

    final isCompleted = answeredIds.length == words.length;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: isCompleted
          ? _completionView()
          : _flashcardView(),
    );
  }

  Widget _flashcardView() {
    final word = currentWord;

    final explanation =
        word.translations[widget.languageCode] ?? word.meaning;

    final progress = answeredIds.length / words.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Daily revision',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Remember, revise and improve your vocabulary.',
          style: TextStyle(
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 24),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Card ${currentIndex + 1} of ${words.length}'),
            Text('${(progress * 100).round()}% completed'),
          ],
        ),
        const SizedBox(height: 10),

        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppTheme.border,
            color: AppTheme.secondary,
          ),
        ),

        const SizedBox(height: 28),

        Expanded(
          child: GestureDetector(
            onTap: () {
              if (isSavingReview) return;

              setState(() {
                isRevealed = !isRevealed;
              });
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: AppTheme.border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: isRevealed
                    ? _answerSide(word, explanation)
                    : _questionSide(word),
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        if (!isRevealed)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                setState(() {
                  isRevealed = true;
                });
              },
              child: const Text('Reveal Meaning'),
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isSavingReview
                      ? null
                      : () => markAnswer(false),
                  child: const Text('Need Practice'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: isSavingReview
                      ? null
                      : () => markAnswer(true),
                  child: const Text('Got It'),
                ),
              ),
            ],
          ),

        if (isSavingReview)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Center(
              child: Text('Saving review...'),
            ),
          ),

        const SizedBox(height: 16),
      ],
    );
  }

  Widget _questionSide(VocabularyWord word) {
    return Column(
      key: const ValueKey('question'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.style_rounded,
          size: 42,
          color: AppTheme.secondary,
        ),
        const SizedBox(height: 24),
        Text(
          word.word,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.bold,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          word.pronunciation,
          style: const TextStyle(
            color: AppTheme.textSecondary,
          ),
        ),
        IconButton(
          onPressed: speakWord,
          icon: const Icon(
            Icons.volume_up_rounded,
            color: AppTheme.secondary,
            size: 30,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Tap the card to reveal its meaning',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _answerSide(
    VocabularyWord word,
    String explanation,
  ) {
    return SingleChildScrollView(
      key: const ValueKey('answer'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 38,
            color: AppTheme.secondary,
          ),
          const SizedBox(height: 16),
          Text(
            word.word,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 20),
          _detail('English Meaning', word.meaning),
          _detail('Your Language Explanation', explanation),
          _detail('Example', word.example),
          _detail('Synonyms', word.synonyms.join(', ')),
          _detail(
            'Antonyms',
            word.antonyms.isEmpty
                ? 'Not available'
                : word.antonyms.join(', '),
          ),
        ],
      ),
    );
  }

  Widget _detail(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.secondary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _completionView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            size: 80,
            color: AppTheme.secondary,
          ),
          const SizedBox(height: 20),
          const Text(
            'Great Work!',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'You completed all your flashcards.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          _result('Got It', learnedCount),
          _result('Need Practice', practiceCount),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: restartFlashcards,
              child: const Text('Practice Again'),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }

  Widget _result(String label, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text('$count'),
        ],
      ),
    );
  }
}

