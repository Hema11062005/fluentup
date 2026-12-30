
import 'dart:convert';

import 'package:http/http.dart' as http;

class SpeakingAnalysisService {
  static const String baseUrl =
      'https://fluentup-backend-q92j.onrender.com';

  Future<String> analyzeSpeaking({
    required String transcript,
    required String topic,
    required int durationSeconds,
    required int wordsPerMinute,
  }) async {
    if (transcript.trim().isEmpty) {
      throw Exception(
        'No speech transcript available for analysis.',
      );
    }

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/analyze-speaking'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'transcript': transcript,
              'topic': topic,
              'duration_seconds': durationSeconds,
              'words_per_minute': wordsPerMinute,
            }),
          )
          .timeout(const Duration(seconds: 90));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        return data['analysis'] ??
            'No analysis received from AI.';
      }

      throw Exception(
        'AI analysis error: ${response.statusCode} '
        '${response.body}',
      );
    } catch (error) {
      throw Exception(
        'Unable to connect to Speaking Coach: $error',
      );
    }
  }
}
