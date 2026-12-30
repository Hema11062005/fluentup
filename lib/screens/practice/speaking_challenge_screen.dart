
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/theme/app_theme.dart';
import '../../data/speaking_challenge_data.dart';
import '../../services/progress_service.dart';
import '../../services/speaking_challenge_service.dart';

class SpeakingChallengeScreen extends StatefulWidget {
  const SpeakingChallengeScreen({super.key});

  @override
  State<SpeakingChallengeScreen> createState() =>
      _SpeakingChallengeScreenState();
}

class _SpeakingChallengeScreenState
    extends State<SpeakingChallengeScreen> {
  Set<int> _completedDays = {};
  bool _isLoading = true;

  int get _completedCount => _completedDays.length;

  double get _progress {
    final total = SpeakingChallengeData.days.length;
    if (total == 0) return 0;
    return _completedCount / total;
  }

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    try {
      final days = await SpeakingChallengeService.getCompletedDays();

      if (!mounted) return;

      setState(() {
        _completedDays = days;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load challenge progress.'),
        ),
      );
    }
  }

  Future<void> _toggleDay(int day) async {
    final wasCompleted = _completedDays.contains(day);

    try {
      if (wasCompleted) {
        await SpeakingChallengeService.undoDay(day);
      } else {
        await SpeakingChallengeService.completeDay(day);
      }

      if (!mounted) return;

      setState(() {
        if (wasCompleted) {
          _completedDays.remove(day);
        } else {
          _completedDays.add(day);
        }
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save progress. Please try again.'),
        ),
      );

      rethrow;
    }
  }

  void _openDay(SpeakingChallengeDay challenge) {
    final completed = _completedDays.contains(challenge.day);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _ChallengeDetailsSheet(
          challenge: challenge,
          initiallyCompleted: completed,
          onToggleCompletion: _toggleDay,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('30-Day Speaking Challenge'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _loadProgress,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            _buildProgressCard(),
            const SizedBox(height: 24),
            const Text(
              'Your Daily Challenges',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            ...SpeakingChallengeData.days.map(_buildDayCard),
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'Practice every day. Speak with confidence!',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Speaking Journey',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '$_completedCount of ${SpeakingChallengeData.days.length} days completed',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _progress,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppTheme.secondary,
              ),
              minHeight: 9,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(_progress * 100).round()}% completed',
            style: const TextStyle(color: Colors.white70),
          ),
          if (_completedCount == SpeakingChallengeData.days.length) ...[
            const SizedBox(height: 14),
            const Text(
              'Congratulations! Challenge completed!',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDayCard(SpeakingChallengeDay challenge) {
    final completed = _completedDays.contains(challenge.day);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: completed ? const Color(0xFFEAF8F5) : AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: completed ? AppTheme.secondary : AppTheme.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openDay(challenge),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: completed
                    ? AppTheme.secondary
                    : AppTheme.primary.withValues(alpha: 0.1),
                child: completed
                    ? const Icon(Icons.check, color: Colors.white)
                    : Text(
                        '${challenge.day}',
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${challenge.task} • ${challenge.targetMinutes} min',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                completed ? Icons.check_circle : Icons.arrow_forward_ios,
                size: 17,
                color: completed
                    ? AppTheme.secondary
                    : AppTheme.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChallengeDetailsSheet extends StatefulWidget {
  final SpeakingChallengeDay challenge;
  final bool initiallyCompleted;
  final Future<void> Function(int day) onToggleCompletion;

  const _ChallengeDetailsSheet({
    required this.challenge,
    required this.initiallyCompleted,
    required this.onToggleCompletion,
  });

  @override
  State<_ChallengeDetailsSheet> createState() =>
      _ChallengeDetailsSheetState();
}

class _ChallengeDetailsSheetState
    extends State<_ChallengeDetailsSheet> {
  final stt.SpeechToText _speech = stt.SpeechToText();

  Timer? _timer;
  DateTime? _endTime;

  late int _remainingSeconds;
  late bool _completed;

  String _recognizedText = '';
  String _errorMessage = '';

  bool _speechAvailable = false;
  bool _isListening = false;
  bool _isRunning = false;
  bool _isFinished = false;
  bool _isSaving = false;
  bool _isInitializing = false;
  bool _progressRecorded = false;

  int get _totalSeconds => widget.challenge.targetMinutes * 60;

  int get _elapsedSeconds =>
      (_totalSeconds - _remainingSeconds).clamp(0, _totalSeconds);

  int get _wordCount {
    final text = _recognizedText.trim();
    return text.isEmpty ? 0 : text.split(RegExp(r'\s+')).length;
  }

  @override
  void initState() {
    super.initState();

    _remainingSeconds = _totalSeconds;
    _completed = widget.initiallyCompleted;

    _initializeSpeech();
  }

  Future<void> _initializeSpeech() async {
    if (_isInitializing) return;

    _isInitializing = true;

    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;

          if (status == 'notListening') {
            setState(() {
              _isListening = false;
            });
          }
        },
        onError: (error) {
          if (!mounted) return;

          setState(() {
            _isListening = false;
            _errorMessage = error.errorMsg;
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _speechAvailable = available;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _speechAvailable = false;
        _errorMessage = 'Unable to initialize the microphone.';
      });
    } finally {
      _isInitializing = false;
    }
  }

  Future<void> _startListening() async {
    if (_isListening || !_isRunning) return;

    if (!_speechAvailable) {
      await _initializeSpeech();
    }

    if (!_speechAvailable || !mounted || !_isRunning) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Microphone is not available. Check permission.';
        });
      }
      return;
    }

    try {
      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;

          setState(() {
            _recognizedText = result.recognizedWords;
          });
        },
        listenOptions: stt.SpeechListenOptions(
          listenFor: Duration(seconds: _totalSeconds),
          pauseFor: const Duration(seconds: 5),
          partialResults: true,
          cancelOnError: true,
        ),
      );

      if (!mounted) return;

      setState(() {
        _isListening = _speech.isListening;
        _errorMessage = _isListening
            ? ''
            : 'Microphone stopped. Tap Resume Microphone to continue.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isListening = false;
        _errorMessage = 'Unable to start the microphone.';
      });
    }
  }

  Future<void> _stopListening() async {
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (e) {
      debugPrint('Speech stop error: $e');
    }

    if (!mounted) return;

    setState(() {
      _isListening = false;
    });
  }

  void _startTimer() {
    if (_isRunning || _isFinished) return;

    if (_remainingSeconds <= 0) {
      _resetTimer();
      return;
    }

    _endTime = DateTime.now().add(
      Duration(seconds: _remainingSeconds),
    );

    setState(() {
      _isRunning = true;
      _errorMessage = '';
    });

    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _updateTimer(),
    );

    _startListening();
  }

  void _updateTimer() {
    if (!mounted || _endTime == null || !_isRunning) return;

    final difference = _endTime!.difference(DateTime.now());

    final seconds = (difference.inMilliseconds / 1000)
        .ceil()
        .clamp(0, _totalSeconds)
        .toInt();

    if (seconds <= 0) {
      _finishTimer();
      return;
    }

    if (seconds != _remainingSeconds) {
      setState(() {
        _remainingSeconds = seconds;
      });
    }
  }

  Future<void> _finishTimer() async {
    if (!_isRunning) return;

    _timer?.cancel();

    setState(() {
      _remainingSeconds = 0;
      _isRunning = false;
      _isFinished = true;
      _endTime = null;
    });

    await _stopListening();
  }

  Future<void> _pauseTimer() async {
    if (!_isRunning) return;

    _updateTimer();

    if (!_isRunning) return;

    _timer?.cancel();

    setState(() {
      _isRunning = false;
      _endTime = null;
    });

    await _stopListening();
  }

  Future<void> _resetTimer() async {
    _timer?.cancel();

    await _stopListening();

    if (!mounted) return;

    setState(() {
      _remainingSeconds = _totalSeconds;
      _isRunning = false;
      _isFinished = false;
      _endTime = null;
      _recognizedText = '';
      _errorMessage = '';
      _progressRecorded = false;
    });
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${remaining.toString().padLeft(2, '0')}';
  }

  Future<void> _recordProgress() async {
    if (_progressRecorded) return;

    final elapsedSeconds = _elapsedSeconds;

    if (elapsedSeconds <= 0 || _wordCount == 0) return;

    await ProgressService.recordSpeakingSession(
      wordsSpoken: _wordCount,
      durationSeconds: elapsedSeconds,
    );

    await ProgressService.recordActivity();

    _progressRecorded = true;
  }

  Future<void> _toggleCompletion() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    final wasCompleted = _completed;

    try {
      if (!wasCompleted) {
        await _recordProgress();
      }

      await widget.onToggleCompletion(widget.challenge.day);

      if (!mounted) return;

      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save challenge progress.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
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
              Text(
                'DAY ${widget.challenge.day}',
                style: const TextStyle(
                  color: AppTheme.secondary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.challenge.title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.challenge.instruction,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.6,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 24),

              // SPEAKING TIMER
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Speaking Timer',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _formatTime(_remainingSeconds),
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _isFinished ? null : _startTimer,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Start / Resume'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _isRunning ? _pauseTimer : null,
                          icon: const Icon(Icons.pause),
                          label: const Text('Pause'),
                        ),
                        IconButton(
                          onPressed: _resetTimer,
                          icon: const Icon(Icons.refresh),
                          tooltip: 'Reset timer',
                        ),
                      ],
                    ),
                    if (_isFinished) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Time completed! Great effort.',
                        style: TextStyle(
                          color: AppTheme.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'Elapsed: ${_formatTime(_elapsedSeconds)}',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // MICROPHONE STATUS
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isListening ? Icons.mic : Icons.mic_off,
                      color: AppTheme.secondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _isListening
                            ? 'Microphone is listening'
                            : _isRunning
                                ? 'Timer running. Microphone paused.'
                                : _isFinished
                                    ? 'Speaking session finished'
                                    : 'Microphone ready',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (_isRunning && !_isListening) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _startListening,
                    icon: const Icon(Icons.mic),
                    label: const Text('Resume Microphone'),
                  ),
                ),
              ],

              if (_errorMessage.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 13,
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // TRANSCRIPT
              const Text(
                'Your Speech Transcript',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 120),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Text(
                  _recognizedText.isEmpty
                      ? 'Your spoken words will appear here when speech recognition detects them.'
                      : _recognizedText,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Words detected: $_wordCount',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.secondary,
                ),
              ),
              const SizedBox(height: 24),

              // COMPLETION BUTTON
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _toggleCompletion,
                  icon: Icon(
                    _completed ? Icons.undo : Icons.check_circle,
                  ),
                  label: Text(
                    _isSaving
                        ? 'Saving...'
                        : _completed
                            ? 'Undo Completion'
                            : 'Mark as Completed',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _completed ? Colors.grey : AppTheme.secondary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Challenge completion is self-reported. '
                'The timer and transcript do not independently verify '
                'speaking quality.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
