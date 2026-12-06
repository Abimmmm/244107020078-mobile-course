import 'dart:convert';

import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/features/chat/data/repositories/gemini_ai_repository.dart';
import 'package:campus_notes/features/chat/domain/repositories/api_key_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakeKeyStore implements ApiKeyStore {
  FakeKeyStore(this.value);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> save(String value) async {
    this.value = value;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

String _geminiBody(String text) {
  return jsonEncode({
    'candidates': [
      {
        'content': {
          'parts': [
            {'text': text},
          ],
        },
      },
    ],
  });
}

void main() {
  test('melempar FailureException saat API key belum diatur', () async {
    final repository = GeminiAiRepository(
      FakeKeyStore(null),
      client: MockClient((_) async => http.Response('{}', 200)),
    );

    await expectLater(
      repository.ask('Halo'),
      throwsA(
        isA<FailureException>().having(
          (error) => error.failure,
          'failure',
          isA<NetworkFailure>(),
        ),
      ),
    );
  });

  test('mengirim key lewat header dan prompt yang benar', () async {
    http.Request? captured;
    final repository = GeminiAiRepository(
      FakeKeyStore('key-123'),
      client: MockClient((request) async {
        captured = request;
        return http.Response(_geminiBody('Halo juga!'), 200);
      }),
    );

    final answer = await repository.ask('Apa kabar?');

    expect(answer, 'Halo juga!');
    expect(captured, isNotNull);
    expect(captured!.headers['x-goog-api-key'], 'key-123');
    expect(captured!.url.path, contains('gemini-2.0-flash'));
    expect(captured!.url.query, isEmpty);

    final body = jsonDecode(captured!.body) as Map<String, dynamic>;
    expect(
      body['systemInstruction']['parts'][0]['text'],
      GeminiAiRepository.systemPrompt,
    );
    expect(body['contents'][0]['parts'][0]['text'], 'Apa kabar?');
  });

  test('menggabungkan beberapa part jawaban', () async {
    final repository = GeminiAiRepository(
      FakeKeyStore('key'),
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Baris 1'},
                    {'text': 'Baris 2'},
                  ],
                },
              },
            ],
          }),
          200,
        ),
      ),
    );

    expect(await repository.ask('Halo'), 'Baris 1\nBaris 2');
  });

  test('menampilkan status HTTP saat permintaan ditolak', () async {
    final repository = GeminiAiRepository(
      FakeKeyStore('key'),
      client: MockClient((_) async => http.Response('rate limited', 429)),
    );

    await expectLater(
      repository.ask('Halo'),
      throwsA(
        isA<FailureException>().having(
          (error) => error.failure.message,
          'message',
          contains('429'),
        ),
      ),
    );
  });

  test('menangani respons tanpa candidates', () async {
    final repository = GeminiAiRepository(
      FakeKeyStore('key'),
      client: MockClient((_) async => http.Response('{}', 200)),
    );

    await expectLater(
      repository.ask('Halo'),
      throwsA(
        isA<FailureException>().having(
          (error) => error.failure.message,
          'message',
          contains('tidak mengembalikan jawaban'),
        ),
      ),
    );
  });

  test('menangani JSON rusak tanpa crash', () async {
    final repository = GeminiAiRepository(
      FakeKeyStore('key'),
      client: MockClient((_) async => http.Response('bukan-json', 200)),
    );

    await expectLater(repository.ask('Halo'), throwsA(isA<FailureException>()));
  });

  test('menerjemahkan kegagalan jaringan', () async {
    final repository = GeminiAiRepository(
      FakeKeyStore('key'),
      client: MockClient((_) async => throw http.ClientException('offline')),
    );

    await expectLater(
      repository.ask('Halo'),
      throwsA(
        isA<FailureException>().having(
          (error) => error.failure.message,
          'message',
          contains('Tidak dapat menghubungi'),
        ),
      ),
    );
  });
}
