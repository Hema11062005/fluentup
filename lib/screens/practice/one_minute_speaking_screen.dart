
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/theme/app_theme.dart';
import '../../services/progress_service.dart';

class OneMinuteSpeakingScreen extends StatefulWidget {
  final String languageCode;
  final String learningMode;

  const OneMinuteSpeakingScreen({
    super.key,
    required this.languageCode,
    required this.learningMode,
  });

  @override
  State<OneMinuteSpeakingScreen> createState() =>
      _OneMinuteSpeakingScreenState();
}

class _OneMinuteSpeakingScreenState
    extends State<OneMinuteSpeakingScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();

  final List<String> topics = [
    'Introduce Yourself',
    'My Career Goals',
    'My Favourite Person',
    'Importance of Education',
    'Technology in Daily Life',
    'My Daily Routine',
    'My Biggest Achievement',
    'Why Communication Skills Matter',
    'My Dream Job',
    'How to Stay Motivated',
  ];

  int currentTopicIndex = 0;
  int remainingSeconds = 60;
  int wordCount = 0;
  int speakingDuration = 0;

  bool speechAvailable = false;
  bool isListening = false;
  bool isSessionActive = false;
  bool isFinished = false;
  bool activityRecorded = false;
  bool isFinishing = false;

  String recognizedText = '';
  String errorMessage = '';

  Timer? _timer;

  String get currentTopic => topics[currentTopicIndex];

  int get wordsPerMinute {
    if (speakingDuration <= 0) return 0;
    return (wordCount * 60 / speakingDuration).round();
  }

  String get paceFeedback {
    if (wordCount == 0) {
      return 'No speech was detected. Try again and speak clearly.';
    }

    if (speakingDuration < 10) {
      return 'Try speaking for a longer duration to get more useful feedback.';
    }

    if (wordsPerMinute < 80) {
      return 'You are speaking slowly. Try connecting your sentences naturally.';
    }

    if (wordsPerMinute <= 150) {
      return 'Good speaking pace! Keep practising to improve your fluency.';
    }

    return 'You are speaking quite fast. Try slowing down for better clarity.';
  }

  String get performanceMessage {
    if (wordCount == 0) {
      return 'Give it another try!';
    }

    if (wordCount < 30) {
      return 'Good start! Try speaking a little more next time.';
    }

    if (wordCount < 70) {
      return 'Nice effort! Keep building your confidence.';
    }

    if (wordCount < 110) {
      return 'Great job! You are building your speaking habit.';
    }

    return 'Excellent effort! Keep up your speaking practice.';
  }

  @override
  void initState() {
    super.initState();
    _initializeSpeech();
  }

  Future<void> _initializeSpeech() async {
    try {
      speechAvailable = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;

          if (status == 'notListening' && isSessionActive) {
            setState(() {
              isListening = false;
            });
          }
        },
        onError: (error) {
          if (!mounted) return;

          setState(() {
            isListening = false;
            errorMessage = error.errorMsg;
          });
        },
      );

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to initialize the microphone.';
      });
    }
  }

  Future<void> _startSpeaking() async {
    if (isSessionActive || isFinishing) return;

    if (!speechAvailable) {
      await _initializeSpeech();
    }

    if (!speechAvailable) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Speech recognition is not available.';
      });
      return;
    }

    setState(() {
      recognizedText = '';
      wordCount = 0;
      remainingSeconds = 60;
      speakingDuration = 0;
      isFinished = false;
      activityRecorded = false;
      errorMessage = '';
      isListening = true;
      isSessionActive = true;
    });

    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (remainingSeconds <= 1) {
          timer.cancel();

          setState(() {
            remainingSeconds = 0;
            speakingDuration = 60;
          });

          _finishSpeaking();
        } else {
          setState(() {
            remainingSeconds--;
            speakingDuration = 60 - remainingSeconds;
          });
        }
      },
    );

    try {
      await _speech.listen(
        onResult: (result) {
          if (!mounted || !isSessionActive) return;

          setState(() {
            recognizedText = result.recognizedWords;

            wordCount = recognizedText
                .trim()
                .split(RegExp(r'\s+'))
                .where((word) => word.isNotEmpty)
                .length;
          });
        },
        listenOptions: stt.SpeechListenOptions(
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 5),
          partialResults: true,
          cancelOnError: true,
        ),
      );

      if (mounted && isSessionActive && _speech.isListening) {
        setState(() {
          isListening = true;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isListening = false;
        errorMessage =
            'Microphone recognition stopped. The timer will continue.';
      });
    }
  }

  // FINISH SPEAKING AND SAVE ANALYTICS

  Future<void> _finishSpeaking() async {
    if (isFinishing || isFinished) return;

    isFinishing = true;
    _timer?.cancel();

    final int elapsedSeconds = 60 - remainingSeconds;

    if (_speech.isListening) {
      await _speech.stop();
    }

    if (!mounted) {
      isFinishing = false;
      return;
    }

    setState(() {
      isListening = false;
      isSessionActive = false;
      isFinished = true;
      speakingDuration = elapsedSeconds;
    });

    if (!activityRecorded &&
        (wordCount > 0 || elapsedSeconds > 0)) {
      activityRecorded = true;

      try {
        await ProgressService.recordSpeakingSession(
          recognizedText: recognizedText,
          durationSeconds: elapsedSeconds,
        );

        await ProgressService.recordActivity();
      } catch (e) {
        if (mounted) {
          setState(() {
            errorMessage =
                'Your speaking progress could not be saved.';
          });
        }
      }
    }

    isFinishing = false;
  }

  Future<void> _nextTopic() async {
    _timer?.cancel();

    if (_speech.isListening) {
      await _speech.cancel();
    }

    if (!mounted) return;

    setState(() {
      currentTopicIndex =
          (currentTopicIndex + 1) % topics.length;

      remainingSeconds = 60;
      speakingDuration = 0;
      recognizedText = '';
      wordCount = 0;
      isListening = false;
      isSessionActive = false;
      isFinished = false;
      activityRecorded = false;
      errorMessage = '';
      isFinishing = false;
    });
  }

  Widget _buildResultStat({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppTheme.secondary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: AppTheme.secondary,
              size: 25,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 19,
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
      ),
    );
  }

  Widget _buildFeedbackCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.insights_rounded,
                color: AppTheme.secondary,
              ),
              SizedBox(width: 10),
              Text(
                'Speaking Feedback',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            performanceMessage,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your speaking pace',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            paceFeedback,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(color: AppTheme.border),
          const SizedBox(height: 10),
          const Text(
            'Improvement tip',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            wordCount < 30
                ? 'Try preparing three ideas before you start speaking.'
                : 'Use connecting words such as because, however, '
                    'therefore and also to make your speech flow naturally.',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTranscriptCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Speech Transcript',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            recognizedText.isEmpty
                ? 'Your spoken words will appear here.'
                : recognizedText,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              height: 1.6,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('One-Minute Speaking'),
        backgroundColor: AppTheme.background,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Speak with confidence!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Speak about the topic for one minute. '
                'Express your thoughts naturally in English.',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 25),

              // TOPIC CARD
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  children: [
                    const Text(
                      'YOUR SPEAKING TOPIC',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      currentTopic,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'Think about your ideas and speak naturally.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // TIMER
              Center(
                child: Container(
                  height: 170,
                  width: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.secondary.withValues(alpha: 0.10),
                    border: Border.all(
                      color: AppTheme.secondary,
                      width: 5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$remainingSeconds',
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                      const Text(
                        'SECONDS',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 25),

              Center(
                child: Text(
                  isSessionActive
                      ? (isListening
                          ? 'Listening... Speak now!'
                          : 'Timer running... Speak when ready!')
                      : isFinished
                          ? 'Speaking session completed!'
                          : 'Ready to start?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: isFinishing
                      ? null
                      : isSessionActive
                          ? _finishSpeaking
                          : isFinished
                              ? _nextTopic
                              : _startSpeaking,
                  icon: Icon(
                    isSessionActive
                        ? Icons.stop_circle_outlined
                        : isFinished
                            ? Icons.skip_next
                            : Icons.mic,
                  ),
                  label: Text(
                    isFinishing
                        ? 'Finishing...'
                        : isSessionActive
                            ? 'Finish Speaking'
                            : isFinished
                                ? 'Next Topic'
                                : 'Start Speaking',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),

              if (errorMessage.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  errorMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ],

              const SizedBox(height: 25),

              // SPEAKING RESULTS
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your Speaking Results',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        _buildResultStat(
                          icon: Icons.text_fields_rounded,
                          label: 'Words',
                          value: '$wordCount',
                        ),
                        const SizedBox(width: 10),
                        _buildResultStat(
                          icon: Icons.timer_outlined,
                          label: 'Duration',
                          value: '${speakingDuration}s',
                        ),
                        const SizedBox(width: 10),
                        _buildResultStat(
                          icon: Icons.speed_rounded,
                          label: 'Words/min',
                          value: '$wordsPerMinute',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (isFinished) ...[
                const SizedBox(height: 18),
                _buildFeedbackCard(),
              ],

              const SizedBox(height: 18),

              _buildTranscriptCard(),

              const SizedBox(height: 20),

              const Text(
                'Tip: Speak clearly, use complete sentences, '
                'and avoid long pauses.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}



