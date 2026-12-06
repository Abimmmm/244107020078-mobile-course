import 'package:campus_notes/core/monitoring/crash_log.dart';
import 'package:campus_notes/core/monitoring/prefs_crash_log_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('readAll kosong saat belum ada log', () async {
    final store = PrefsCrashLogStore();

    expect(await store.readAll(), isEmpty);
  });

  test('menyimpan log terbaru di urutan pertama', () async {
    final store = PrefsCrashLogStore();

    await store.add(
      CrashLog(message: 'error lama', occurredAt: DateTime(2026, 11, 20)),
    );
    await store.add(
      CrashLog(message: 'error baru', occurredAt: DateTime(2026, 11, 21)),
    );

    final logs = await store.readAll();

    expect(logs.map((log) => log.message), ['error baru', 'error lama']);
  });

  test('membatasi maksimal 10 log', () async {
    final store = PrefsCrashLogStore();

    for (var index = 0; index < 12; index++) {
      await store.add(
        CrashLog(
          message: 'error $index',
          occurredAt: DateTime(2026, 11, 1).add(Duration(minutes: index)),
        ),
      );
    }

    final logs = await store.readAll();

    expect(logs, hasLength(PrefsCrashLogStore.maxEntries));
    expect(logs.first.message, 'error 11');
    expect(logs.last.message, 'error 2');
  });

  test('JSON rusak tidak membuat aplikasi crash', () async {
    SharedPreferences.setMockInitialValues({
      PrefsCrashLogStore.storageKey: 'bukan-json',
    });
    final store = PrefsCrashLogStore();

    expect(await store.readAll(), isEmpty);
  });

  test('clear menghapus semua log', () async {
    final store = PrefsCrashLogStore();
    await store.add(CrashLog(message: 'x', occurredAt: DateTime(2026, 11, 21)));

    await store.clear();

    expect(await store.readAll(), isEmpty);
  });
}
