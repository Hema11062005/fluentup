
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../core/theme/app_theme.dart';
import '../../models/vocabulary/vocabulary_word.dart';
import '../../services/daily_vocabulary_service.dart';
import '../../services/progress_service.dart';
import '../../services/vocabulary_search_service.dart';
import '../../services/word_bookmark_service.dart';

class VocabularyScreen extends StatefulWidget {
  final String languageCode;
  final String learningMode;

  const VocabularyScreen({
    super.key,
    required this.languageCode,
    required this.learningMode,
  });

  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen> {
  final FlutterTts flutterTts = FlutterTts();
  final TextEditingController searchController = TextEditingController();

  String searchQuery = '';
  double speechRate = 0.45;

  bool isSpeaking = false;
  bool isLoading = true;
  bool isLoadingBookmarks = true;

  // Daily, all words, or bookmarks.
  String selectedView = 'daily';

  List<VocabularyWord> dailyWords = [];
  Set<int> bookmarkedIds = {};

  @override
  void initState() {
    super.initState();
    _loadDailyWords();
    _loadBookmarks();
    _configureTts();
  }

  @override
  void didUpdateWidget(covariant VocabularyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.learningMode != widget.learningMode) {
      _loadDailyWords();
    }

    if (oldWidget.languageCode != widget.languageCode) {
      setState(() {});
    }
  }

  Future<void> _configureTts() async {
    flutterTts.setCompletionHandler(() {
      if (mounted) {
        setState(() => isSpeaking = false);
      }
    });

    flutterTts.setErrorHandler((message) {
      debugPrint('TTS error: $message');

      if (mounted) {
        setState(() => isSpeaking = false);
      }
    });
  }

  Future<void> _loadDailyWords() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      final words = await DailyVocabularyService.getDailyWords(
        widget.learningMode,
      );

      if (!mounted) return;

