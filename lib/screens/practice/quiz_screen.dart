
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
  final Random _random = Random();

  List<VocabularyWord> _questions = [];
  List<String> _options = [];

  int _currentQuestion = 0;
  int _score = 0;
  int? _selectedAnswer;

  bool _answered = false;
  bool _isLoading = true;
  bool _isRecordingAnswer = false;
  bool _activityRecorded = false;

  String? _errorMessage;

  bool get _isCompleted =>
      _questions.isNotEmpty &&
      _currentQuestion >= _questions.length;

  VocabularyWord get _currentWord =>
      _questions[_currentQuestion];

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

  void _resetQuiz() {
    _questions = [];
    _options = [];
    _currentQuestion = 0;
    _score = 0;
    _selectedAnswer = null;
    _answered = false;
    _isRecordingAnswer = false;
    _activityRecorded = false;
    _errorMessage = null;
  }

  Future<void> _loadDailyQuiz() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final words = await DailyVocabularyService.getDailyWords(
        widget.learningMode,
      );

      if (!mounted) return;

      if (words.isEmpty) {
        setState(() {
          _questions = [];
          _isLoading = false;
        });
        return;
      }

      final shuffledWords = List<VocabularyWord>.from(words)
        ..shuffle(_random);

      setState(() {
        _questions = shuffledWords;
        _currentQuestion = 0;
        _score = 0;
        _activityRecorded = false;
        _isLoading = false;

        _prepareOptions();
      });
    } catch (error) {
      debugPrint('Daily quiz loading error: $error');

      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to load today\'s quiz.';
        _isLoading = false;
      });
    }
  }

  void _prepareOptions() {
    if (_questions.isEmpty ||
        _currentQuestion >= _questions.length) {
      _options = [];
      return;
    }

    final correctMeaning = _currentWord.meaning;

    final otherMeanings = VocabularyData.dailyWords
        .where((word) => word.id != _currentWord.id)
        .map((word) => word.meaning.trim())
        .where(
          (meaning) =>
              meaning.isNotEmpty &&
              meaning != correctMeaning.trim(),
        )
        .toSet()
        .toList();

    otherMeanings.shuffle(_random);

    _options = [
      correctMeaning,
      ...otherMeanings.take(3),
    ];

    _options.shuffle(_random);

    _selectedAnswer = null;
    _answered = false;
    _isRecordingAnswer = false;
  }

  Future<void> _selectAnswer(int index) async {
    if (_answered ||
        _isRecordingAnswer ||
        index < 0 ||
        index >= _options.length) {
      return;
    }

    final isCorrect = _options[index] == _currentWord.meaning;
    final wordId = _currentWord.id;

    setState(() {
      _selectedAnswer = index;
      _answered = true;
      _isRecordingAnswer = true;

      if (isCorrect) {
        _score++;
      }
    });

    try {
      await ProgressService.recordVocabularyReview(
        wordId: wordId,
        remembered: isCorrect,
      );
    } catch (error) {
      debugPrint('Unable to record quiz review: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isRecordingAnswer = false;
        });
      }
    }
  }

  Future<void> _nextQuestion() async {
    if (_isRecordingAnswer || !_answered) return;

    if (_currentQuestion < _questions.length - 1) {
      setState(() {
        _currentQuestion++;
        _prepareOptions();
      });
    } else {
      setState(() {
        _currentQuestion = _questions.length;
      });

      await _recordQuizCompletion();
    }
  }

  Future<void> _recordQuizCompletion() async {
    if (_activityRecorded) return;

    _activityRecorded = true;

    try {
      await ProgressService.recordActivity();
    } catch (error) {
      debugPrint('Unable to record quiz completion: $error');
    }
  }

  Future<void> _restartQuiz() async {
    if (!mounted) return;

    setState(() {
      _questions.shuffle(_random);
      _currentQuestion = 0;
      _score = 0;
      _activityRecorded = false;
      _prepareOptions();
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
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
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppTheme.secondary,
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    if (_questions.isEmpty) {
      return _buildEmptyState();
    }

    if (_isCompleted) {
      return _buildResultScreen();
    }

    return _buildQuestionScreen();
  }

  Widget _buildErrorState() {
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
              _errorMessage!,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadDailyQuiz,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.quiz_rounded,
              size: 65,
              color: AppTheme.secondary,
            ),
            const SizedBox(height: 20),
            const Text(
              'No Quiz Questions Available',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Your daily vocabulary words will appear here when available.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _loadDailyQuiz,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionScreen() {
    final word = _currentWord;
    final progress =
        (_currentQuestion + 1) / _questions.length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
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
                'Question ${_currentQuestion + 1} of ${_questions.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Score: $_score',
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

          _buildQuestionCard(word),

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
            _options.length,
            _buildOption,
          ),

          if (_answered) ...[
            const SizedBox(height: 12),
            _buildFeedback(),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isRecordingAnswer
                    ? null
                    : _nextQuestion,
                child: _isRecordingAnswer
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _currentQuestion == _questions.length - 1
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

  Widget _buildQuestionCard(VocabularyWord word) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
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
    );
  }

  Widget _buildOption(int index) {
    final option = _options[index];
    final isSelected = _selectedAnswer == index;
    final isCorrect = option == _currentWord.meaning;

    Color borderColor = AppTheme.border;
    Color backgroundColor = AppTheme.surface;

    if (_answered && isCorrect) {
      borderColor = AppTheme.secondary;
      backgroundColor =
          AppTheme.secondary.withValues(alpha: 0.09);
    } else if (_answered && isSelected && !isCorrect) {
      borderColor = Colors.red;
      backgroundColor = Colors.red.withValues(alpha: 0.06);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: _answered || _isRecordingAnswer
            ? null
            : () => _selectAnswer(index),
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
                  option,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              if (_answered && isCorrect)
                const Icon(
                  Icons.check_circle,
                  color: AppTheme.secondary,
                ),
              if (_answered && isSelected && !isCorrect)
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
        _options[_selectedAnswer!] == _currentWord.meaning;

    final translation =
        _currentWord.translations[widget.languageCode];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
              color: isCorrect
                  ? AppTheme.secondary
                  : Colors.orange,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Meaning: ${_currentWord.meaning}',
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textPrimary,
            ),
          ),
          if (translation != null &&
              translation.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              'Your language: $translation',
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Example: ${_currentWord.example}',
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textPrimary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultScreen() {
    final percentage =
        (_score / _questions.length * 100).round();

    final message = percentage >= 80
        ? 'Excellent work! Keep it up.'
        : percentage >= 50
            ? 'Good effort! Keep practising.'
            : 'Keep learning. You will improve!';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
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
              '$_score correct out of ${_questions.length} questions',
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
              child: ElevatedButton.icon(
                onPressed: _restartQuiz,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Try Again'),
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
