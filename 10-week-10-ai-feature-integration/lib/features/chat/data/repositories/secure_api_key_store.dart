import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/repositories/api_key_store.dart';

class SecureApiKeyStore implements ApiKeyStore {
  SecureApiKeyStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _storageKey = 'ai_api_key';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() {
    return _storage.read(key: _storageKey);
  }

  @override
  Future<void> save(String value) {
    return _storage.write(key: _storageKey, value: value.trim());
  }

  @override
  Future<void> clear() {
    return _storage.delete(key: _storageKey);
  }
}
