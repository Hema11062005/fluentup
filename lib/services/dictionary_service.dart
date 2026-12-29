
import 'dart:convert';

import 'package:http/http.dart' as http;

class DictionaryService {
  static const String _baseUrl =
      'https://api.opendictionary.dev/api/v2/entries/en';

  static const String _translationUrl =
      'https://api.mymemory.translated.net/get';

  // Cache successful translations to reduce API requests.
  static final Map<String, String> _translationCache = {};

  static Future<Map<String, dynamic>?> getWord(String word) async {
    final query = word.trim().toLowerCase();

    if (query.isEmpty) return null;

    try {
      final uri = Uri.parse(
        '$_baseUrl/${Uri.encodeComponent(query)}',
      );

      final response = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 404) return null;

      if (response.statusCode != 200) {
        throw Exception(
          'Dictionary request failed: ${response.statusCode}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      if (decoded is List && decoded.isNotEmpty) {
        final first = decoded.first;

        if (first is Map<String, dynamic>) {
          return first;
        }
      }

      return null;
    } catch (e) {
      throw Exception('Unable to load dictionary word: $e');
    }
  }

  // Translate English text into the selected regional language.
  static Future<String?> translateText({
    required String text,
    required String targetLanguage,
  }) async {
    final query = text.trim();
    final language = targetLanguage.trim().toLowerCase();

    if (query.isEmpty) return null;

    const supportedLanguages = [
      'ta',
      'hi',
      'te',
      'ml',
      'kn',
    ];

    if (!supportedLanguages.contains(language)) {
      throw Exception('Unsupported translation language.');
    }

    // MyMemory allows a maximum of 500 bytes per request.
    if (utf8.encode(query).length > 500) {
      throw Exception('Text is too long to translate in one request.');
    }

    final cacheKey = '${language}_$query';

    if (_translationCache.containsKey(cacheKey)) {
      return _translationCache[cacheKey];
    }

    try {
      final uri = Uri.parse(_translationUrl).replace(
        queryParameters: {
          'q': query,
          'langpair': 'en|$language',
        },
      );

      final response = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception(
          'Translation request failed: ${response.statusCode}',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid translation response.');
      }

      final status = decoded['responseStatus']?.toString();

      if (status != '200' || decoded['quotaFinished'] == true) {
        throw Exception(
          decoded['responseDetails']?.toString() ??
              'Translation service is temporarily unavailable.',
        );
      }

      final responseData = decoded['responseData'];

      if (responseData is! Map) {
        throw Exception('Translation result not available.');
      }

      final translatedText =
          responseData['translatedText']?.toString().trim();

      if (translatedText == null ||
          translatedText.isEmpty ||
          translatedText.toLowerCase() == 'null') {
        throw Exception('No translation was returned.');
      }

      _translationCache[cacheKey] = translatedText;

      return translatedText;
    } catch (e) {
      throw Exception('Unable to translate text: $e');
    }
  }
}
