
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/theme/app_theme.dart';
import '../../services/progress_service.dart';
import '../../services/speaking_analysis_service.dart';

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
  final SpeakingAnalysisService _analysisService =
      SpeakingAnalysisService();

  final List<String> _topics = [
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

  int _currentTopicIndex = 0;
  int _remainingSeconds = 60;
  int _wordCount = 0;
  int _speakingDuration = 0;

  bool _speechAvailable = false;
  bool _isListening = false;
  bool _isSessionActive = false;
  bool _isFinished = false;
  bool _activityRecorded = false;
  bool _isFinishing = false;

  bool _isAnalyzing = false;

  String _recognizedText = '';
  String _errorMessage = '';
  String _aiAnalysis = '';
  String _analysisError = '';

  Timer? _timer;

  String get _currentTopic => _topics[_currentTopicIndex];

  int get _elapsedSeconds => 60 - _remainingSeconds;

  int get _wordsPerMinute {
    if (_speakingDuration == 0) return 0;

    return ((_wordCount * 60) / _speakingDuration).round();
  }

  String get _paceFeedback {
    if (_wordsPerMinute == 0) {
      return 'Start speaking to calculate your pace.';
    }

    if (_wordsPerMinute < 80) {
      return 'Your speaking pace is a little slow. Try speaking naturally.';
    }

    if (_wordsPerMinute <= 150) {
      return 'Good speaking pace! Keep practising.';
    }

    return 'You are speaking quite fast. Try to speak clearly.';
  }

  String get _performanceMessage {
    if (_wordCount == 0) {
      return 'Try speaking more about the selected topic.';
    }

    if (_wordCount < 30) {
      return 'Good start! Try adding more details.';
    }

    if (_wordCount < 70) {
      return 'Nice effort! Keep building your ideas.';
    }

    return 'Excellent effort! You expressed many ideas.';
  }

  @override
  void initState() {
    super.initState();
    _initializeSpeech();
  }

  Future<void> _initializeSpeech() async {
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;

          setState(() {
            _isListening = status == 'listening';
          });
        },
        onError: (error) {
          if (!mounted) return;

          setState(() {
            _errorMessage = error.errorMsg;
            _isListening = false;
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _speechAvailable = available;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to initialize speech recognition: $error';
      });
    }
  }

  Future<void> _startSpeaking() async {
    if (!_speechAvailable) {
      setState(() {
        _errorMessage =
            'Speech recognition is unavailable. Please check microphone permission.';
      });
      return;
    }

    if (_isSessionActive || _isFinishing) return;

    _timer?.cancel();

    setState(() {
      _remainingSeconds = 60;
      _wordCount = 0;
      _speakingDuration = 0;
      _recognizedText = '';
      _errorMessage = '';
      _aiAnalysis = '';
      _analysisError = '';
      _isAnalyzing = false;
      _isSessionActive = true;
      _isFinished = false;
      _activityRecorded = false;
      _isListening = true;
    });

    try {
      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;

          setState(() {
            _recognizedText = result.recognizedWords;
            _wordCount = _recognizedText
                .trim()
                .split(RegExp(r'\s+'))
                .where((word) => word.isNotEmpty)
                .length;
          });
        },
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 5),
        partialResults: true,
        cancelOnError: true,
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
        ),
      );

      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (timer) {
          if (!mounted || !_isSessionActive) {
            timer.cancel();
            return;
          }

          if (_remainingSeconds > 0) {
            setState(() {
              _remainingSeconds--;
              _speakingDuration = _elapsedSeconds;
            });
          } else {
            timer.cancel();
            _finishSpeaking();
          }
        },
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSessionActive = false;
        _isListening = false;
        _errorMessage = 'Unable to start speaking: $error';
      });
    }
  }

  Future<void> _finishSpeaking() async {
    if (_isFinishing || !_isSessionActive) return;

    _isFinishing = true;

    _timer?.cancel();

    final elapsedSeconds = _elapsedSeconds;

    try {
      await _speech.stop();
    } catch (_) {
      // Continue finishing even if speech recognition cannot stop.
    }

    if (!mounted) return;

    setState(() {
      _isSessionActive = false;
      _isListening = false;
      _isFinished = true;
      _speakingDuration = elapsedSeconds;
    });

    if (!_activityRecorded &&
        (_wordCount > 0 || elapsedSeconds > 0)) {
      try {
        await ProgressService.recordSpeakingSession(
          wordsSpoken: _wordCount,
          durationSeconds: elapsedSeconds,
        );

        await ProgressService.recordActivity();

        _activityRecorded = true;
      } catch (error) {
        if (mounted) {
          setState(() {
            _errorMessage =
                'Could not save local progress: $error';
          });
        }
      }
    }

    _isFinishing = false;

    if (!mounted) return;

    if (_recognizedText.trim().isNotEmpty) {
      _runAIAnalysis();
    } else {
      setState(() {
        _analysisError =
            'No speech transcript was captured. Try speaking again.';
      });
    }
  }

  Future<void> _runAIAnalysis() async {
    if (_isAnalyzing || _recognizedText.trim().isEmpty) return;

    setState(() {
      _isAnalyzing = true;
      _analysisError = '';
      _aiAnalysis = '';
    });

    try {
      final result = await _analysisService.analyzeSpeaking(
        transcript: _recognizedText,
        topic: _currentTopic,
        durationSeconds: _speakingDuration > 0
            ? _speakingDuration
            : 1,
        wordsPerMinute: _wordsPerMinute,
      );

      if (!mounted) return;

      setState(() {
        _aiAnalysis = result;
        _isAnalyzing = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _analysisError = error.toString();
        _isAnalyzing = false;
      });
    }
  }

  Future<void> _nextTopic() async {
    if (_isSessionActive) {
      _timer?.cancel();

      try {
        await _speech.cancel();
      } catch (_) {}
    }

    if (!mounted) return;

    setState(() {
      _currentTopicIndex =
          (_currentTopicIndex + 1) % _topics.length;

      _remainingSeconds = 60;
      _wordCount = 0;
      _speakingDuration = 0;

      _recognizedText = '';
      _errorMessage = '';
      _aiAnalysis = '';
      _analysisError = '';

      _isAnalyzing = false;
      _isListening = false;
      _isSessionActive = false;
      _isFinished = false;
      _activityRecorded = false;
      _isFinishing = false;
    });
  }

  Widget _buildResultStat(
    String title,
    String value,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.secondary,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppTheme.border,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: AppTheme.primary,
              size: 22,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lightbulb_outline,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Speaking Feedback',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _performanceMessage,
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _paceFeedback,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTranscriptCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.article_outlined,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Your Transcript',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _recognizedText.isEmpty
                ? 'No speech was recognized.'
                : _recognizedText,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAIAnalysisCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primary,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'AI Speaking Coach',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
              if (_isAnalyzing)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          if (_isAnalyzing)
            Text(
              'Gemini is analysing your speaking transcript. Please wait...',
              style: TextStyle(
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            )
          else if (_analysisError.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _analysisError,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _runAIAnalysis,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry AI Analysis'),
                ),
              ],
            )
          else if (_aiAnalysis.isNotEmpty)
            SelectableText(
              _aiAnalysis,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                height: 1.6,
              ),
            )
          else
            Text(
              'AI analysis is not available yet.',
              style: TextStyle(
                color: AppTheme.textSecondary,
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
        backgroundColor: AppTheme.background,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
        title: const Text('One-Minute Speaking'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.secondary,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppTheme.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TODAY’S SPEAKING TOPIC',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _currentTopic,
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Speak about this topic for one minute. Express your thoughts in English.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Center(
              child: SizedBox(
                width: 170,
                height: 170,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 170,
                      height: 170,
                      child: CircularProgressIndicator(
                        value: _remainingSeconds / 60,
                        strokeWidth: 9,
                        backgroundColor: AppTheme.border,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppTheme.primary,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$_remainingSeconds',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'SECONDS LEFT',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            Center(
              child: Text(
                _isSessionActive
                    ? (_isListening
                        ? 'Listening... Speak now!'
                        : 'Waiting for speech...')
                    : (_isFinished
                        ? 'Speaking session completed'
                        : 'Ready to begin'),
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isFinishing
                        ? null
                        : (_isSessionActive
                            ? _finishSpeaking
                            : _startSpeaking),
                    icon: Icon(
                      _isSessionActive
                          ? Icons.stop
                          : Icons.mic,
                    ),
                    label: Text(
                      _isFinishing
                          ? 'Finishing...'
                          : (_isSessionActive
                              ? 'Finish'
                              : 'Start Speaking'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _isFinishing
                      ? null
                      : _nextTopic,
                  icon: const Icon(Icons.skip_next),
                  label: const Text('Next'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primary,
                    padding: const EdgeInsets.symmetric(
                      vertical: 15,
                    ),
                  ),
                ),
              ],
            ),

            if (_errorMessage.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage,
                style: const TextStyle(
                  color: Colors.redAccent,
                ),
              ),
            ],

            if (_isFinished) ...[
              const SizedBox(height: 24),

              Row(
                children: [
                  _buildResultStat(
                    'Words',
                    '$_wordCount',
                    Icons.text_fields,
                  ),
                  const SizedBox(width: 10),
                  _buildResultStat(
                    'Duration',
                    '${_speakingDuration}s',
                    Icons.timer_outlined,
                  ),
                  const SizedBox(width: 10),
                  _buildResultStat(
                    'WPM',
                    '$_wordsPerMinute',
                    Icons.speed,
                  ),
                ],
              ),

              const SizedBox(height: 18),

              _buildFeedbackCard(),

              const SizedBox(height: 18),

              _buildAIAnalysisCard(),

              const SizedBox(height: 18),

              _buildTranscriptCard(),
            ],

            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.secondary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.tips_and_updates_outlined,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tip: Speak naturally, organise your thoughts, and use complete sentences. Focus on expressing your ideas clearly.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        height: 1.5,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

