/// Penyimpanan kunci API. Implementasi memakai secure storage, bukan
/// SharedPreferences atau hardcode di source code.
abstract class ApiKeyStore {
  Future<String?> read();

  Future<void> save(String value);

  Future<void> clear();
}
