import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'crash_log.dart';
import 'crash_log_store.dart';
import 'monitoring_service.dart';
import 'prefs_crash_log_store.dart';

final crashLogStoreProvider = Provider<CrashLogStore>((ref) {
  return PrefsCrashLogStore();
});

final monitoringServiceProvider = Provider<MonitoringService>((ref) {
  return MonitoringService(ref.watch(crashLogStoreProvider));
});

final crashLogsProvider = FutureProvider<List<CrashLog>>(
  (ref) => ref.watch(crashLogStoreProvider).readAll(),
  retry: (retryCount, error) => null,
);
