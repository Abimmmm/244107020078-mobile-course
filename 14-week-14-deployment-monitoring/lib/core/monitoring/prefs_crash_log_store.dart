import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'crash_log.dart';
import 'crash_log_store.dart';

/// Menyimpan maksimal 10 error terakhir secara lokal.
///
/// Sengaja tanpa data pribadi: hanya pesan error, stack trace, waktu, dan
/// status fatal. Untuk beta produksi, store ini dapat diganti implementasi
/// Crashlytics/Sentry tanpa mengubah UI.
class PrefsCrashLogStore implements CrashLogStore {
  PrefsCrashLogStore({Future<SharedPreferences> Function()? prefs})
    : _getPrefs = prefs ?? SharedPreferences.getInstance;

  static const storageKey = 'crash_logs_v1';
  static const maxEntries = 10;

  final Future<SharedPreferences> Function() _getPrefs;

  @override
  Future<List<CrashLog>> readAll() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(storageKey);

    if (raw == null || raw.isEmpty) {
      return const [];
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) {
        return const [];
      }

      final logs = decoded
          .whereType<Map<String, dynamic>>()
          .map(CrashLog.fromJson)
          .toList();

      logs.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
      return logs;
    } catch (_) {
      // Data korup/format lama tidak boleh membuat aplikasi crash.
      return const [];
    }
  }

  @override
  Future<void> add(CrashLog log) async {
    final prefs = await _getPrefs();
    final logs = List<CrashLog>.of(await readAll());

    logs.insert(0, log);
    final trimmed = logs.take(maxEntries).toList();

    await prefs.setString(
      storageKey,
      jsonEncode(trimmed.map((item) => item.toJson()).toList()),
    );
  }

  @override
  Future<void> clear() async {
    final prefs = await _getPrefs();
    await prefs.remove(storageKey);
  }
}
