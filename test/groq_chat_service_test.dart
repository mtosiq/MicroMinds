import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:MicroMinds/src/services/groq_chat_service.dart';

void main() {
  test('sends conversation to Groq and returns its answer', () async {
    late http.Request capturedRequest;
    final service = GroqChatService(
      apiKey: 'test-key',
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'Try adding garlic.'},
              },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(service.close);

    final answer = await service.sendMessage([
      const GroqChatMessage(role: 'user', content: 'How can I improve pasta?'),
    ]);

    expect(answer, 'Try adding garlic.');
    expect(capturedRequest.url.toString(),
        'https://api.groq.com/openai/v1/chat/completions');
    expect(capturedRequest.headers['Authorization'], 'Bearer test-key');
    final body = jsonDecode(capturedRequest.body) as Map<String, dynamic>;
    expect(body['model'], 'openai/gpt-oss-20b');
    expect((body['messages'] as List).last, {
      'role': 'user',
      'content': 'How can I improve pasta?',
    });
  });

  test('reports rejected API keys clearly', () async {
    final service = GroqChatService(
      apiKey: 'invalid-key',
      client: MockClient((_) async => http.Response('', 401)),
    );
    addTearDown(service.close);

    expect(
      () => service.sendMessage(const []),
      throwsA(
        isA<GroqApiException>().having(
          (error) => error.message,
          'message',
          contains('rejected the API key'),
        ),
      ),
    );
  });

  test('includes Groq details for a model or endpoint 404', () async {
    final service = GroqChatService(
      apiKey: 'test-key',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'message': 'The model is not available to this account.'},
          }),
          404,
        ),
      ),
    );
    addTearDown(service.close);

    expect(
      () => service.sendMessage(const []),
      throwsA(
        isA<GroqApiException>().having(
          (error) => error.message,
          'message',
          allOf(
            contains('Groq returned 404'),
            contains('not available to this account'),
          ),
        ),
      ),
    );
  });

  test('requires an API key', () async {
    final service = GroqChatService(
      apiKey: '',
      client: MockClient((_) async => http.Response('', 200)),
    );
    addTearDown(service.close);

    expect(
      () => service.sendMessage(const []),
      throwsA(isA<GroqApiException>().having(
        (error) => error.message,
        'message',
        contains('GROQ_API_KEY'),
      )),
    );
  });
}
