
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../models/user_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  final Function(UserPreferences) onComplete;

  const OnboardingScreen({
    super.key,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int currentStep = 0;
  int currentQuestion = 0;

  String selectedLanguage = 'ta';
  String selectedLevel = 'beginner';

  int dailyGoal = 10;
  int dailyMinutes = 10;

  bool isFinishing = false;

  final Map<int, int> answers = {};

  final List<Map<String, dynamic>> languages = [
    {'code': 'ta', 'name': 'Tamil', 'native': 'தமிழ்'},
    {'code': 'hi', 'name': 'Hindi', 'native': 'हिन्दी'},
    {'code': 'te', 'name': 'Telugu', 'native': 'తెలుగు'},
    {'code': 'ml', 'name': 'Malayalam', 'native': 'മലയാളം'},
    {'code': 'kn', 'name': 'Kannada', 'native': 'ಕನ್ನಡ'},
  ];

  final List<Map<String, dynamic>> questions = [
    {
      'question': 'What does "Abundant" mean?',
      'options': ['Very little', 'Plentiful', 'Angry', 'Difficult'],
      'answer': 1,
    },
    {
      'question': 'Choose the correct sentence.',
      'options': [
        'She go to school.',
        'She going school.',
        'She goes to school.',
        'She gone school.',
      ],
      'answer': 2,
    },
    {
      'question': 'What is the opposite of "Expand"?',
      'options': ['Increase', 'Grow', 'Contract', 'Develop'],
      'answer': 2,
    },
    {
      'question': 'What does "Reliable" mean?',
      'options': [
        'Can be trusted',
        'Very expensive',
        'Unusual',
        'Uncomfortable',
      ],
      'answer': 0,
    },
    {
      'question': 'Choose the correct word: "I have _____ my work."',
      'options': ['complete', 'completed', 'completing', 'completes'],
      'answer': 1,
    },
  ];

  int get assessmentScore {
    int score = 0;

    for (int i = 0; i < questions.length; i++) {
      if (answers[i] == questions[i]['answer']) {
        score++;
      }
    }

    return score;
  }

  String get recommendedLevel {
    return assessmentScore >= 3 ? 'advanced' : 'beginner';
  }

  void continueFromLanguage() {
    setState(() {
      currentStep = 1;
      currentQuestion = 0;
    });
  }

  void selectAnswer(int index) {
    setState(() {
      answers[currentQuestion] = index;
    });
  }

  void nextQuestion() {
    if (!answers.containsKey(currentQuestion)) return;

    if (currentQuestion < questions.length - 1) {
      setState(() {
        currentQuestion++;
      });
    } else {
      setState(() {
        selectedLevel = recommendedLevel;
        currentStep = 2;
      });
    }
  }

  void previousQuestion() {
    if (currentQuestion > 0) {
      setState(() => currentQuestion--);
    } else {
      setState(() => currentStep = 0);
    }
  }

  Future<void> finishOnboarding() async {
    if (isFinishing) return;

    setState(() => isFinishing = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setInt('daily_goal', dailyGoal);
      await prefs.setInt('daily_study_minutes', dailyMinutes);

      await prefs.setInt('assessment_score', assessmentScore);
      await prefs.setBool('assessment_completed', true);

      await prefs.setString('fluentup_language', selectedLanguage);
      await prefs.setString('fluentup_learning_mode', selectedLevel);

      if (!mounted) return;

      widget.onComplete(
        UserPreferences(
          languageCode: selectedLanguage,
          learningMode: selectedLevel,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to complete setup: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isFinishing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 35),

                  if (currentStep == 0)
                    _buildLanguageStep(),

                  if (currentStep == 1)
                    _buildAssessmentStep(),

                  if (currentStep == 2)
                    _buildGoalStep(),

                  const SizedBox(height: 35),

                  const Center(
                    child: Text(
                      'Learn English. Speak with confidence.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'FluentUp',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        Row(
          children: List.generate(
            3,
            (index) => Expanded(
              child: Container(
                height: 5,
                margin: const EdgeInsets.only(right: 7),
                decoration: BoxDecoration(
                  color: currentStep >= index
                      ? AppTheme.secondary
                      : AppTheme.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Step ${currentStep + 1} of 3',
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildLanguageStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Welcome to FluentUp!',
          style: TextStyle(
            fontSize: 29,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Choose the language in which you would like to '
          'understand English vocabulary.',
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 25),
        const Text(
          'Your explanation language',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 15),

        ...languages.map((language) {
          final selected = selectedLanguage == language['code'];

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedLanguage = language['code'];
              });
            },
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 11),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.secondary.withValues(alpha: 0.08)
                    : AppTheme.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: selected
                      ? AppTheme.secondary
                      : AppTheme.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          language['name'],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          language['native'],
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    const Icon(
                      Icons.check_circle,
                      color: AppTheme.secondary,
                    ),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 15),
        _primaryButton(
          label: 'Continue to Assessment',
          onPressed: continueFromLanguage,
        ),
      ],
    );
  }

  Widget _buildAssessmentStep() {
    final question = questions[currentQuestion];
    final options = question['options'] as List<String>;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick English Assessment',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Answer five short questions. We will use your score '
          'to recommend a learning level.',
          style: TextStyle(
            color: AppTheme.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),

        LinearProgressIndicator(
          value: (currentQuestion + 1) / questions.length,
          minHeight: 7,
          borderRadius: BorderRadius.circular(10),
          color: AppTheme.secondary,
          backgroundColor: AppTheme.border,
        ),

        const SizedBox(height: 12),

        Text(
          'Question ${currentQuestion + 1} of ${questions.length}',
          style: const TextStyle(
            color: AppTheme.secondary,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 22),

        Text(
          question['question'],
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: AppTheme.primary,
          ),
        ),

        const SizedBox(height: 20),

        ...List.generate(options.length, (index) {
          final selected = answers[currentQuestion] == index;

          return GestureDetector(
            onTap: () => selectAnswer(index),
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.secondary.withValues(alpha: 0.09)
                    : AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? AppTheme.secondary
                      : AppTheme.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      options[index],
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                  if (selected)
                    const Icon(
                      Icons.check_circle,
                      color: AppTheme.secondary,
                    ),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 15),

        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: previousQuestion,
                child: Text(
                  currentQuestion == 0 ? 'Back' : 'Previous',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _primaryButton(
                label: currentQuestion == questions.length - 1
                    ? 'Finish Assessment'
                    : 'Next Question',
                onPressed: answers.containsKey(currentQuestion)
                    ? nextQuestion
                    : null,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGoalStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your Learning Plan',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'We have created a starting plan based on your '
          'assessment. You can change these settings later.',
          style: TextStyle(
            color: AppTheme.textSecondary,
            height: 1.5,
          ),
        ),

        const SizedBox(height: 22),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.secondary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.secondary),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Assessment Result',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${assessmentScore} / ${questions.length} correct answers',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.secondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Recommended level: ${recommendedLevel.toUpperCase()}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 22),

        const Text(
          'Choose your learning level',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),

        const SizedBox(height: 12),

        _levelCard(
          level: 'beginner',
          title: 'Beginner',
          description: 'Build vocabulary and everyday English.',
          icon: Icons.school_outlined,
        ),

        const SizedBox(height: 12),

        _levelCard(
          level: 'advanced',
          title: 'Advanced',
          description: 'Improve professional English and fluency.',
          icon: Icons.rocket_launch_outlined,
        ),

        const SizedBox(height: 24),

        const Text(
          'Daily vocabulary goal',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        Text(
          '$dailyGoal new words per day',
          style: const TextStyle(color: AppTheme.secondary),
        ),

        Slider(
          value: dailyGoal.toDouble(),
          min: 5,
          max: 30,
          divisions: 5,
          label: '$dailyGoal words',
          onChanged: (value) {
            setState(() => dailyGoal = value.round());
          },
        ),

        const SizedBox(height: 12),

        const Text(
          'Daily study time',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        Text(
          '$dailyMinutes minutes per day',
          style: const TextStyle(color: AppTheme.secondary),
        ),

        Slider(
          value: dailyMinutes.toDouble(),
          min: 10,
          max: 30,
          divisions: 4,
          label: '$dailyMinutes minutes',
          onChanged: (value) {
            setState(() => dailyMinutes = value.round());
          },
        ),

        const SizedBox(height: 25),

        _primaryButton(
          label: isFinishing ? 'Setting up...' : 'Start Learning',
          onPressed: isFinishing ? null : finishOnboarding,
        ),
      ],
    );
  }

  Widget _levelCard({
    required String level,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final selected = selectedLevel == level;

    return GestureDetector(
      onTap: () {
        setState(() => selectedLevel = level);
      },
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.secondary.withValues(alpha: 0.08)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppTheme.secondary
                : AppTheme.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: AppTheme.primary,
              size: 30,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle,
                color: AppTheme.secondary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }
}
