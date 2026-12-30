
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/theme/app_theme.dart';
import '../../services/ai_interactor_service.dart';

class AIInteractorScreen extends StatefulWidget {
  const AIInteractorScreen({super.key});

  @override
  State<AIInteractorScreen> createState() =>
      _AIInteractorScreenState();
}

class _AIInteractorScreenState extends State<AIInteractorScreen> {
  final AIInteractorService _aiService = AIInteractorService();
  final FlutterTts _flutterTts = FlutterTts();
  final SpeechToText _speechToText = SpeechToText();

  final TextEditingController _messageController =
      TextEditingController();

  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [];

  final List<String> _scenarios = [
    'Daily Conversation',
    'Job Interview',
    'Workplace English',
    'Travel Conversation',
    'General English Practice',
  ];

  String _selectedScenario = 'Daily Conversation';

  bool _isLoading = false;
  bool _isSpeaking = false;
  bool _isListening = false;
  bool _speechAvailable = false;

  @override
  void initState() {
    super.initState();

    _initializeTts();
    _initializeSpeech();
    _addWelcomeMessage();
  }

  // ---------------- TTS INITIALIZATION ----------------

  Future<void> _initializeTts() async {
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(0.45);
    await _flutterTts.setPitch(1.0);

    _flutterTts.setCompletionHandler(() {
      if (mounted) {
        setState(() {
          _isSpeaking = false;
        });
      }
    });

    _flutterTts.setCancelHandler(() {
      if (mounted) {
        setState(() {
          _isSpeaking = false;
        });
      }
    });

    _flutterTts.setErrorHandler((message) {
      if (mounted) {
        setState(() {
          _isSpeaking = false;
        });
      }
    });
  }

  // ---------------- SPEECH INITIALIZATION ----------------

