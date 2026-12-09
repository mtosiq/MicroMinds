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
  static const _model = 'openai/gpt-oss-20b';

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
        'Groq is not configured. Set GROQ_API_KEY in .env and run the app with '
        '--dart-define-from-file=.env.',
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
            'model': _model,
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
      final detail = _responseDetail(response.body);
      final message = switch (response.statusCode) {
        401 => 'Groq rejected the API key. Check your GROQ_API_KEY.',
        429 => 'Groq is receiving too many requests. Please try again shortly.',
        404 =>
          'Groq returned 404. Check that the selected model is available to '
              'your account and the API endpoint is correct.',
        _ => 'Groq request failed (${response.statusCode}). Please try again.',
      };
      throw GroqApiException(
        detail == null ? message : '$message Provider detail: $detail',
      );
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

  String? _responseDetail(String body) {
    final trimmedBody = body.trim();
    if (trimmedBody.isEmpty) return null;

    try {
      final decoded = jsonDecode(trimmedBody);
      if (decoded is Map) {
        final error = decoded['error'];
        if (error is Map && error['message'] is String) {
          final message = (error['message'] as String).trim();
          if (message.isNotEmpty) return _limitDetail(message);
        }
      }
    } on FormatException {
      return _limitDetail(trimmedBody);
    }

    return _limitDetail(trimmedBody);
  }

  String _limitDetail(String detail) =>
      detail.length <= 240 ? detail : '${detail.substring(0, 240)}...';

  void close() => _client.close();
}
