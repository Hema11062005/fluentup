
import 'package:flutter/material.dart';

import '../ai_interactor/ai_interactor_screen.dart';
import '../settings/settings_screen.dart';

import '../../core/theme/app_theme.dart';
import '../../localization/app_strings.dart';
import '../../models/user_preferences.dart';
import '../../services/progress_service.dart';
import '../../services/spaced_repetition_service.dart';

import '../achievements/achievements_screen.dart';
import '../analytics/speaking_analytics_screen.dart';
import '../dictionary/dictionary_screen.dart';
import '../practice/daily_review_screen.dart';
import '../practice/flashcard_screen.dart';
import '../practice/quiz_screen.dart';
import '../practice/pronunciation_practice_screen.dart';
import '../practice/one_minute_speaking_screen.dart';
import '../practice/sentence_practice_screen.dart';
import '../practice/speaking_challenge_screen.dart';
import '../vocabulary/vocabulary_screen.dart';

class HomeScreen extends StatefulWidget {
  final UserPreferences preferences;
  final VoidCallback onChangePreferences;
  final Future<void> Function(UserPreferences) onUpdatePreferences;

  const HomeScreen({
    super.key,
    required this.preferences,
    required this.onChangePreferences,
    required this.onUpdatePreferences,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  late Future<ProgressSummary> _progressFuture;
  late Future<int> _dueCountFuture;

  final List<String> navigationTitles = [
    'Home',
    'Vocabulary',
    'Practice',
    'Profile',
  ];

  @override
  void initState() {
    super.initState();
    _refreshProgress();
  }

  void _refreshProgress() {
    _progressFuture = ProgressService.getTodayProgress();
    _dueCountFuture = SpacedRepetitionService.getDueCount();
  }

  void _selectTab(int index) {
    setState(() {
      selectedIndex = index;

      if (index == 0) {
        _refreshProgress();
      }
    });
  }

  // Opens Settings and passes the current preferences.
  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          preferences: widget.preferences,
          onSavePreferences: widget.onUpdatePreferences,
        ),
      ),
    );

    if (!mounted) return;

    setState(_refreshProgress);
  }

  void _openAIInteractor() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AIInteractorScreen(),
      ),
    );
  }

  Future<void> _openDictionary() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DictionaryScreen(
          languageCode: widget.preferences.languageCode,
        ),
      ),
    );
  }

  Future<void> _openDailyReview() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DailyReviewScreen(),
      ),
    );

    if (!mounted) return;

    setState(_refreshProgress);
  }

  Future<void> _openFlashcards() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FlashcardScreen(
          languageCode: widget.preferences.languageCode,
          learningMode: widget.preferences.learningMode,
        ),
      ),
    );

    if (!mounted) return;

    setState(_refreshProgress);
  }

  Future<void> _openQuiz() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuizScreen(
          languageCode: widget.preferences.languageCode,
          learningMode: widget.preferences.learningMode,
        ),
      ),
    );

    if (!mounted) return;

    setState(_refreshProgress);
  }

  Future<void> _openSentencePractice() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SentencePracticeScreen(
          languageCode: widget.preferences.languageCode,
          learningMode: widget.preferences.learningMode,
        ),
      ),
    );

    if (!mounted) return;

    setState(_refreshProgress);
  }

  Future<void> _openPronunciationPractice() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PronunciationPracticeScreen(
          languageCode: widget.preferences.languageCode,
          learningMode: widget.preferences.learningMode,
        ),
      ),
    );

    if (!mounted) return;

    setState(_refreshProgress);
  }

  Future<void> _openOneMinuteSpeaking() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OneMinuteSpeakingScreen(
          languageCode: widget.preferences.languageCode,
          learningMode: widget.preferences.learningMode,
        ),
      ),
    );

    if (!mounted) return;

    setState(_refreshProgress);
  }

  Future<void> _openSpeakingChallenge() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SpeakingChallengeScreen(),
      ),
    );

    if (!mounted) return;

    setState(_refreshProgress);
  }

  Future<void> _openSpeakingAnalytics() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SpeakingAnalyticsScreen(),
      ),
    );

    if (!mounted) return;

    setState(_refreshProgress);
  }

  Future<void> _openAchievements() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AchievementsScreen(),
      ),
    );

    if (!mounted) return;

    setState(_refreshProgress);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboard(),
      VocabularyScreen(
        languageCode: widget.preferences.languageCode,
        learningMode: widget.preferences.learningMode,
      ),
      _buildPracticePage(),
      _buildProfilePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          navigationTitles[selectedIndex],
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(
              Icons.settings_rounded,
              color: AppTheme.secondary,
            ),
          ),
          if (selectedIndex == 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: CircleAvatar(
                backgroundColor:
                    AppTheme.secondary.withValues(alpha: 0.12),
                child: const Icon(
                  Icons.person_rounded,
                  color: AppTheme.secondary,
                ),
              ),
            ),
        ],
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: _selectTab,
        backgroundColor: Colors.white,
        indicatorColor:
            AppTheme.secondary.withValues(alpha: 0.12),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Vocabulary',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center_rounded),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    final language = AppStrings.getLearningLanguage(
      widget.preferences.languageCode,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hello, Learner!',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "Let's improve your English today.",
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          _buildLanguageCard(language),

          const SizedBox(height: 22),

          _buildGoalCard(),

          const SizedBox(height: 26),

          const Text(
            'Continue Learning',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),

          const SizedBox(height: 14),

          _buildDailyReviewCard(),

          _buildFeatureCard(
            icon: Icons.menu_book_rounded,
            title: 'Daily Vocabulary',
            description: 'Learn 10 useful English words every day.',
            onTap: () => _selectTab(1),
          ),

          _buildFeatureCard(
            icon: Icons.style_rounded,
            title: 'Vocabulary Flashcards',
            description: 'Revise words and test your memory.',
            onTap: _openFlashcards,
          ),

          _buildFeatureCard(
            icon: Icons.search_rounded,
            title: 'English Dictionary',
            description:
                'Search word meanings, examples and synonyms.',
            onTap: _openDictionary,
          ),

          _buildFeatureCard(
            icon: Icons.record_voice_over_rounded,
            title: 'Speaking Practice',
            description:
                'Improve your pronunciation and fluency.',
            onTap: () => _selectTab(2),
          ),

          _buildFeatureCard(
            icon: Icons.smart_toy_rounded,
            title: 'AI Interactor',
            description:
                'Chat with AI and improve your English communication.',
            onTap: _openAIInteractor,
          ),

          _buildFeatureCard(
            icon: Icons.analytics_rounded,
            title: 'Speaking Analytics',
            description:
                'Track your speaking sessions, words and progress.',
            onTap: _openSpeakingAnalytics,
          ),

          _buildFeatureCard(
            icon: Icons.emoji_events_rounded,
            title: 'Achievements & Badges',
            description:
                'Unlock badges and celebrate your English learning milestones.',
            onTap: _openAchievements,
          ),

          const SizedBox(height: 20),

          _buildChallengeCard(),
        ],
      ),
    );
  }

  Widget _buildDailyReviewCard() {
    return FutureBuilder<int>(
      future: _dueCountFuture,
      builder: (context, snapshot) {
        final dueCount = snapshot.data ?? 0;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: _openDailyReview,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(17),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppTheme.secondary.withValues(
                        alpha: 0.12,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.event_repeat_rounded,
                      color: AppTheme.secondary,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Daily Review',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          snapshot.connectionState ==
                                  ConnectionState.waiting
                              ? 'Checking your review schedule...'
                              : dueCount > 0
                                  ? '$dueCount words are ready for revision.'
                                  : 'No words due. You are all caught up!',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (snapshot.connectionState !=
                      ConnectionState.waiting)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: dueCount > 0
                            ? AppTheme.secondary
                            : AppTheme.border,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$dueCount',
                        style: TextStyle(
                          color: dueCount > 0
                              ? Colors.white
                              : AppTheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  else
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 17,
                    color: AppTheme.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLanguageCard(String language) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppTheme.primary,
            Color(0xFF263F78),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.language_rounded,
            color: Colors.white70,
            size: 28,
          ),
          const SizedBox(height: 14),
          const Text(
            'Your Explanation Language',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            language,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Your app interface and learning activities remain in English.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard() {
    return FutureBuilder<ProgressSummary>(
      future: _progressFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daily Learning Goal',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Unable to load your progress.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(_refreshProgress);
                    },
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          );
        }

        final progress = snapshot.data!;
        final completed = progress.wordsLearned;
        final goal = progress.dailyGoal;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Daily Learning Goal',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                      ),
                    ),
                    const Icon(
                      Icons.flag_rounded,
                      color: AppTheme.secondary,
                      size: 26,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      '$completed / $goal',
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.secondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'words learned',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress.progressPercentage,
                    minHeight: 9,
                    backgroundColor: AppTheme.border,
                    color: AppTheme.secondary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  progress.goalCompleted
                      ? 'Congratulations! You completed your daily goal.'
                      : 'Learn ${goal - completed > 0 ? goal - completed : 0} more words to complete your daily goal.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                const Divider(color: AppTheme.border),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _progressStat(
                        icon: Icons.local_fire_department_rounded,
                        label: 'Current Streak',
                        value: '${progress.currentStreak} days',
                      ),
                    ),
                    Container(
                      height: 42,
                      width: 1,
                      color: AppTheme.border,
                    ),
                    Expanded(
                      child: _progressStat(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Activities',
                        value: '${progress.activitiesCompleted}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _progressStat({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppTheme.secondary,
            size: 24,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color:
                      AppTheme.secondary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: AppTheme.secondary,
                  size: 27,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 17,
                color: AppTheme.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChallengeCard() {
    return InkWell(
      onTap: _openSpeakingChallenge,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.secondary.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppTheme.secondary.withValues(alpha: 0.25),
          ),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.emoji_events_rounded,
              color: AppTheme.secondary,
              size: 30,
            ),
            SizedBox(height: 12),
            Text(
              '30-Day English Speaking Challenge',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
            SizedBox(height: 7),
            Text(
              'Build a daily learning habit and become a confident English speaker.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'Start Challenge',
                  style: TextStyle(
                    color: AppTheme.secondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppTheme.secondary,
                  size: 18,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPracticePage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Practice Makes Progress',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose an activity to improve your English skills.',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),

          _buildFeatureCard(
            icon: Icons.style_rounded,
            title: 'Vocabulary Flashcards',
            description: 'Reveal meanings and test your memory.',
            onTap: _openFlashcards,
          ),

          _buildFeatureCard(
            icon: Icons.event_repeat_rounded,
            title: 'Daily Review',
            description:
                'Revise vocabulary that is due according to your learning schedule.',
            onTap: _openDailyReview,
          ),

          _buildFeatureCard(
            icon: Icons.record_voice_over_rounded,
            title: 'Pronunciation Practice',
            description:
                'Listen to English words and practise speaking.',
            onTap: _openPronunciationPractice,
          ),

          _buildFeatureCard(
            icon: Icons.quiz_rounded,
            title: 'Daily Vocabulary Quiz',
            description: 'Test your knowledge with quick questions.',
            onTap: _openQuiz,
          ),

          _buildFeatureCard(
            icon: Icons.edit_note_rounded,
            title: 'Sentence Making',
            description:
                'Create sentences using new English words.',
            onTap: _openSentencePractice,
          ),

          _buildFeatureCard(
            icon: Icons.mic_rounded,
            title: 'One-Minute Speaking',
            description:
                'Practise speaking on everyday topics.',
            onTap: _openOneMinuteSpeaking,
          ),

          _buildFeatureCard(
            icon: Icons.emoji_events_rounded,
            title: '30-Day Speaking Challenge',
            description:
                'Complete daily speaking tasks for 30 days.',
            onTap: _openSpeakingChallenge,
          ),

          _buildFeatureCard(
            icon: Icons.smart_toy_rounded,
            title: 'AI Interactor',
            description:
                'Practise daily conversations, interviews and workplace English with AI.',
            onTap: _openAIInteractor,
          ),
        ],
      ),
    );
  }

  Widget _buildProfilePage() {
    final language = AppStrings.getLearningLanguage(
      widget.preferences.languageCode,
    );

    final level =
        widget.preferences.learningMode == 'beginner'
            ? 'Beginner'
            : 'Advanced';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: CircleAvatar(
              radius: 42,
              backgroundColor: AppTheme.primary,
              child: Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 45,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Center(
            child: Text(
              'Your Learning Profile',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 30),
          _profileItem(
            'Explanation Language',
            language,
            Icons.language_rounded,
          ),
          _profileItem(
            'Learning Level',
            level,
            Icons.trending_up_rounded,
          ),
          _profileItem(
            'Interface Language',
            'English',
            Icons.translate_rounded,
          ),
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _openSettings,
              icon: const Icon(Icons.settings_rounded),
              label: const Text('Settings'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileItem(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          icon,
          color: AppTheme.secondary,
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
          ),
        ),
        subtitle: Text(
          value,
          style: const TextStyle(
            color: AppTheme.primary,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$feature is coming in a future update.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}








