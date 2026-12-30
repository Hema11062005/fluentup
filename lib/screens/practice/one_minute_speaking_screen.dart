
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
  static const int _sessionDuration = 60;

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
    'The Importance of Reading',
    'A Memorable Day in My Life',
    'My Favourite Technology',
    'How I Handle Challenges',
    'My Future Plans',
  ];

  int _currentTopicIndex = 0;
  int _remainingSeconds = _sessionDuration;
  int _wordCount = 0;
  int _speakingDuration = 0;

  bool _speechAvailable = false;
  bool _isListening = false;
  bool _isSessionActive = false;
  bool _isFinished = false;
  bool _isAnalyzing = false;
  bool _isFinishing = false;
  bool _activityRecorded = false;

  String _recognizedText = '';
  String _errorMessage = '';
  String _aiAnalysis = '';
  String _analysisError = '';

  Timer? _timer;

  String get _currentTopic => _topics[_currentTopicIndex];

  int get _elapsedSeconds =>
      (_sessionDuration - _remainingSeconds).clamp(0, _sessionDuration);

  int get _wordsPerMinute {
    if (_speakingDuration <= 0) return 0;

    return ((_wordCount * 60) / _speakingDuration).round();
  }

  String get _paceFeedback {
    if (_wordCount == 0) {
      return 'No speech was recognised. Try speaking in complete sentences.';
    }

    if (_wordsPerMinute < 80) {
      return 'Your pace is a little slow. Try speaking naturally and confidently.';
    }

    if (_wordsPerMinute <= 150) {
      return 'Good speaking pace! Keep practising.';
    }

    return 'You are speaking quite fast. Slow down and pronounce words clearly.';
  }

  String get _performanceMessage {
    if (_wordCount == 0) {
      return 'Try speaking more about the selected topic.';
    }

    if (_wordCount < 30) {
      return 'Good start! Try adding more details and examples.';
    }

    if (_wordCount < 70) {
      return 'Nice effort! Keep developing your ideas.';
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
        _speechAvailable = false;
        _errorMessage =
            'Unable to initialize speech recognition. Check microphone permission.';
      });
    }
  }

  Future<void> _startSpeaking() async {
    if (_isSessionActive || _isFinishing || _isAnalyzing) return;

    if (!_speechAvailable) {
      await _initializeSpeech();
    }

    if (!_speechAvailable || !mounted) {
      _showMessage(
        'Speech recognition is unavailable. Please check microphone permission.',
      );
      return;
    }

    _timer?.cancel();

    setState(() {
      _remainingSeconds = _sessionDuration;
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
      _isListening = false;
    });

    _startCountdown();

    try {
      await _speech.listen(
        onResult: (result) {
          if (!mounted || !_isSessionActive) return;

          final transcript = result.recognizedWords.trim();

          setState(() {
            _recognizedText = transcript;
            _wordCount = transcript.isEmpty
                ? 0
                : transcript
                    .split(RegExp(r'\s+'))
                    .where((word) => word.isNotEmpty)
                    .length;
          });
        },
        listenFor: const Duration(seconds: _sessionDuration),
        pauseFor: const Duration(seconds: 5),
        partialResults: true,
        cancelOnError: true,
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
        ),
      );

      if (!mounted) return;

      setState(() {
        _isListening = _speech.isListening;
      });
    } catch (error) {
      if (!mounted) return;

      _timer?.cancel();

      setState(() {
        _isSessionActive = false;
        _isListening = false;
        _errorMessage = 'Unable to start speaking: $error';
      });
    }
  }

  void _startCountdown() {
    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted || !_isSessionActive) {
          timer.cancel();
          return;
        }

        if (_remainingSeconds <= 1) {
          timer.cancel();
          setState(() {
            _remainingSeconds = 0;
            _speakingDuration = _sessionDuration;
          });
          _finishSpeaking();
          return;
        }

        setState(() {
          _remainingSeconds--;
          _speakingDuration = _elapsedSeconds;
        });
      },
    );
  }

  Future<void> _finishSpeaking() async {
    if (_isFinishing || !_isSessionActive) return;

    _isFinishing = true;
    _timer?.cancel();

    final elapsedSeconds = _elapsedSeconds;

    try {
      await _speech.stop();
    } catch (error) {
      debugPrint('Speech stop error: $error');
    }

    if (!mounted) {
      _isFinishing = false;
      return;
    }

    setState(() {
      _isSessionActive = false;
      _isListening = false;
      _isFinished = true;
      _speakingDuration = elapsedSeconds;
    });

    await _saveSpeakingProgress(elapsedSeconds);

    _isFinishing = false;

    if (!mounted) return;

    if (_recognizedText.trim().isNotEmpty) {
      await _runAIAnalysis();
    } else {
      setState(() {
        _analysisError =
            'No speech transcript was captured. Try another session.';
      });
    }
  }

  Future<void> _saveSpeakingProgress(int durationSeconds) async {
    if (_activityRecorded || durationSeconds <= 0) return;

    try {
      await ProgressService.recordSpeakingSession(
        wordsSpoken: _wordCount,
        durationSeconds: durationSeconds,
      );

      await ProgressService.recordActivity();

      _activityRecorded = true;
    } catch (error) {
      debugPrint('Speaking progress save error: $error');

      if (!mounted) return;

      setState(() {
        _errorMessage = 'Could not save your speaking progress.';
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
        _analysisError =
            'Speaking Coach is temporarily unavailable. Please try again.';
        _isAnalyzing = false;
      });

      debugPrint('AI speaking analysis error: $error');
    }
  }

  Future<void> _nextTopic() async {
    if (_isSessionActive || _isFinishing || _isAnalyzing) return;

    try {
      await _speech.cancel();
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      _currentTopicIndex =
          (_currentTopicIndex + 1) % _topics.length;

      _resetSessionState();
    });
  }

  void _resetSessionState() {
    _remainingSeconds = _sessionDuration;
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
  }

  Future<void> _tryAgain() async {
    if (_isAnalyzing || _isFinishing) return;

    try {
      await _speech.cancel();
    } catch (_) {}

    if (!mounted) return;

    setState(_resetSessionState);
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
          border: Border.all(color: AppTheme.border),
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
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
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
    return _informationCard(
      icon: Icons.lightbulb_outline,
      title: 'Speaking Feedback',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _performanceMessage,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _paceFeedback,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTranscriptCard() {
    return _informationCard(
      icon: Icons.article_outlined,
      title: 'Your Transcript',
      child: SelectableText(
        _recognizedText.isEmpty
            ? 'No speech was recognised.'
            : _recognizedText,
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 14,
          height: 1.6,
        ),
      ),
    );
  }

  Widget _buildAIAnalysisCard() {
    return _informationCard(
      icon: Icons.auto_awesome,
      title: 'AI Speaking Coach',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isAnalyzing)
            const Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Gemini is analysing your speaking transcript...',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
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
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                height: 1.6,
              ),
            )
          else
            const Text(
              'AI analysis will appear here after your speaking session.',
              style: TextStyle(
                color: AppTheme.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _informationCard({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildTimer() {
    return Center(
      child: SizedBox(
        width: 175,
        height: 175,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 175,
              height: 175,
              child: CircularProgressIndicator(
                value: _remainingSeconds / _sessionDuration,
                strokeWidth: 9,
                backgroundColor: AppTheme.border,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppTheme.primary,
                ),
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$_remainingSeconds',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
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
    );
  }

  Widget _buildControls() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isFinishing
                ? null
                : (_isSessionActive
                    ? _finishSpeaking
                    : _isAnalyzing
                        ? null
                        : _startSpeaking),
            icon: Icon(
              _isSessionActive ? Icons.stop : Icons.mic,
            ),
            label: Text(
              _isFinishing
                  ? 'Finishing...'
                  : _isSessionActive
                      ? 'Finish Speaking'
                      : _isFinished
                          ? 'New Session'
                          : 'Start Speaking',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton.icon(
          onPressed: _isSessionActive ||
                  _isFinishing ||
                  _isAnalyzing
              ? null
              : _nextTopic,
          icon: const Icon(Icons.skip_next),
          label: const Text('Next'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primary,
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
        ),
      ],
    );
  }

  Widget _buildResults() {
    if (!_isFinished) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isAnalyzing ? null : _tryAgain,
            icon: const Icon(Icons.replay),
            label: const Text('Practise Again'),
          ),
        ),
      ],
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
      body: SafeArea(
        child: SingleChildScrollView(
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
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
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
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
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
              _buildTimer(),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  _isSessionActive
                      ? (_isListening
                          ? 'Listening... Speak now!'
                          : 'Session running. Waiting for speech...')
                      : _isFinished
                          ? 'Speaking session completed'
                          : 'Ready to begin',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _buildControls(),
              if (_errorMessage.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage,
                  style: const TextStyle(
                    color: Colors.redAccent,
                  ),
                ),
              ],
              _buildResults(),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.secondary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.tips_and_updates_outlined,
                      color: AppTheme.primary,
                    ),
                    SizedBox(width: 10),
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
      ),
    );
  }
}
