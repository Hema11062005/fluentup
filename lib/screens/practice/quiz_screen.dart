
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/vocabulary_data.dart';
import '../../models/vocabulary/vocabulary_word.dart';
import '../../services/daily_vocabulary_service.dart';
import '../../services/progress_service.dart';

class QuizScreen extends StatefulWidget {
  final String languageCode;
  final String learningMode;

  const QuizScreen({
    super.key,
    required this.languageCode,
    required this.learningMode,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<VocabularyWord> questions = [];

  int currentQuestion = 0;
  int score = 0;
  int? selectedAnswer;

  bool answered = false;
  bool isLoading = true;
  bool activityRecorded = false;
  bool isRecordingAnswer = false;

  String? errorMessage;

  List<String> currentOptions = [];

  @override
  void initState() {
    super.initState();
    _loadDailyQuiz();
  }

  @override
  void didUpdateWidget(covariant QuizScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.learningMode != widget.learningMode ||
        oldWidget.languageCode != widget.languageCode) {
      _resetQuiz();
      _loadDailyQuiz();
    }
  }

  Future<void> _loadDailyQuiz() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final dailyWords = await DailyVocabularyService.getDailyWords(
        widget.learningMode,
      );

      if (!mounted) return;

      setState(() {
        questions = List<VocabularyWord>.from(dailyWords);
        questions.shuffle(Random());

        currentQuestion = 0;
        score = 0;
        isLoading = false;
        activityRecorded = false;

        if (questions.isNotEmpty) {
          _prepareOptions();
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to load today\'s quiz.';
        isLoading = false;
      });
    }
  }

  VocabularyWord get currentWord => questions[currentQuestion];

  void _prepareOptions() {
    final correctMeaning = currentWord.meaning;

    final otherMeanings = VocabularyData.dailyWords
        .where((word) => word.id != currentWord.id)
        .map((word) => word.meaning)
        .where((meaning) => meaning != correctMeaning)
        .toSet()
        .toList();

    otherMeanings.shuffle(Random());

    currentOptions = [
      correctMeaning,
      ...otherMeanings.take(3),
    ];

    currentOptions.shuffle(Random());

    selectedAnswer = null;
    answered = false;
    isRecordingAnswer = false;
  }

  Future<void> _selectAnswer(int index) async {
    if (answered || isRecordingAnswer) return;

    final isCorrect = currentOptions[index] == currentWord.meaning;
    final wordId = currentWord.id;

    setState(() {
      selectedAnswer = index;
      answered = true;
      isRecordingAnswer = true;

      if (isCorrect) {
        score++;
      }
    });

    try {
      await ProgressService.recordVocabularyReview(
        wordId: wordId,
        remembered: isCorrect,
      );
    } catch (error) {
      debugPrint('Unable to record quiz vocabulary review: $error');
    } finally {
      if (mounted) {
        setState(() {
          isRecordingAnswer = false;
        });
      }
    }
  }

  Future<void> _nextQuestion() async {
    if (isRecordingAnswer) return;

    if (currentQuestion < questions.length - 1) {
      setState(() {
        currentQuestion++;
        _prepareOptions();
      });
    } else {
      setState(() {
        currentQuestion = questions.length;
      });

      await _recordQuizCompletion();
    }
  }

  Future<void> _recordQuizCompletion() async {
    if (activityRecorded) return;

    activityRecorded = true;

    try {
      await ProgressService.recordActivity();
    } catch (error) {
      debugPrint('Unable to record quiz activity: $error');
    }
  }

  void _resetQuiz() {
    questions = [];
    currentQuestion = 0;
    score = 0;
    selectedAnswer = null;
    answered = false;
    activityRecorded = false;
    isRecordingAnswer = false;
    currentOptions = [];
  }

  void _restartQuiz() {
    setState(() {
      questions.shuffle(Random());

      currentQuestion = 0;
      score = 0;
      selectedAnswer = null;
      answered = false;
      activityRecorded = false;
      isRecordingAnswer = false;

      _prepareOptions();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Daily Vocabulary Quiz'),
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
                onPressed: _loadDailyQuiz,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (questions.isEmpty) {
      return const Center(
        child: Text('No quiz questions available for this level.'),
      );
    }

    final isCompleted = currentQuestion >= questions.length;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: isCompleted
          ? _buildResultScreen()
          : _buildQuestionScreen(),
    );
  }

  Widget _buildQuestionScreen() {
    final word = currentWord;
    final progress = (currentQuestion + 1) / questions.length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Test Your Vocabulary',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose the correct meaning of each word.',
            style: TextStyle(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${currentQuestion + 1} of ${questions.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Score: $score',
                style: const TextStyle(
                  color: AppTheme.secondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              children: [
                const Text(
                  'WHAT IS THE MEANING OF',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  word.word,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.primary,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  word.pronunciation,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Select your answer',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(
            currentOptions.length,
            (index) => _buildOption(index),
          ),
          if (answered) ...[
            const SizedBox(height: 8),
            _buildFeedback(),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isRecordingAnswer ? null : _nextQuestion,
                child: isRecordingAnswer
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        currentQuestion == questions.length - 1
                            ? 'View Results'
                            : 'Next Question',
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOption(int index) {
    final isSelected = selectedAnswer == index;
    final isCorrect = currentOptions[index] == currentWord.meaning;

    Color borderColor = AppTheme.border;
    Color backgroundColor = Colors.white;

    if (answered && isCorrect) {
      borderColor = AppTheme.secondary;
      backgroundColor = AppTheme.secondary.withValues(alpha: 0.09);
    } else if (answered && isSelected && !isCorrect) {
      borderColor = Colors.red;
      backgroundColor = Colors.red.withValues(alpha: 0.06);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _selectAnswer(index),
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: borderColor,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: AppTheme.background,
                child: Text(
                  String.fromCharCode(65 + index),
                  style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  currentOptions[index],
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              if (answered && isCorrect)
                const Icon(
                  Icons.check_circle,
                  color: AppTheme.secondary,
                ),
              if (answered && isSelected && !isCorrect)
                const Icon(
                  Icons.cancel,
                  color: Colors.red,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeedback() {
    final isCorrect =
        currentOptions[selectedAnswer!] == currentWord.meaning;

    final explanation =
        currentWord.translations[widget.languageCode] ??
            currentWord.meaning;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isCorrect
            ? AppTheme.secondary.withValues(alpha: 0.09)
            : Colors.orange.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isCorrect ? 'Correct Answer!' : 'Not Quite!',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isCorrect ? AppTheme.secondary : Colors.orange,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'English meaning: ${currentWord.meaning}',
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Explanation: $explanation',
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultScreen() {
    final percentage = (score / questions.length * 100).round();

    String message;

    if (percentage >= 80) {
      message = 'Excellent work! Keep it up.';
    } else if (percentage >= 50) {
      message = 'Good effort! Keep practising.';
    } else {
      message = 'Keep learning. You will improve!';
    }

    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              size: 85,
              color: AppTheme.secondary,
            ),
            const SizedBox(height: 20),
            const Text(
              'Quiz Completed!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '$percentage%',
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: AppTheme.secondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$score correct out of ${questions.length} questions',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _restartQuiz,
                child: const Text('Try Again'),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to Practice'),
            ),
          ],
        ),
      ),
    );
  }
}
