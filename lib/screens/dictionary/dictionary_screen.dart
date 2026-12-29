
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../services/dictionary_service.dart';

class DictionaryScreen extends StatefulWidget {
  final String languageCode;

  const DictionaryScreen({
    super.key,
    required this.languageCode,
  });

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  final FlutterTts _flutterTts = FlutterTts();

  Map<String, dynamic>? _wordData;

  final Map<String, Future<String?>> _exampleTranslations = {};

  bool _isLoading = false;
  bool _isTranslating = false;

  String? _errorMessage;
  String? _translationError;
  String? _regionalExplanation;

  int _searchRequest = 0;
  int _translationRequest = 0;

  @override
  void dispose() {
    _searchController.dispose();
    _flutterTts.stop();
    super.dispose();
  }

  String get _languageName {
    switch (widget.languageCode) {
      case 'ta':
        return 'Tamil';
      case 'hi':
        return 'Hindi';
      case 'te':
        return 'Telugu';
      case 'ml':
        return 'Malayalam';
      case 'kn':
        return 'Kannada';
      default:
        return 'Tamil';
    }
  }

  String get _languageLocale {
    switch (widget.languageCode) {
      case 'ta':
        return 'ta-IN';
      case 'hi':
        return 'hi-IN';
      case 'te':
        return 'te-IN';
      case 'ml':
        return 'ml-IN';
      case 'kn':
        return 'kn-IN';
      default:
        return 'ta-IN';
    }
  }

