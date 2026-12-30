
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
  final FlutterTts _flutterTts = FlutterTts();

  List<VocabularyWord> _words = [];

  int _currentIndex = 0;
  int _learnedCount = 0;
  int _practiceCount = 0;

  bool _isRevealed = false;
  bool _isLoading = true;
  bool _isSavingReview = false;

  String? _errorMessage;

  final Set<int> _answeredIds = {};

  bool get _isCompleted =>
      _words.isNotEmpty && _answeredIds.length == _words.length;

  VocabularyWord get _currentWord => _words[_currentIndex];

  @override
  void initState() {
    super.initState();
    _configureTts();
    _loadDailyWords();
  }

  Future<void> _configureTts() async {
    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.setPitch(1.0);
    } catch (e) {
      debugPrint('TTS configuration error: $e');
    }
  }

  @override
  void didUpdateWidget(covariant FlashcardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.learningMode != widget.learningMode ||
        oldWidget.languageCode != widget.languageCode) {
      _resetSession();
      _loadDailyWords();
    }
  }

  Future<void> _loadDailyWords() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final dailyWords = await DailyVocabularyService.getDailyWords(
        widget.learningMode,
      );

      if (!mounted) return;

      setState(() {
        _words = dailyWords;
        _currentIndex = 0;
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Flashcard loading error: $error');

      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to load today\'s flashcards.';
        _isLoading = false;
      });
    }
  }

  void _resetSession() {
    _currentIndex = 0;
    _learnedCount = 0;
    _practiceCount = 0;
    _isRevealed = false;
    _isSavingReview = false;
    _answeredIds.clear();
    _words = [];
  }

  Future<void> _speakWord() async {
    if (_words.isEmpty || _isSavingReview) return;

    try {
      await _flutterTts.stop();
      await _flutterTts.speak(_currentWord.word);
    } catch (e) {
      debugPrint('TTS playback error: $e');

      if (!mounted) return;

      _showMessage('Unable to play pronunciation.');
    }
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

  void _revealCard() {
    if (_isSavingReview || _isRevealed) return;

    setState(() {
      _isRevealed = true;
    });
  }

  Future<void> _markAnswer(bool learned) async {
    if (_words.isEmpty || _isSavingReview || !_isRevealed) {
      return;
    }

    final word = _currentWord;

    if (_answeredIds.contains(word.id)) return;

    setState(() {
      _isSavingReview = true;
    });

    try {
      await ProgressService.recordVocabularyReview(
        wordId: word.id,
        remembered: learned,
      );

      if (!mounted) return;

      setState(() {
        _answeredIds.add(word.id);

        if (learned) {
          _learnedCount++;
        } else {
          _practiceCount++;
        }

        if (_currentIndex < _words.length - 1) {
          _currentIndex++;
        }

        _isRevealed = false;
        _isSavingReview = false;
      });
    } catch (error) {
      debugPrint('Flashcard review save error: $error');

      if (!mounted) return;

      setState(() {
        _isSavingReview = false;
      });

      _showMessage(
        'Unable to save your review. Please try again.',
      );
    }
  }

  Future<void> _restartFlashcards() async {
    await _flutterTts.stop();

    if (!mounted) return;

    setState(() {
      _resetSession();
      _isLoading = true;
    });

    // Restart the same daily flashcard set.
    await _loadDailyWords();
  }

  @override
  void dispose() {
    _flutterTts.stop();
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

    if (_words.isEmpty) {
      return _buildEmptyState();
    }

    if (_isCompleted) {
      return _completionView();
    }

    return _flashcardView();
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
              onPressed: _loadDailyWords,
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
              Icons.style_rounded,
              size: 65,
              color: AppTheme.secondary,
            ),
            const SizedBox(height: 20),
            Text(
              'No Flashcards Available',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'There are no vocabulary words assigned for this learning level today.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _loadDailyWords,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _flashcardView() {
    final word = _currentWord;

    final explanation =
        word.translations[widget.languageCode] ?? word.meaning;

    final progress = _answeredIds.length / _words.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daily Vocabulary Practice',
            style: TextStyle(
              fontSize: 23,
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
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Card ${_currentIndex + 1} of ${_words.length}'),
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
          const SizedBox(height: 22),
          Expanded(
            child: GestureDetector(
              onTap: _isSavingReview
                  ? null
                  : () {
                      setState(() {
                        _isRevealed = !_isRevealed;
                      });
                    },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(26),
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
                  child: _isRevealed
                      ? _answerSide(word, explanation)
                      : _questionSide(word),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (!_isRevealed)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _revealCard,
                icon: const Icon(Icons.visibility_rounded),
                label: const Text('Reveal Meaning'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            )
          else
            _buildAnswerButtons(),
          if (_isSavingReview) ...[
            const SizedBox(height: 12),
            const Center(
              child: CircularProgressIndicator(
                color: AppTheme.secondary,
              ),
            ),
          ],
        ],
      ),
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
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        IconButton(
          onPressed: _speakWord,
          icon: const Icon(
            Icons.volume_up_rounded,
            color: AppTheme.secondary,
            size: 32,
          ),
          tooltip: 'Listen to pronunciation',
        ),
        const SizedBox(height: 20),
        const Text(
          'Try to remember the meaning.',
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
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 38,
            color: AppTheme.secondary,
          ),
          const SizedBox(height: 16),
          Text(
            word.word,
            textAlign: TextAlign.center,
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
          _detail(
            'Synonyms',
            word.synonyms.isEmpty
                ? 'Not available'
                : word.synonyms.join(', '),
          ),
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
            textAlign: TextAlign.center,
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

  Widget _buildAnswerButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isSavingReview
                ? null
                : () => _markAnswer(false),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Need Practice'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.orange,
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: Colors.orange),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isSavingReview
                ? null
                : () => _markAnswer(true),
            icon: const Icon(Icons.check_circle_rounded),
            label: const Text('Got It'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _completionView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              size: 82,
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
            const SizedBox(height: 26),
            _result('Got It', _learnedCount),
            _result('Need Practice', _practiceCount),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _restartFlashcards,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Practice Again'),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back'),
            ),
          ],
        ),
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
