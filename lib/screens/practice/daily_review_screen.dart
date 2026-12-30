
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/vocabulary/vocabulary_word.dart';
import '../../services/daily_vocabulary_service.dart';
import '../../services/progress_service.dart';
import '../../services/spaced_repetition_service.dart';

class DailyReviewScreen extends StatefulWidget {
  const DailyReviewScreen({super.key});

  @override
  State<DailyReviewScreen> createState() =>
      _DailyReviewScreenState();
}

class _DailyReviewScreenState extends State<DailyReviewScreen> {
  List<VocabularyWord> _words = [];

  int _currentIndex = 0;

  bool _isLoading = true;
  bool _isRevealed = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadDueWords();
  }

  // LOAD WORDS THAT ARE DUE FOR REVISION

  Future<void> _loadDueWords() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final dueIds =
          await SpacedRepetitionService.getDueWordIds();

      final words =
          DailyVocabularyService.getWordsByIds(dueIds);

      if (!mounted) return;

      setState(() {
        _words = words;
        _currentIndex = 0;
        _isRevealed = false;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load revision words: $e'),
        ),
      );
    }
  }

  // REVEAL WORD MEANING

  void _revealAnswer() {
    setState(() {
      _isRevealed = true;
    });
  }

  // RECORD REVIEW RESULT

  Future<void> _submitReview(bool remembered) async {
    if (_isSaving || _currentIndex >= _words.length) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final word = _words[_currentIndex];

    try {
      await ProgressService.recordVocabularyReview(
        wordId: word.id,
        remembered: remembered,
      );

      if (!mounted) return;

      setState(() {
        _words.removeAt(_currentIndex);
        _isRevealed = false;
        _isSaving = false;
      });

      if (_words.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Great job! You completed your review.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save review: $e'),
        ),
      );
    }
  }

  // BUILD LOADING SCREEN

  Widget _buildLoading() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  // BUILD EMPTY STATE

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '🎉',
              style: TextStyle(fontSize: 64),
            ),
            const SizedBox(height: 20),
            Text(
              'You are all caught up!',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'There are no vocabulary words waiting for revision. '
              'Come back when your next review is due.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: _loadDueWords,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }

  // BUILD REVIEW CARD

  Widget _buildReviewCard() {
    final word = _words[_currentIndex];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 16),

          LinearProgressIndicator(
            value: (_currentIndex + 1) / _words.length,
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
          ),

          const SizedBox(height: 12),

          Text(
            'Word ${_currentIndex + 1} of ${_words.length}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),

          const SizedBox(height: 30),

          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    size: 40,
                    color: Colors.blue,
                  ),

                  const SizedBox(height: 20),

                  Text(
                    word.word,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),

                  const SizedBox(height: 20),

                  if (_isRevealed) ...[
                    const Divider(),

                    const SizedBox(height: 16),

                    Text(
                      'Meaning',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      word.meaning,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge,
                    ),

                    const SizedBox(height: 20),

                    Text(
                      'Example',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      word.example,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium,
                    ),
                  ] else ...[
                    const Text(
                      'Try to remember the meaning of this word.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 20),

                    ElevatedButton.icon(
                      onPressed:
                          _isSaving ? null : _revealAnswer,
                      icon: const Icon(Icons.visibility),
                      label: const Text('Reveal Meaning'),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 30),

          if (_isRevealed) ...[
            const Text(
              'Did you remember this word?',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () => _submitReview(false),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Need Practice'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () => _submitReview(true),
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Got It'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            if (_isSaving) ...[
              const SizedBox(height: 20),
              const CircularProgressIndicator(),
            ],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Review'),
        centerTitle: true,
      ),
      body: _isLoading
          ? _buildLoading()
          : _words.isEmpty
              ? _buildEmptyState()
              : _buildReviewCard(),
    );
  }
}

