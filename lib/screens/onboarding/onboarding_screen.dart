import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

import '../../models/user_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  final Function(UserPreferences) onComplete;

  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String selectedLanguage = 'ta';
  String selectedLevel = 'beginner';
  int currentStep = 0;

  final List<Map<String, String>> languages = [
    {'code': 'ta', 'name': 'Tamil', 'native': 'தமிழ்'},
    {'code': 'hi', 'name': 'Hindi', 'native': 'हिन्दी'},
    {'code': 'te', 'name': 'Telugu', 'native': 'తెలుగు'},
    {'code': 'ml', 'name': 'Malayalam', 'native': 'മലയാളം'},
    {'code': 'kn', 'name': 'Kannada', 'native': 'ಕನ್ನಡ'},
  ];

  void continueStep() {
    setState(() {
      currentStep = 1;
    });
  }

  void goBack() {
    setState(() {
      currentStep = 0;
    });
  }

  void finishOnboarding() {
    widget.onComplete(
      UserPreferences(
        languageCode: selectedLanguage,
        learningMode: selectedLevel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),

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

                  const SizedBox(height: 42),

                  Row(
                    children: [
                      _progressIndicator(0),
                      const SizedBox(width: 8),
                      _progressIndicator(1),
                    ],
                  ),

                  const SizedBox(height: 30),

                  if (currentStep == 0) ...[
                    const Text(
                      'Welcome to FluentUp!',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Learn English with explanations in your '
                      'preferred language.',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppTheme.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 30),

                    const Text(
                      'Choose your explanation language',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your app interface will always remain in English.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 20),

                    ...languages.map((language) {
                      final isSelected = selectedLanguage == language['code'];

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedLanguage = language['code']!;
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(17),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.secondary.withValues(alpha: 0.08)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.secondary
                                  : AppTheme.border,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      language['name']!,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      language['native']!,
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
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

                    ElevatedButton(
                      onPressed: continueStep,
                      child: const Text('Continue'),
                    ),
                  ] else ...[
                    const Text(
                      'Choose your learning level',
                      style: TextStyle(
                        fontSize: 29,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'We will adjust your English lessons '
                      'according to your experience.',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppTheme.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 30),

                    _levelCard(
                      level: 'beginner',
                      title: 'Beginner',
                      description:
                          'Start with basic vocabulary, simple '
                          'sentences and everyday conversations.',
                      icon: Icons.school_outlined,
                    ),

                    const SizedBox(height: 16),

                    _levelCard(
                      level: 'advanced',
                      title: 'Advanced',
                      description:
                          'Improve fluency, professional '
                          'communication, grammar and vocabulary.',
                      icon: Icons.rocket_launch_outlined,
                    ),

                    const SizedBox(height: 25),

                    ElevatedButton(
                      onPressed: finishOnboarding,
                      child: const Text('Start Learning'),
                    ),

                    const SizedBox(height: 12),

                    OutlinedButton(
                      onPressed: goBack,
                      child: const Text('Back'),
                    ),
                  ],

                  const SizedBox(height: 35),

                  Center(
                    child: Text(
                      'Learn English. Speak with confidence.',
                      style: TextStyle(
                        color: AppTheme.textSecondary.withValues(alpha: 0.8),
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

  Widget _progressIndicator(int step) {
    final active = currentStep >= step;

    return Expanded(
      child: Container(
        height: 5,
        decoration: BoxDecoration(
          color: active ? AppTheme.secondary : AppTheme.border,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Widget _levelCard({
    required String level,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final isSelected = selectedLevel == level;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedLevel = level;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.secondary.withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppTheme.secondary : AppTheme.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 32, color: AppTheme.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppTheme.secondary),
          ],
        ),
      ),
    );
  }
}
