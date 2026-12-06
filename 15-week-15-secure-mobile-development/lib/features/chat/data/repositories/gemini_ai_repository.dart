import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/failures.dart';
import '../../domain/repositories/ai_repository.dart';
import '../../domain/repositories/api_key_store.dart';

class GeminiAiRepository implements AiRepository {
  GeminiAiRepository(
    this._keyStore, {
    http.Client? client,
    this.model = 'gemini-2.0-flash',
  }) : _client = client ?? http.Client();

  static const _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  static const systemPrompt =
      'Kamu asisten kampus yang ramah. Jawab dalam Bahasa Indonesia, '
      'maksimal 2 kalimat singkat. Jangan meminta atau mengulang data '
      'pribadi pengguna.';

  final ApiKeyStore _keyStore;
  final http.Client _client;
  final String model;

  @override
  Future<String> ask(String prompt) async {
    final apiKey = (await _keyStore.read())?.trim();

    if (apiKey == null || apiKey.isEmpty) {
      throw const FailureException(
        NetworkFailure(
          'API key belum diatur. Buka Settings untuk menyimpannya.',
        ),
      );
    }

    final uri = Uri.parse('$_baseUrl/$model:generateContent');

    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              // Header lebih aman daripada menaruh key di query string/log URL.
              'x-goog-api-key': apiKey,
            },
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {'text': systemPrompt},
                ],
              },
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': prompt},
                  ],
                },
              ],
              'generationConfig': {'temperature': 0.4, 'maxOutputTokens': 256},
            }),
          )
          .timeout(const Duration(seconds: 20));
    } on Exception {
      throw const FailureException(
        NetworkFailure(
          'Tidak dapat menghubungi layanan AI. Periksa koneksi Anda.',
        ),
      );
    }

    if (response.statusCode != 200) {
      throw FailureException(
        NetworkFailure(
          'Layanan AI menolak permintaan (${response.statusCode}). '
          'Coba lagi nanti.',
        ),
      );
    }

    final text = _extractText(response.body);

    if (text == null || text.trim().isEmpty) {
      throw const FailureException(
        NetworkFailure('Layanan AI tidak mengembalikan jawaban. Coba lagi.'),
      );
    }

    return text.trim();
  }

  String? _extractText(String body) {
    final Object? decoded;

    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return null;
    }

    if (decoded is! Map<String, dynamic>) {
      return null;
    }

    final candidates = decoded['candidates'];

    if (candidates is! List || candidates.isEmpty) {
      return null;
    }

    final candidate = candidates.first;

    if (candidate is! Map<String, dynamic>) {
      return null;
    }

    final content = candidate['content'];

    if (content is! Map<String, dynamic>) {
      return null;
    }

    final parts = content['parts'];

    if (parts is! List) {
      return null;
    }

    final texts = parts
        .whereType<Map<String, dynamic>>()
        .map((part) => part['text'])
        .whereType<String>()
        .toList();

    if (texts.isEmpty) {
      return null;
    }

    return texts.join('\n');
  }
}
