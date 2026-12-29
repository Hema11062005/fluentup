
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../core/theme/app_theme.dart';
import '../../models/vocabulary/vocabulary_word.dart';
import '../../services/progress_service.dart';
import '../../services/daily_vocabulary_service.dart';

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

  List<VocabularyWord> dailyWords = [];

  @override
  void initState() {
    super.initState();
    _loadDailyWords();
  }

  @override
  void didUpdateWidget(covariant VocabularyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.learningMode != widget.learningMode) {
      _loadDailyWords();
    }
  }

  // LOAD TODAY'S WORDS

  Future<void> _loadDailyWords() async {
    setState(() {
      isLoading = true;
    });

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

  // SEARCH FILTER

  List<VocabularyWord> get filteredWords {
    final query = searchQuery.trim().toLowerCase();

    if (query.isEmpty) {
      return dailyWords;
    }

    return dailyWords.where((word) {
      return word.word.toLowerCase().contains(query) ||
          word.meaning.toLowerCase().contains(query) ||
          word.example.toLowerCase().contains(query);
    }).toList();
  }

  // TEXT TO SPEECH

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

      flutterTts.setCompletionHandler(() {
        if (mounted) {
          setState(() => isSpeaking = false);
        }
      });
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

  // MARK WORD AS LEARNED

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

  @override
  void dispose() {
    flutterTts.stop();
    searchController.dispose();
    super.dispose();
  }

  // MAIN SCREEN

  @override
  Widget build(BuildContext context) {
    final words = filteredWords;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Daily Vocabulary',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Learn new words and improve your English.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 18),

              // DAILY WORD GOAL CARD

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

              // SEARCH

              TextField(
                controller: searchController,
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search today\'s vocabulary...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            searchController.clear();

                            setState(() {
                              searchQuery = '';
                            });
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

              // WORD COUNT

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Today\'s learning words',
                    style: TextStyle(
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

        // WORD LIST

        Expanded(
          child: isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.secondary,
                  ),
                )
              : words.isEmpty
                  ? Center(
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
                              searchQuery.isNotEmpty
                                  ? 'No matching words found.'
                                  : 'No vocabulary words available.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 15,
                              ),
                            ),

                            if (searchQuery.isEmpty) ...[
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
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        4,
                        20,
                        20,
                      ),
                      itemCount: words.length,
                      itemBuilder: (context, index) {
                        final word = words[index];

                        return _buildWordCard(word);
                      },
                    ),
        ),
      ],
    );
  }

  // WORD CARD

  Widget _buildWordCard(VocabularyWord word) {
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
                  ],
                ),
              ),

              IconButton(
                tooltip: 'Listen to pronunciation',
                onPressed: () => speakWord(word.word),
                icon: const Icon(
                  Icons.volume_up_rounded,
                  color: AppTheme.secondary,
                  size: 26,
                ),
              ),

              const Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // WORD DETAILS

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
                          onPressed: () {
                            speakWord(word.word);
                            updateSheet(() {});
                          },
                          icon: const Icon(
                            Icons.volume_up_rounded,
                            color: AppTheme.secondary,
                            size: 30,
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

  // DETAIL SECTION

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
