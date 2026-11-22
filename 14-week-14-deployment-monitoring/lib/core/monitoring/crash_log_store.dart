import 'crash_log.dart';

abstract class CrashLogStore {
  Future<List<CrashLog>> readAll();

  Future<void> add(CrashLog log);

  Future<void> clear();
}
