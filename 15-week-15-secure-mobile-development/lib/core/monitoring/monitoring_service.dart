import 'dart:async';

import 'package:flutter/foundation.dart';

import 'crash_log.dart';
import 'crash_log_store.dart';

/// Menangkap error global dan menyimpannya lewat [CrashLogStore].
///
/// Tidak mengirim data ke jaringan. Integrasi Crashlytics/Sentry dapat
/// ditambahkan sebagai store lain tanpa mengubah pemanggil.
class MonitoringService {
  MonitoringService(this._store);

  final CrashLogStore _store;
  bool _installed = false;

  Future<void> capture(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
  }) {
    return _store.add(CrashLog.fromError(error, stackTrace, fatal: fatal));
  }

  void installGlobalHandlers() {
    if (_installed) {
      return;
    }
    _installed = true;

    final previousFlutterError = FlutterError.onError;
    FlutterError.onError = (details) {
      previousFlutterError?.call(details);
      unawaited(capture(details.exception, details.stack));
    };

    final previousPlatformError = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(capture(error, stack, fatal: true));
      return previousPlatformError?.call(error, stack) ?? true;
    };
  }
}