      setState(() {
        dailyWords = words;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Daily vocabulary loading error: $e');

      if (!mounted) return;

      setState(() {
        dailyWords = [];
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load today\'s vocabulary.'),
        ),
      );
    }
  }

  Future<void> _loadBookmarks() async {
    try {
      final ids = await WordBookmarkService.getBookmarkedIds();

      if (!mounted) return;

      setState(() {
        bookmarkedIds = ids;
        isLoadingBookmarks = false;
      });
    } catch (e) {
      debugPrint('Bookmark loading error: $e');

      if (!mounted) return;

      setState(() {
        isLoadingBookmarks = false;
      });
    }
  }

  Future<void> _toggleBookmark(VocabularyWord word) async {
    try {
      final isNowBookmarked =
          await WordBookmarkService.toggleBookmark(word.id);

      if (!mounted) return;

      setState(() {
        if (isNowBookmarked) {
          bookmarkedIds.add(word.id);
        } else {
          bookmarkedIds.remove(word.id);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isNowBookmarked
                ? '${word.word} added to bookmarks.'
                : '${word.word} removed from bookmarks.',
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      debugPrint('Bookmark update error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update bookmark. Please try again.'),
        ),
      );
    }
  }

  List<VocabularyWord> get _sourceWords {
    if (selectedView == 'daily') {
      return dailyWords;
    }

    if (selectedView == 'bookmarks') {
      return VocabularySearchService.getAllWords()
          .where((word) => bookmarkedIds.contains(word.id))
          .toList();
    }

    return VocabularySearchService.getAllWords();
  }

  List<VocabularyWord> get filteredWords {
    final source = _sourceWords;
    final query = searchQuery.trim();

    if (query.isEmpty) {
      return source;
    }

    final matchingIds = VocabularySearchService.search(
      query: query,
      languageCode: widget.languageCode,
    ).map((word) => word.id).toSet();

    return source
        .where((word) => matchingIds.contains(word.id))
        .toList();
  }

  Future<void> speakWord(String word) async {
    try {
      await flutterTts.stop();
      await flutterTts.setLanguage('en-US');
      await flutterTts.setSpeechRate(speechRate);
      await flutterTts.setPitch(1.0);

      if (mounted) {
        setState(() => isSpeaking = true);
      }

      await flutterTts.speak(word);
    } catch (e) {
      debugPrint('Text-to-speech error: $e');

      if (mounted) {
        setState(() => isSpeaking = false);
      }
    }
  }

  Future<void> stopSpeaking() async {
    await flutterTts.stop();

    if (mounted) {
      setState(() => isSpeaking = false);
    }
  }

  Future<void> _markWordAsLearned(
    VocabularyWord word,
    BuildContext sheetContext,
  ) async {
    try {
      await ProgressService.recordWordLearned(word.id);

      if (!mounted) return;

      Navigator.pop(sheetContext);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${word.word} marked as learned!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.secondary,
        ),
      );
    } catch (e) {
      debugPrint('Progress saving error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to save your progress. Please try again.',
          ),
        ),
      );
    }
  }

  void _changeView(String view) {
    setState(() {
      selectedView = view;
      searchQuery = '';
      searchController.clear();
    });
  }

  @override
  void dispose() {
    flutterTts.stop();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = filteredWords;

    final title = switch (selectedView) {
      'all' => 'All Vocabulary',
      'bookmarks' => 'Bookmarked Words',
      _ => 'Daily Vocabulary',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Vocabulary Builder',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Build your vocabulary and speak with confidence.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 18),

              // Daily learning goal.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_stories_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your daily learning goal',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isLoading
                                ? 'Loading your words...'
                                : '${dailyWords.length} new words today',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.flag_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Vocabulary sections.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _viewChip(
                      label: 'Daily Words',
                      icon: Icons.today_rounded,
                      value: 'daily',
                    ),
                    const SizedBox(width: 8),
                    _viewChip(
                      label: 'All 100 Words',
                      icon: Icons.library_books_rounded,
                      value: 'all',
                    ),
                    const SizedBox(width: 8),
                    _viewChip(
                      label: 'Bookmarks',
                      icon: Icons.bookmark_rounded,
                      value: 'bookmarks',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Search.
              TextField(
                controller: searchController,
                onChanged: (value) {
                  setState(() => searchQuery = value);
                },
                decoration: InputDecoration(
                  hintText: selectedView == 'daily'
                      ? 'Search today\'s words...'
                      : 'Search vocabulary...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            searchController.clear();
                            setState(() => searchQuery = '');
                          },
                          icon: const Icon(Icons.close),
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppTheme.border,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppTheme.border,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    '${words.length} words',
                    style: const TextStyle(
                      color: AppTheme.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        Expanded(
          child: (isLoading && selectedView == 'daily') ||
                  (isLoadingBookmarks && selectedView == 'bookmarks')
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.secondary,
                  ),
                )
              : words.isEmpty
                  ? _emptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        4,
                        20,
                        20,
                      ),
                      itemCount: words.length,
                      itemBuilder: (context, index) {
                        return _buildWordCard(words[index]);
                      },
                    ),
        ),
      ],
    );
  }

  Widget _viewChip({
    required String label,
    required IconData icon,
    required String value,
  }) {
    final selected = selectedView == value;

    return ChoiceChip(
      selected: selected,
      onSelected: (_) => _changeView(value),
      avatar: Icon(
        icon,
        size: 17,
        color: selected ? Colors.white : AppTheme.secondary,
      ),
      label: Text(label),
      selectedColor: AppTheme.primary,
      backgroundColor: AppTheme.surface,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppTheme.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: selected ? AppTheme.primary : AppTheme.border,
      ),
    );
  }

  Widget _emptyState() {
    String message;

    if (selectedView == 'bookmarks') {
      message = 'You have not bookmarked any words yet.';
    } else if (searchQuery.isNotEmpty) {
      message = 'No matching vocabulary words found.';
    } else {
      message = 'No vocabulary words are available.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.menu_book_outlined,
              size: 48,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 15,
              ),
            ),
            if (selectedView == 'bookmarks') ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: () => _changeView('all'),
                child: const Text('Explore All Words'),
              ),
            ],
            if (selectedView == 'daily' && !isLoading) ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _loadDailyWords,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWordCard(VocabularyWord word) {
    final isBookmarked = bookmarkedIds.contains(word.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showWordDetails(word),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: AppTheme.secondary,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word.word,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      word.pronunciation,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      word.meaning,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              IconButton(
                tooltip: isBookmarked
                    ? 'Remove bookmark'
                    : 'Bookmark word',
                onPressed: () => _toggleBookmark(word),
                icon: Icon(
                  isBookmarked
                      ? Icons.bookmark
                      : Icons.bookmark_border_rounded,
                  color: AppTheme.secondary,
                ),
              ),

              IconButton(
                tooltip: 'Listen to pronunciation',
                onPressed: () => speakWord(word.word),
                icon: const Icon(
                  Icons.volume_up_rounded,
                  color: AppTheme.secondary,
                  size: 25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showWordDetails(VocabularyWord word) {
    final explanation =
        word.translations[widget.languageCode] ?? word.meaning;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, updateSheet) {
            final isBookmarked = bookmarkedIds.contains(word.id);

            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                MediaQuery.of(context).viewInsets.bottom + 28,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            word.word,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Listen',
                          onPressed: () => speakWord(word.word),
                          icon: const Icon(
                            Icons.volume_up_rounded,
                            color: AppTheme.secondary,
                            size: 30,
                          ),
                        ),
                        IconButton(
                          tooltip: isBookmarked
                              ? 'Remove bookmark'
                              : 'Bookmark word',
                          onPressed: () async {
                            await _toggleBookmark(word);

                            if (mounted) {
                              updateSheet(() {});
                            }
                          },
                          icon: Icon(
                            isBookmarked
                                ? Icons.bookmark
                                : Icons.bookmark_border_rounded,
                            color: AppTheme.secondary,
                            size: 28,
                          ),
                        ),
                      ],
                    ),

                    Text(
                      word.pronunciation,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 24),

                    const Text(
                      'Pronunciation speed',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    Slider(
                      value: speechRate,
                      min: 0.25,
                      max: 0.75,
                      divisions: 10,
                      activeColor: AppTheme.secondary,
                      label: speechRate.toStringAsFixed(2),
                      onChanged: (value) {
                        setState(() => speechRate = value);
                        updateSheet(() {});
                      },
                    ),

                    const SizedBox(height: 16),

                    _detailSection(
                      'English Meaning',
                      word.meaning,
                    ),

                    _detailSection(
                      'Explanation in your language',
                      explanation,
                    ),

                    _detailSection(
                      'Example Sentence',
                      word.example,
                    ),

                    _detailSection(
                      'Synonyms',
                      word.synonyms.join(', '),
                    ),

                    _detailSection(
                      'Antonyms',
                      word.antonyms.isEmpty
                          ? 'No antonyms available'
                          : word.antonyms.join(', '),
                    ),

                    _detailSection(
                      'Learning Level',
                      word.level,
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          _markWordAsLearned(
                            word,
                            sheetContext,
                          );
                        },
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                        ),
                        label: const Text('Mark as Learned'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.secondary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                        },
                        child: const Text('Close'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _detailSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            content,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
