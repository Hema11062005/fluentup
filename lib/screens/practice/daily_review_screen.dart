
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/vocabulary/vocabulary_word.dart';
import '../../services/daily_vocabulary_service.dart';
import '../../services/progress_service.dart';
import '../../services/spaced_repetition_service.dart';

class DailyReviewScreen extends StatefulWidget {
  const DailyReviewScreen({super.key});

  @override
  State<DailyReviewScreen> createState() => _DailyReviewScreenState();
}

class _DailyReviewScreenState extends State<DailyReviewScreen> {
  List<VocabularyWord> _words = [];

  int _reviewedCount = 0;
  int _totalDue = 0;

  bool _isLoading = true;
  bool _isRevealed = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadDueWords();
  }

  Future<void> _loadDueWords() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _isRevealed = false;
    });

    try {
      final dueIds = await SpacedRepetitionService.getDueWordIds();

      final words = DailyVocabularyService.getWordsByIds(dueIds);

      if (!mounted) return;

      setState(() {
        _words = words;
        _reviewedCount = 0;
        _totalDue = words.length;
        _isRevealed = false;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Unable to load revision words: $e');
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

  void _revealAnswer() {
    if (_isSaving || _words.isEmpty) return;

    setState(() {
      _isRevealed = true;
    });
  }

  Future<void> _submitReview(bool remembered) async {
    if (_isSaving || _words.isEmpty) return;

    setState(() {
      _isSaving = true;
    });

    final word = _words.first;

    try {
      await ProgressService.recordVocabularyReview(
        wordId: word.id,
        remembered: remembered,
      );

      if (!mounted) return;

      setState(() {
        _words.removeAt(0);
        _reviewedCount++;
        _isRevealed = false;
        _isSaving = false;
      });

      if (_words.isEmpty) {
        _showMessage(
          'Excellent! You completed all your due reviews.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showMessage('Unable to save review: $e');
    }
  }

  Widget _buildLoading() {
    return const Center(
      child: CircularProgressIndicator(
        color: AppTheme.secondary,
      ),
    );
  }

  Widget _buildHeader() {
    final progress = _totalDue == 0
        ? 0.0
        : (_reviewedCount / _totalDue).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Your revision progress',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            Text(
              '$_reviewedCount / $_totalDue',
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
            minHeight: 9,
            backgroundColor: AppTheme.border,
            valueColor: const AlwaysStoppedAnimation<Color>(
              AppTheme.secondary,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${_words.length} words remaining',
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildWordCard(VocabularyWord word) {
    return Card(
      elevation: 2,
      color: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: AppTheme.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.menu_book_rounded,
              size: 42,
              color: AppTheme.secondary,
            ),
            const SizedBox(height: 20),
            Text(
              word.word,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            if (_isRevealed) ...[
              const Divider(),
              const SizedBox(height: 18),
              _buildDetail(
                title: 'Meaning',
                content: word.meaning,
                icon: Icons.lightbulb_outline,
              ),
              const SizedBox(height: 22),
              _buildDetail(
                title: 'Example',
                content: word.example,
                icon: Icons.format_quote_rounded,
              ),
            ] else ...[
              const Text(
                'Think about the meaning before revealing the answer.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _revealAnswer,
                  icon: const Icon(Icons.visibility_rounded),
                  label: const Text('Reveal Meaning'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetail({
    required String title,
    required String content,
    required IconData icon,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: AppTheme.secondary,
              size: 19,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          content,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildReviewActions() {
    if (!_isRevealed) return const SizedBox.shrink();

    return Column(
      children: [
        const Text(
          'How well did you remember this word?',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isSaving
                    ? null
                    : () => _submitReview(false),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Need Practice'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  side: const BorderSide(color: Colors.orange),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isSaving
                    ? null
                    : () => _submitReview(true),
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('Got It'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ],
        ),
        if (_isSaving) ...[
          const SizedBox(height: 20),
          const CircularProgressIndicator(
            color: AppTheme.secondary,
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyState() {
    final completedAll = _totalDue > 0 && _reviewedCount == _totalDue;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              completedAll ? '🎉' : '🌱',
              style: const TextStyle(fontSize: 68),
            ),
            const SizedBox(height: 20),
            Text(
              completedAll
                  ? 'Review completed!'
                  : 'You are all caught up!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 14),
            Text(
              completedAll
                  ? 'You reviewed all $_totalDue due words. Keep practising to strengthen your vocabulary.'
                  : 'There are no vocabulary words waiting for revision. Your next review will appear when it is due.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            if (completedAll)
              Text(
                '$_reviewedCount words reviewed',
                style: const TextStyle(
                  color: AppTheme.secondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _loadDueWords,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh Reviews'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewContent() {
    final word = _words.first;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          const SizedBox(height: 28),
          _buildWordCard(word),
          const SizedBox(height: 28),
          _buildReviewActions(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Daily Review'),
        centerTitle: true,
        backgroundColor: AppTheme.background,
      ),
      body: _isLoading
          ? _buildLoading()
          : _words.isEmpty
              ? _buildEmptyState()
              : _buildReviewContent(),
    );
  }
}