  Future<void> _initializeSpeech() async {
    try {
      final available = await _speechToText.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) {
              setState(() {
                _isListening = false;
              });
            }
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() {
              _isListening = false;
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Speech recognition error: ${error.errorMsg}',
                ),
              ),
            );
          }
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
      });
    }
  }

  // ---------------- START / STOP LISTENING ----------------

  Future<void> _toggleListening() async {
    if (_isLoading) return;

    if (_isListening) {
      await _speechToText.stop();

      if (mounted) {
        setState(() {
          _isListening = false;
        });
      }

      return;
    }

    if (!_speechAvailable) {
      await _initializeSpeech();
    }

    if (!_speechAvailable) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Speech recognition is unavailable. Please check microphone permissions.',
          ),
        ),
      );

      return;
    }

    if (_isSpeaking) {
      await _flutterTts.stop();
    }

    try {
      await _speechToText.listen(
        onResult: (result) {
          if (!mounted) return;

          setState(() {
            _messageController.text = result.recognizedWords;

            _messageController.selection =
                TextSelection.fromPosition(
              TextPosition(
                offset: _messageController.text.length,
              ),
            );
          });
        },
        localeId: 'en_US',
        listenFor: const Duration(minutes: 2),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
      );

      if (mounted) {
        setState(() {
          _isListening = _speechToText.isListening;
          _isSpeaking = false;
        });
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to start microphone.'),
        ),
      );
    }
  }

  // ---------------- WELCOME MESSAGE ----------------

  void _addWelcomeMessage() {
    _messages.add({
      'text':
          'Hello! Welcome to FluentUp AI Interactor. 👋\n\n'
          'I am your personal English conversation partner. '
          'Let us improve your English together!\n\n'
          'Choose a scenario and send me your first message. '
          'You can also use the microphone to speak.',
      'isUser': false,
    });
  }

  // ---------------- SEND MESSAGE ----------------

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();

    if (message.isEmpty || _isLoading) {
      return;
    }

    if (_isListening) {
      await _speechToText.stop();
    }

    if (_isSpeaking) {
      await _flutterTts.stop();
    }

    if (!mounted) return;

    setState(() {
      _isListening = false;
      _isSpeaking = false;

      _messages.add({
        'text': message,
        'isUser': true,
      });

      _isLoading = true;
      _messageController.clear();
    });

    _scrollToBottom();

    try {
      final response = await _aiService.sendMessage(
        message: message,
        scenario: _selectedScenario.toLowerCase(),
      );

      if (!mounted) return;

      setState(() {
        _messages.add({
          'text': response,
          'isUser': false,
        });

        _isLoading = false;
      });

      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;

        _messages.add({
          'text':
              'Sorry! I could not connect to the AI assistant.\n\n'
              'Please check your internet connection and make sure '
              'the FluentUp backend server is running.\n\n'
              'Error: $error',
          'isUser': false,
          'isError': true,
        });
      });

      _scrollToBottom();
    }
  }

  // ---------------- TEXT TO SPEECH ----------------

  Future<void> _speakMessage(String text) async {
    try {
      if (_isSpeaking) {
        await _flutterTts.stop();

        if (!mounted) return;

        setState(() {
          _isSpeaking = false;
        });

        return;
      }

      if (_isListening) {
        await _speechToText.stop();
      }

      if (!mounted) return;

      setState(() {
        _isListening = false;
        _isSpeaking = true;
      });

      await _flutterTts.speak(text);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSpeaking = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to play AI voice.'),
        ),
      );
    }
  }

  // ---------------- SCROLL ----------------

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ---------------- DISPOSE ----------------

  @override
  void dispose() {
    _speechToText.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    _flutterTts.stop();

    super.dispose();
  }

  // ---------------- MAIN SCREEN ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text(
          'AI Interactor',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Stop voice',
            onPressed: () async {
              await _flutterTts.stop();

              if (mounted) {
                setState(() {
                  _isSpeaking = false;
                });
              }
            },
            icon: const Icon(Icons.volume_off),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildScenarioSelector(),

          Expanded(
            child: _buildChatMessages(),
          ),

          if (_isLoading) _buildLoadingIndicator(),

          _buildMessageInput(),
        ],
      ),
    );
  }

  // ---------------- SCENARIO SELECTOR ----------------

  Widget _buildScenarioSelector() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: AppTheme.primaryColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Choose your conversation practice',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _selectedScenario,
            dropdownColor: Colors.white,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            items: _scenarios.map((scenario) {
              return DropdownMenuItem<String>(
                value: scenario,
                child: Text(scenario),
              );
            }).toList(),
            onChanged: _isLoading
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _selectedScenario = value;
                      });
                    }
                  },
          ),
        ],
      ),
    );
  }

  // ---------------- CHAT MESSAGES ----------------

  Widget _buildChatMessages() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];

        final bool isUser = message['isUser'] as bool;
        final bool isError = message['isError'] == true;

        return Align(
          alignment: isUser
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(
              maxWidth:
                  MediaQuery.of(context).size.width * 0.82,
            ),
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isUser
                  ? AppTheme.primaryColor
                  : isError
                      ? Colors.red.shade50
                      : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft:
                    Radius.circular(isUser ? 16 : 4),
                bottomRight:
                    Radius.circular(isUser ? 4 : 16),
              ),
              boxShadow: [
                BoxShadow(
                  color:
                      Colors.black.withValues(alpha: 0.04),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isUser
                          ? Icons.person
                          : Icons.auto_awesome,
                      size: 16,
                      color: isUser
                          ? Colors.white70
                          : AppTheme.primaryColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isUser ? 'You' : 'FluentUp AI',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: isUser
                            ? Colors.white70
                            : AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SelectableText(
                  message['text'] as String,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: isUser
                        ? Colors.white
                        : Colors.black87,
                  ),
                ),
                if (!isUser && !isError) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: 'Listen to response',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _speakMessage(
                        message['text'] as String,
                      ),
                      icon: Icon(
                        Icons.volume_up,
                        color: AppTheme.primaryColor,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------- LOADING INDICATOR ----------------

  Widget _buildLoadingIndicator() {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
            ),
          ),
          SizedBox(width: 12),
          Text(
            'FluentUp AI is thinking...',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- MESSAGE INPUT ----------------

  Widget _buildMessageInput() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                minLines: 1,
                maxLines: 4,
                textCapitalization:
                    TextCapitalization.sentences,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  hintText: _isListening
                      ? 'Listening... speak now'
                      : 'Type or speak your English message...',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding:
                      const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),

            const SizedBox(width: 6),

            // MICROPHONE BUTTON

            Container(
              decoration: BoxDecoration(
                color: _isListening
                    ? Colors.red
                    : AppTheme.primaryColor,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                tooltip: _isListening
                    ? 'Stop listening'
                    : 'Start voice input',
                onPressed: _isLoading
                    ? null
                    : _toggleListening,
                icon: Icon(
                  _isListening
                      ? Icons.mic
                      : Icons.mic_none,
                  color: Colors.white,
                ),
              ),
            ),

            const SizedBox(width: 6),

            // SEND BUTTON

            Container(
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed:
                    _isLoading ? null : _sendMessage,
                icon: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

