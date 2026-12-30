
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'models/user_preferences.dart';
import 'screens/home/home_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the notification service before launching FluentUp.
  try {
    await NotificationService.initialize();
    debugPrint('Notification service initialized successfully.');
  } catch (e) {
    debugPrint('Notification initialization failed: $e');
  }

  runApp(const FluentUpApp());
}

class FluentUpApp extends StatefulWidget {
  const FluentUpApp({super.key});

  @override
  State<FluentUpApp> createState() => _FluentUpAppState();
}

class _FluentUpAppState extends State<FluentUpApp> {
  static const String _languageKey = 'fluentup_language';
  static const String _learningModeKey = 'fluentup_learning_mode';

  UserPreferences? preferences;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final savedLanguage = prefs.getString(_languageKey);
      final savedLearningMode = prefs.getString(_learningModeKey);

      if (savedLanguage != null && savedLearningMode != null) {
        preferences = UserPreferences(
          languageCode: savedLanguage,
          learningMode: savedLearningMode,
        );
      }
    } catch (e) {
      debugPrint('Error loading preferences: $e');
    }

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });
  }

  Future<void> _savePreferences(
    UserPreferences userPreferences,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _languageKey,
      userPreferences.languageCode,
    );

    await prefs.setString(
      _learningModeKey,
      userPreferences.learningMode,
    );
  }

  void completeOnboarding(UserPreferences userPreferences) {
    setState(() {
      preferences = userPreferences;
    });

    _savePreferences(userPreferences).catchError((error) {
      debugPrint('Error saving onboarding preferences: $error');
    });
  }

  // Updates preferences from the Settings screen.
  Future<void> updatePreferences(
    UserPreferences userPreferences,
  ) async {
    await _savePreferences(userPreferences);

    if (!mounted) return;

    setState(() {
      preferences = userPreferences;
    });
  }

  void changePreferences() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => OnboardingScreen(
          onComplete: (newPreferences) {
            completeOnboarding(newPreferences);
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FluentUp',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: isLoading
          ? const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            )
          : preferences == null
              ? OnboardingScreen(
                  onComplete: completeOnboarding,
                )
              : HomeScreen(
                  preferences: preferences!,
                  onChangePreferences: changePreferences,
                  onUpdatePreferences: updatePreferences,
                ),
    );
  }
}


