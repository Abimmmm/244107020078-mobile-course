import 'package:campus_notes/core/monitoring/crash_log.dart';
import 'package:campus_notes/core/monitoring/monitoring_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_crash_log_store.dart';

void main() {
  test('capture menyimpan pesan, stack, dan status fatal', () async {
    final store = FakeCrashLogStore();
    final service = MonitoringService(store);

    await service.capture(
      StateError('layanan gagal'),
      StackTrace.current,
      fatal: true,
    );

    final log = store.logs.single;
    expect(log.message, contains('layanan gagal'));
    expect(log.stack, isNotEmpty);
    expect(log.fatal, isTrue);
  });

  test('pesan error panjang dipotong agar penyimpanan tetap kecil', () async {
    final store = FakeCrashLogStore();
    final service = MonitoringService(store);

    await service.capture(
      StateError('x' * (CrashLog.maxMessageLength + 200)),
      StackTrace.empty,
    );

    expect(
      store.logs.single.message.length,
      lessThanOrEqualTo(CrashLog.maxMessageLength + 1),
    );
  });

  test('API key disamarkan sebelum disimpan', () async {
    final store = FakeCrashLogStore();
    final service = MonitoringService(store);

    await service.capture(
      StateError('request gagal AIzaSyA1234567890abcdefghijklmnop'),
      StackTrace.empty,
    );

    expect(store.logs.single.message, contains('[REDACTED_API_KEY]'));
    expect(store.logs.single.message, isNot(contains('AIzaSy')));
  });
}
