
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/progress_service.dart';

class SentencePracticeScreen extends StatefulWidget {
  final String languageCode;
  final String learningMode;

  const SentencePracticeScreen({
    super.key,
    required this.languageCode,
    required this.learningMode,
  });

  @override
  State<SentencePracticeScreen> createState() =>
      _SentencePracticeScreenState();
}

class _SentencePracticeScreenState
    extends State<SentencePracticeScreen> {
  final TextEditingController _answerController =
      TextEditingController();

  int _currentIndex = 0;
  bool _showFeedback = false;
  bool _isCorrect = false;

  final List<Map<String, String>> _questions = [
    {
      'question': 'Make a sentence using the word "Beautiful".',
      'example': 'The garden is beautiful.',
      'hint': 'Describe something you like.',
    },
    {
      'question': 'Make a sentence using the word "Confident".',
      'example': 'I am confident about my interview.',
      'hint': 'Talk about believing in yourself.',
    },
    {
      'question': 'Make a sentence using the word "Improve".',
      'example': 'I want to improve my English.',
      'hint': 'Talk about learning something.',
    },
    {
      'question': 'Make a sentence using the word "Achieve".',
      'example': 'I want to achieve my goals.',
      'hint': 'Talk about something you want to accomplish.',
    },
    {
      'question': 'Make a sentence using the word "Opportunity".',
      'example': 'This job is a great opportunity.',
      'hint': 'Talk about a chance to do something.',
    },
    {
      'question': 'Make a sentence using the word "Communication".',
      'example': 'Good communication is important at work.',
      'hint': 'Talk about speaking with others.',
    },
    {
      'question': 'Make a sentence using the word "Responsible".',
      'example': 'I am responsible for my work.',
      'hint': 'Talk about a duty or task.',
    },
    {
      'question': 'Make a sentence using the word "Experience".',
      'example': 'I gained experience during my internship.',
      'hint': 'Talk about something you have learned.',
    },
    {
      'question': 'Make a sentence using the word "Successful".',
      'example': 'Hard work helps people become successful.',
      'hint': 'Talk about reaching a goal.',
    },
    {
      'question': 'Make a sentence using the word "Creative".',
      'example': 'She has a creative idea.',
      'hint': 'Talk about an original idea.',
    },
  ];

  Map<String, String> get _currentQuestion =>
      _questions[_currentIndex];

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _checkAnswer() async {
    final answer = _answerController.text.trim();

    if (answer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write a sentence first.'),
        ),
      );
      return;
    }

    final words = answer
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;

    if (words < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Try writing at least 3 words.'),
        ),
      );
      return;
    }

    await ProgressService.recordActivity();

    if (!mounted) return;

    setState(() {
      _showFeedback = true;
      _isCorrect = true;
    });
  }

  void _nextQuestion() {
    setState(() {
      if (_currentIndex < _questions.length - 1) {
        _currentIndex++;
      } else {
        _currentIndex = 0;
      }

      _answerController.clear();
      _showFeedback = false;
      _isCorrect = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Sentence Practice'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            LinearProgressIndicator(
              value: (_currentIndex + 1) / _questions.length,
              backgroundColor: Colors.black12,
              valueColor: AlwaysStoppedAnimation<Color>(
                AppTheme.secondary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Question ${_currentIndex + 1} of ${_questions.length}',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.edit_note,
                    color: AppTheme.secondary,
                    size: 36,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _currentQuestion['question']!,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Hint: ${_currentQuestion['hint']}',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Your Sentence',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _answerController,
              enabled: !_showFeedback,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Write your sentence here...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 20),

            if (!_showFeedback)
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _checkAnswer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Check My Sentence',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

            if (_showFeedback) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF8F5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Color(0xFF16A085),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Good effort!',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Your sentence has been submitted. '
                      'Compare it with this example:',
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _currentQuestion['example']!,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _nextQuestion,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Next Sentence'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

