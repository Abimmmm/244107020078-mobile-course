import 'package:campus_notes/core/security/redaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('menyamarkan Google API key', () {
    final output = redactSensitive(
      'request gagal untuk AIzaSyA1234567890abcdefghijklmnop',
    );

    expect(output, isNot(contains('AIzaSy')));
    expect(output, contains('[REDACTED_API_KEY]'));
  });

  test('menyamarkan Bearer token', () {
    final output = redactSensitive(
      'Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.payload.signature',
    );

    expect(output, isNot(contains('eyJhbGci')));
    expect(output, contains('Bearer [REDACTED_TOKEN]'));
  });

  test('menyamarkan nilai token/password pada assignment', () {
    final output = redactSensitive(
      'debug token=abc123 password=rahasia secret: nilai',
    );

    expect(output, isNot(contains('abc123')));
    expect(output, isNot(contains('rahasia')));
    expect(output, contains('token=[REDACTED]'));
    expect(output, contains('password=[REDACTED]'));
  });

  test('teks biasa tidak diubah', () {
    const input = 'API key belum diatur. Buka Settings untuk menyimpannya.';
    expect(redactSensitive(input), input);
  });

  test('stack trace yang memuat key ikut disamarkan', () {
    final stack = '''
#0 GeminiAiRepository.ask (package:campus_notes/...:20:5)
header x-goog-api-key: AIzaSyA1234567890abcdefghijklmnop
''';

    final output = redactSensitive(stack);

    expect(output, isNot(contains('AIzaSy')));
    expect(output, contains('[REDACTED'));
  });
}
