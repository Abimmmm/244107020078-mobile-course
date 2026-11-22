// Alat bantu pengembangan, bukan bagian dari test suite.
//
// Menghasilkan screenshot UI asli dari widget aplikasi tanpa emulator:
//   flutter test tool/screenshot_tool.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:campus_notes/core/monitoring/crash_log.dart';
import 'package:campus_notes/core/monitoring/crash_log_store.dart';
import 'package:campus_notes/core/monitoring/monitoring_providers.dart';
import 'package:campus_notes/features/chat/domain/repositories/api_key_store.dart';
import 'package:campus_notes/features/chat/presentation/providers/chat_provider.dart';
import 'package:campus_notes/features/diagnostics/presentation/pages/diagnostics_page.dart';
import 'package:campus_notes/pages/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/misc.dart' show Override;

const _surface = Size(390, 844);

class _FakeCrashLogStore implements CrashLogStore {
  _FakeCrashLogStore([List<CrashLog> logs = const []]) : logs = List.of(logs);

  final List<CrashLog> logs;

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

class _MemoryApiKeyStore implements ApiKeyStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> save(String value) async {
    this.value = value;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

Future<void> _loadFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null) {
    return;
  }

  final fontDir = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');
  if (!fontDir.existsSync()) {
    return;
  }

  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    var found = false;

    for (final file in files) {
      final path = '${fontDir.path}/$file';
      if (!File(path).existsSync()) {
        continue;
      }
      final bytes = await File(path).readAsBytes();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      found = true;
    }

    if (found) {
      await loader.load();
    }
  }

  await load('Roboto', const [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]);
  await load('MaterialIcons', const ['materialicons-regular.otf']);
}

Future<void> _capture(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('screenshot-boundary')),
  );

  debugDisableShadows = false;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('screenshots/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  List<Override> overrides = const [],
}) async {
  debugDisableShadows = false;
  tester.view.physicalSize = _surface * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('screenshot-boundary'),
      child: ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0B6E4F),
            ),
            useMaterial3: true,
          ),
          home: home,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('screenshot: diagnostik kosong', (tester) async {
    await _pump(
      tester,
      const DiagnosticsPage(),
      overrides: [
        crashLogStoreProvider.overrideWithValue(_FakeCrashLogStore()),
      ],
    );

    await _capture(tester, '01-diagnostics-empty');
  });

  testWidgets('screenshot: diagnostik dengan error', (tester) async {
    final store = _FakeCrashLogStore([
      CrashLog(
        message: 'StateError: Contoh error untuk menguji monitoring',
        stack: '#0 main (package:campus_notes/main.dart:10:3)',
        occurredAt: DateTime(2026, 11, 22, 9, 41),
        fatal: true,
      ),
      CrashLog(
        message: 'NetworkFailure: Layanan AI menolak permintaan (429).',
        occurredAt: DateTime(2026, 11, 21, 18, 5),
      ),
    ]);

    await _pump(
      tester,
      const DiagnosticsPage(),
      overrides: [crashLogStoreProvider.overrideWithValue(store)],
    );

    await _capture(tester, '02-diagnostics-errors');
  });

  testWidgets('screenshot: menu diagnostik di settings', (tester) async {
    await _pump(
      tester,
      const SettingsPage(),
      overrides: [apiKeyStoreProvider.overrideWithValue(_MemoryApiKeyStore())],
    );

    await _capture(tester, '03-settings-diagnostics');
  });
}
