import 'package:campus_notes/core/monitoring/crash_log.dart';
import 'package:campus_notes/core/monitoring/crash_log_store.dart';

class FakeCrashLogStore implements CrashLogStore {
  final List<CrashLog> logs = [];

  @override
  Future<List<CrashLog>> readAll() async => List.of(logs);

  @override
  Future<void> add(CrashLog log) async {
    logs.insert(0, log);
  }

  @override
  Future<void> clear() async {
    logs.clear();
  }
}
