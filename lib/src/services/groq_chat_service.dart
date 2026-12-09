import 'dart:convert';

import 'package:http/http.dart' as http;

class GroqChatMessage {
  const GroqChatMessage({required this.role, required this.content});

  final String role;
  final String content;
}

class GroqApiException implements Exception {
  const GroqApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GroqChatService {
  GroqChatService({
    String? apiKey,
    http.Client? client,
  })  : _apiKey = apiKey ?? _configuredApiKey,
        _client = client ?? http.Client();

  static const _configuredApiKey = String.fromEnvironment('GROQ_API_KEY');
  static final _endpoint =
      Uri.parse('https://api.groq.com/openai/v1/chat/completions');

  final String _apiKey;
  final http.Client _client;

  Future<String> sendMessage(List<GroqChatMessage> conversation) async {
    if (_apiKey.isEmpty) {
      throw const GroqApiException(
        'Groq is not configured. Run the app with '
        '--dart-define=GROQ_API_KEY=your_api_key.',
      );
    }

    final response = await _client
        .post(
          _endpoint,
          headers: {
            'Authorization': 'Bearer $_apiKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': 'llama-3.3-70b-versatile',
            'messages': [
              {
                'role': 'system',
                'content': 'You are a helpful cooking and recipe assistant. Give '
                    'clear, practical answers about food, cooking, and recipes.',
              },
              for (final message in conversation)
                {'role': message.role, 'content': message.content},
            ],
          }),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      final message = switch (response.statusCode) {
        401 => 'Groq rejected the API key. Check your GROQ_API_KEY.',
        429 => 'Groq is receiving too many requests. Please try again shortly.',
        _ => 'Groq request failed (${response.statusCode}). Please try again.',
      };
      throw GroqApiException(message);
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = data['choices'] as List<dynamic>?;
    final content = choices?.isNotEmpty == true
        ? (choices!.first as Map<String, dynamic>)['message']
            as Map<String, dynamic>?
        : null;
    final answer = content?['content'] as String?;
    if (answer == null || answer.trim().isEmpty) {
      throw const GroqApiException('Groq returned an empty response.');
    }
    return answer.trim();
  }

  void close() => _client.close();
}
