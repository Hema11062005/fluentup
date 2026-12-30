
import 'dart:convert';

import 'package:http/http.dart' as http;

class AIInteractorService {
  // Public HTTPS backend hosted on Render.
  static const String baseUrl =
      'https://fluentup-backend-q92j.onrender.com';

  Future<String> sendMessage({
    required String message,
    String scenario = 'daily conversation',
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/chat'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'message': message,
              'scenario': scenario,
            }),
          )
          .timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['reply'] ?? 'No response received from AI.';
      }

      throw Exception(
        'AI server error: ${response.statusCode} - ${response.body}',
      );
    } catch (e) {
      throw Exception('Unable to connect to FluentUp AI: $e');
    }
  }
}