  Future<void> _searchWord([String? value]) async {
    final word = (value ?? _searchController.text).trim();

    if (word.isEmpty) return;

    final requestId = ++_searchRequest;
    _translationRequest++;

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _isTranslating = false;
      _errorMessage = null;
      _translationError = null;
      _regionalExplanation = null;
      _wordData = null;
      _exampleTranslations.clear();
    });

    try {
      final result = await DictionaryService.getWord(word);

      if (!mounted || requestId != _searchRequest) return;

      setState(() {
        _wordData = result;

        if (result == null) {
          _errorMessage = 'Word not found. Try another word.';
        }
      });

      if (result != null) {
        await _translateDefinition(result, requestId);
      }
    } catch (e) {
      if (!mounted || requestId != _searchRequest) return;

      setState(() {
        _errorMessage =
            'Unable to load word. Check your internet connection.';
      });
    } finally {
      if (mounted && requestId == _searchRequest) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String? _getFirstDefinition(Map<String, dynamic> data) {
    final meanings = data['meanings'];

    if (meanings is! List) return null;

    for (final meaning in meanings) {
      if (meaning is! Map) continue;

      final definitions = meaning['definitions'];

      if (definitions is! List) continue;

      for (final definition in definitions) {
        if (definition is! Map) continue;

        final text = definition['definition']?.toString().trim();

        if (text != null && text.isNotEmpty) {
          return text;
        }
      }
    }

    return null;
  }

  Future<void> _translateDefinition(
    Map<String, dynamic> data,
    int searchRequest,
  ) async {
    final definition = _getFirstDefinition(data);

    if (definition == null) {
      if (mounted && searchRequest == _searchRequest) {
        setState(() {
          _translationError = 'No definition available to translate.';
        });
      }
      return;
    }

    final requestId = ++_translationRequest;

    setState(() {
      _isTranslating = true;
      _translationError = null;
      _regionalExplanation = null;
    });

    try {
      final translated = await DictionaryService.translateText(
        text: definition,
        targetLanguage: widget.languageCode,
      );

      if (!mounted ||
          searchRequest != _searchRequest ||
          requestId != _translationRequest) {
        return;
      }

      setState(() {
        _regionalExplanation = translated;
        _translationError =
            translated == null ? 'No translation returned.' : null;
      });
    } catch (e) {
      if (!mounted ||
          searchRequest != _searchRequest ||
          requestId != _translationRequest) {
        return;
      }

      setState(() {
        _translationError = 'Translation unavailable. Please try again.';
      });
    } finally {
      if (mounted &&
          searchRequest == _searchRequest &&
          requestId == _translationRequest) {
        setState(() {
          _isTranslating = false;
        });
      }
    }
  }

  Future<void> _retryTranslation() async {
    if (_wordData == null) return;
    await _translateDefinition(_wordData!, _searchRequest);
  }

  Future<String?> _getExampleTranslation(String example) {
    return _exampleTranslations.putIfAbsent(
      example,
      () => DictionaryService.translateText(
        text: example,
        targetLanguage: widget.languageCode,
      ),
    );
  }

  void _retryExampleTranslation(String example) {
    setState(() {
      _exampleTranslations.remove(example);
    });
  }

  Widget _buildExampleTranslation(String example) {
    return FutureBuilder<String?>(
      future: _getExampleTranslation(example),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'Translating example...',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          );
        }

        final translated = snapshot.data;

        if (snapshot.hasError ||
            translated == null ||
            translated.trim().isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Example translation unavailable.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Retry translation',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      _retryExampleTranslation(example),
                  icon: const Icon(
                    Icons.refresh,
                    size: 19,
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF8F5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.translate,
                    size: 17,
                    color: Color(0xFF16A085),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$_languageName Translation',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Color(0xFF172554),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Listen to translation',
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        _speakTranslation(translated),
                    icon: const Icon(
                      Icons.volume_up,
                      size: 20,
                      color: Color(0xFF16A085),
                    ),
                  ),
                ],
              ),
              Text(
                translated,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.6,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _speakWord(String word) async {
    await _flutterTts.setLanguage('en-IN');
    await _flutterTts.setSpeechRate(0.45);
    await _flutterTts.speak(word);
  }

  Future<void> _speakTranslation(String text) async {
    try {
      await _flutterTts.setLanguage(_languageLocale);
      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.speak(text);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Regional language speech is unavailable.'),
        ),
      );
    }
  }

  List<dynamic> _getList(dynamic value) {
    return value is List ? value : [];
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF16A085)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegionalExplanation(String word) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF8F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF16A085).withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.translate,
                color: Color(0xFF16A085),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$_languageName Explanation',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF172554),
                  ),
                ),
              ),
              if (_regionalExplanation != null)
                IconButton(
                  tooltip: 'Listen to explanation',
                  onPressed: () =>
                      _speakTranslation(_regionalExplanation!),
                  icon: const Icon(
                    Icons.volume_up,
                    color: Color(0xFF16A085),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (_isTranslating)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text('Translating definition...'),
                ],
              ),
            )
          else if (_regionalExplanation != null)
            Text(
              _regionalExplanation!,
              style: const TextStyle(
                fontSize: 16,
                height: 1.6,
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _translationError ?? 'Translation unavailable.',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _retryTranslation,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry translation'),
                ),
              ],
            ),

          const SizedBox(height: 8),
          Text(
            'Selected language: $_languageName',
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWordDetails() {
    final data = _wordData!;

    final word = data['word']?.toString() ?? '';
    final phonetic = data['phonetic']?.toString() ?? '';

    final phonetics = _getList(data['phonetics']);
    final meanings = _getList(data['meanings']);

    final List<String> synonyms = [];
    final List<String> antonyms = [];

    for (final meaning in meanings) {
      if (meaning is! Map) continue;

      for (final item in _getList(meaning['synonyms'])) {
        if (item is String && !synonyms.contains(item)) {
          synonyms.add(item);
        }
      }

      for (final item in _getList(meaning['antonyms'])) {
        if (item is String && !antonyms.contains(item)) {
          antonyms.add(item);
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF8F5),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                word,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),
              const SizedBox(height: 6),
              if (phonetic.isNotEmpty)
                Text(
                  phonetic,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black54,
                  ),
                ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () => _speakWord(word),
                icon: const Icon(Icons.volume_up),
                label: const Text('Listen to pronunciation'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A085),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),

        _buildRegionalExplanation(word),

        if (phonetics.isNotEmpty) ...[
          _sectionTitle(
            'Pronunciation details',
            Icons.record_voice_over,
          ),
          ...phonetics.map((item) {
            if (item is! Map) return const SizedBox.shrink();

            final text = item['text']?.toString() ?? '';
            final audio = item['audio']?.toString() ?? '';

            if (text.isEmpty && audio.isEmpty) {
              return const SizedBox.shrink();
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                [
                  if (text.isNotEmpty) text,
                  if (audio.isNotEmpty) 'Audio available',
                ].join(' • '),
              ),
            );
          }),
        ],

        _sectionTitle(
          'Meanings and examples',
          Icons.menu_book,
        ),

        ...meanings.map((meaning) {
          if (meaning is! Map) return const SizedBox.shrink();

          final partOfSpeech =
              meaning['partOfSpeech']?.toString() ?? '';

          final definitions = _getList(meaning['definitions']);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (partOfSpeech.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    partOfSpeech.toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFF16A085),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

              ...definitions.map((definition) {
                if (definition is! Map) {
                  return const SizedBox.shrink();
                }

                final meaningText =
                    definition['definition']?.toString() ?? '';

                final example =
                    definition['example']?.toString() ?? '';

                if (meaningText.isEmpty && example.isEmpty) {
                  return const SizedBox.shrink();
                }

                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(meaningText),

                      if (example.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Example: $example',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        _buildExampleTranslation(example),
                      ],
                    ],
                  ),
                );
              }),
            ],
          );
        }),

        if (synonyms.isNotEmpty) ...[
          _sectionTitle('Synonyms', Icons.compare_arrows),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: synonyms.map((item) {
              return ActionChip(
                label: Text(item),
                onPressed: () {
                  _searchController.text = item;
                  _searchWord(item);
                },
              );
            }).toList(),
          ),
        ],

        if (antonyms.isNotEmpty) ...[
          _sectionTitle('Antonyms', Icons.swap_horiz),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: antonyms.map((item) {
              return ActionChip(
                label: Text(item),
                onPressed: () {
                  _searchController.text = item;
                  _searchWord(item);
                },
              );
            }).toList(),
          ),
        ],

        const SizedBox(height: 20),
        const Text(
          'Dictionary data is provided under its respective source licence.',
          style: TextStyle(
            fontSize: 11,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text(
          'English Dictionary',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF172554),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Discover new words',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Search for English words and improve your vocabulary.',
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 20),

              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: _searchWord,
                decoration: InputDecoration(
                  hintText: 'Enter an English word',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: _searchWord,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: CircularProgressIndicator(),
                  ),
                ),

              if (_errorMessage != null && !_isLoading)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ),

              if (_wordData != null && !_isLoading)
                _buildWordDetails(),
            ],
          ),
        ),
      ),
    );
  }
}

