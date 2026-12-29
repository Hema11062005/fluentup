
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/theme/app_theme.dart';
import '../../models/vocabulary/vocabulary_word.dart';
import '../../services/daily_vocabulary_service.dart';
import '../../services/progress_service.dart';

class PronunciationPracticeScreen extends StatefulWidget {
  final String languageCode;
  final String learningMode;

  const PronunciationPracticeScreen({
    super.key,
    required this.languageCode,
    required this.learningMode,
  });

  @override
  State<PronunciationPracticeScreen> createState() =>
      _PronunciationPracticeScreenState();
}

class _PronunciationPracticeScreenState
    extends State<PronunciationPracticeScreen> {
  final stt.SpeechToText speech = stt.SpeechToText();
  final FlutterTts flutterTts = FlutterTts();

  List<VocabularyWord> words = [];

  int currentIndex = 0;
  int accuracy = 0;

  bool isLoading = true;
  bool speechAvailable = false;
  bool isListening = false;
  bool hasResult = false;
  bool activityRecorded = false;

  String recognizedText = '';
  String? errorMessage;
  String speechLocale = 'en-US';

  @override
  void initState() {
    super.initState();
    _initializeTts();
    _initializePractice();
  }

  @override
  void didUpdateWidget(covariant PronunciationPracticeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.learningMode != widget.learningMode) {
      _resetPractice();
    }
  }

  // TEXT TO SPEECH

  Future<void> _initializeTts() async {
    try {
      await flutterTts.setLanguage('en-IN');
      await flutterTts.setSpeechRate(0.45);
      await flutterTts.setPitch(1.0);
      await flutterTts.setVolume(1.0);
    } catch (error) {
      debugPrint('TTS initialization error: $error');
    }
  }

  Future<void> _speakSentence() async {
    try {
      await flutterTts.stop();
      await flutterTts.speak(targetSentence);
    } catch (error) {
      debugPrint('TTS speaking error: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to play audio. Please try again.'),
        ),
      );
    }
  }

  // INITIALIZE PRACTICE

  Future<void> _initializePractice() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final dailyWords = await DailyVocabularyService.getDailyWords(
        widget.learningMode,
      );

      if (!mounted) return;

      words = dailyWords;

      if (words.isEmpty) {
        setState(() {
          isLoading = false;
          errorMessage = 'No vocabulary words available for practice.';
        });
        return;
      }

      await _initializeSpeech();

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load pronunciation practice.';
      });

      debugPrint('Practice initialization error: $error');
    }
  }

  // SPEECH RECOGNITION

  Future<void> _initializeSpeech() async {
    try {
      if (kIsWeb) {
        speechLocale = 'en-US';
      } else {
        final available = await speech.locales();

        if (available.isNotEmpty) {
          final englishLocales = available
              .where(
                (locale) =>
                    locale.localeId.toLowerCase().startsWith('en'),
              )
              .toList();

          if (englishLocales.isNotEmpty) {
            final indianEnglish = englishLocales.where(
              (locale) =>
                  locale.localeId.toLowerCase().contains('en_in'),
            );

            speechLocale = indianEnglish.isNotEmpty
                ? indianEnglish.first.localeId
                : englishLocales.first.localeId;
          }
        }
      }

      speechAvailable = await speech.initialize(
        onStatus: _onSpeechStatus,
        onError: _onSpeechError,
      );

      if (!speechAvailable) {
        errorMessage =
            'Speech recognition is not available. Please check your microphone permissions.';
      }
    } catch (error) {
      speechAvailable = false;
      errorMessage = 'Unable to initialize your microphone.';
      debugPrint('Speech initialization error: $error');
    }
  }

  void _onSpeechStatus(String status) {
    if (!mounted) return;

    setState(() {
      isListening = status == 'listening';
    });
  }

  void _onSpeechError(dynamic error) {
    if (!mounted) return;

    setState(() {
      isListening = false;
      errorMessage = 'Speech recognition error. Please try again.';
    });

    debugPrint('Speech error: $error');
  }

  String get targetSentence {
    if (words.isEmpty) return '';

    return words[currentIndex].example;
  }

  Future<void> _startListening() async {
    if (!speechAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Microphone is not available.'),
        ),
      );
      return;
    }

    try {
      await flutterTts.stop();

      if (!mounted) return;

      setState(() {
        recognizedText = '';
        accuracy = 0;
        hasResult = false;
        errorMessage = null;
      });

      await speech.listen(
        onResult: (result) {
          if (!mounted) return;

          setState(() {
            recognizedText = result.recognizedWords;

            if (result.finalResult) {
              hasResult = true;
              accuracy = _calculateAccuracy(
                targetSentence,
                recognizedText,
              );
            }
          });
        },
        listenOptions: stt.SpeechListenOptions(
          localeId: speechLocale,
          listenFor: const Duration(seconds: 45),
          pauseFor: const Duration(seconds: 4),
          partialResults: true,
          cancelOnError: true,
        ),
      );

      if (!mounted) return;

      setState(() {
        isListening = speech.isListening;
      });
    } catch (error) {
      debugPrint('Microphone error: $error');

      if (!mounted) return;

      setState(() {
        isListening = false;
        errorMessage = 'Unable to start microphone. Please try again.';
      });
    }
  }

  Future<void> _stopListening() async {
    await speech.stop();

    if (!mounted) return;

    setState(() {
      isListening = false;

      if (recognizedText.isNotEmpty) {
        hasResult = true;
        accuracy = _calculateAccuracy(
          targetSentence,
          recognizedText,
        );
      }
    });
  }

  // SENTENCE MATCHING

  int _calculateAccuracy(String target, String spoken) {
    final targetWords = _normalizeWords(target);
    final spokenWords = _normalizeWords(spoken);

    if (targetWords.isEmpty || spokenWords.isEmpty) return 0;

    int matchedWords = 0;

    for (final word in targetWords) {
      if (spokenWords.contains(word)) {
        matchedWords++;
      }
    }

    return ((matchedWords / targetWords.length) * 100).round();
  }

  List<String> _normalizeWords(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
  }

  // PROGRESS TRACKING

  Future<void> _recordPracticeActivity() async {
    if (activityRecorded) return;

    try {
      await ProgressService.recordActivity();

      if (!mounted) return;

      setState(() {
        activityRecorded = true;
      });
    } catch (error) {
      debugPrint('Error recording pronunciation activity: $error');
    }
  }

  // PRACTICE CONTROLS

  void _tryAgain() {
    setState(() {
      recognizedText = '';
      accuracy = 0;
      hasResult = false;
      errorMessage = null;
    });
  }

  Future<void> _nextSentence() async {
    if (currentIndex < words.length - 1) {
      setState(() {
        currentIndex++;
        recognizedText = '';
        accuracy = 0;
        hasResult = false;
        errorMessage = null;
      });
      return;
    }

    if (activityRecorded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This practice session is already completed.'),
        ),
      );
      return;
    }

    await _recordPracticeActivity();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          activityRecorded
              ? 'Congratulations! Your pronunciation activity has been saved.'
              : 'Unable to save your progress. Please try again.',
        ),
      ),
    );
  }

  void _resetPractice() {
    speech.cancel();

    setState(() {
      currentIndex = 0;
      recognizedText = '';
      accuracy = 0;
      hasResult = false;
      isListening = false;
      isLoading = true;
      activityRecorded = false;
      errorMessage = null;
    });

    _initializePractice();
  }

  @override
  void dispose() {
    speech.cancel();
    flutterTts.stop();
    super.dispose();
  }

  // MAIN UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          'Pronunciation Practice',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (words.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            errorMessage ?? 'No practice sentences available.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            _buildSentenceCard(),
            const SizedBox(height: 24),
            _buildMicrophoneButton(),
            const SizedBox(height: 20),
            if (recognizedText.isNotEmpty) _buildRecognizedSpeech(),
            if (hasResult) ...[
              const SizedBox(height: 20),
              _buildAccuracyCard(),
              const SizedBox(height: 20),
              _buildResultButtons(),
            ],
            if (errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // HEADER

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Speak with Confidence',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Listen, speak and practise your English sentences.',
          style: TextStyle(
            fontSize: 14,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        LinearProgressIndicator(
          value: (currentIndex + 1) / words.length,
          backgroundColor: Colors.grey.shade200,
          color: AppTheme.secondary,
          minHeight: 7,
          borderRadius: BorderRadius.circular(10),
        ),
        const SizedBox(height: 8),
        Text(
          'Sentence ${currentIndex + 1} of ${words.length}',
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // SENTENCE CARD

  Widget _buildSentenceCard() {
    final word = words[currentIndex];

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'READ THIS SENTENCE',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1,
              fontWeight: FontWeight.bold,
              color: AppTheme.secondary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            targetSentence,
            style: const TextStyle(
              fontSize: 22,
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _speakSentence,
            icon: const Icon(Icons.volume_up_rounded),
            label: const Text('Listen to Sentence'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.secondary.withValues(alpha: 0.12),
              foregroundColor: AppTheme.secondary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          const Text(
            'Practice Tip',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Listen carefully. Notice each word, then speak slowly and clearly.',
            style: TextStyle(
              height: 1.5,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Vocabulary: ${word.word}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.secondary,
            ),
          ),
        ],
      ),
    );
  }

  // MICROPHONE BUTTON

  Widget _buildMicrophoneButton() {
    return Column(
      children: [
        GestureDetector(
          onTap: isListening ? _stopListening : _startListening,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 88,
            width: 88,
            decoration: BoxDecoration(
              color: isListening ? Colors.red : AppTheme.secondary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (isListening ? Colors.red : AppTheme.secondary)
                      .withValues(alpha: 0.25),
                  blurRadius: 20,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: Icon(
              isListening ? Icons.stop_rounded : Icons.mic_rounded,
              color: Colors.white,
              size: 38,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isListening ? 'Tap to stop recording' : 'Tap to start speaking',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        if (isListening) ...[
          const SizedBox(height: 6),
          const Text(
            'Listening...',
            style: TextStyle(color: Colors.red),
          ),
        ],
      ],
    );
  }

  // RECOGNIZED SPEECH

  Widget _buildRecognizedSpeech() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR SPEECH',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: AppTheme.secondary,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            recognizedText,
            style: const TextStyle(
              fontSize: 17,
              height: 1.5,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ACCURACY CARD

  Widget _buildAccuracyCard() {
    final isGood = accuracy >= 80;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Text(
            '$accuracy%',
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.bold,
              color: isGood ? AppTheme.secondary : Colors.orange,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isGood ? 'Good sentence match!' : 'Keep practising!',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'This score measures matching recognized words, not actual pronunciation quality.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // RESULT BUTTONS

  Widget _buildResultButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _tryAgain,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try Again'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _nextSentence,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('Next'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}



