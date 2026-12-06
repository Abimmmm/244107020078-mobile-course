/// Menyamarkan pola rahasia sebelum teks disimpan/ditampilkan.
///
/// Bukan pengganti kontrol lain: hanya lapisan pertahanan agar token/API key
/// tidak muncul di log crash atau laporan.
library;

final _googleApiKey = RegExp(r'AIza[0-9A-Za-z\-_]{10,}');
final _bearerToken = RegExp(r'Bearer\s+[A-Za-z0-9._\-]+', caseSensitive: false);
final _assignment = RegExp(
  r'\b(api[_-]?key|access[_-]?token|refresh[_-]?token|auth[_-]?token'
  r'|token|password|secret)\b'
  r'(\s*[:=]\s*)'
  r'([^\s,;&]+)',
  caseSensitive: false,
);

String redactSensitive(String input) {
  var result = input.replaceAll(_googleApiKey, '[REDACTED_API_KEY]');
  result = result.replaceAllMapped(
    _bearerToken,
    (_) => 'Bearer [REDACTED_TOKEN]',
  );
  result = result.replaceAllMapped(
    _assignment,
    (match) => '${match[1]}${match[2]}[REDACTED]',
  );
  return result;
}
