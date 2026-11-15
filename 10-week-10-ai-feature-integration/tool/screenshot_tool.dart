// Alat bantu pengembangan, bukan bagian dari test suite.
//
// Menghasilkan screenshot UI asli dari widget aplikasi tanpa emulator:
//   flutter test tool/screenshot_tool.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/data/providers.dart';
import 'package:campus_notes/features/chat/domain/repositories/ai_repository.dart';
import 'package:campus_notes/features/chat/domain/repositories/api_key_store.dart';
import 'package:campus_notes/features/chat/presentation/pages/chat_page.dart';
import 'package:campus_notes/features/chat/presentation/providers/chat_provider.dart';
import 'package:campus_notes/pages/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/misc.dart' show Override;

const _surface = Size(390, 844);

class _ScriptedAiRepository implements AiRepository {
  _ScriptedAiRepository({this.answer, this.error});

  final String? answer;
  final Failure? error;

  @override
  Future<String> ask(String prompt) async {
    if (error != null) {
      throw FailureException(error!);
    }

    return answer ?? 'Baik, saya bantu.';
  }
}

class _MemoryApiKeyStore implements ApiKeyStore {
  _MemoryApiKeyStore([this.value]);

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

  testWidgets('screenshot: chat kosong', (tester) async {
    await _pump(
      tester,
      const ChatPage(),
      overrides: [
        aiRepositoryProvider.overrideWithValue(_ScriptedAiRepository()),
      ],
    );
    await _capture(tester, '01-chat-empty');
  });

  testWidgets('screenshot: percakapan chat', (tester) async {
    await _pump(
      tester,
      const ChatPage(),
      overrides: [
        aiRepositoryProvider.overrideWithValue(
          _ScriptedAiRepository(
            answer:
                'Coba teknik Pomodoro: belajar 25 menit, istirahat 5 menit. '
                'Ulangi 4 kali lalu istirahat panjang.',
          ),
        ),
      ],
    );

    await tester.enterText(
      find.byKey(const Key('chat-input-field')),
      'Apa tips belajar efektif?',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    await _capture(tester, '02-chat-conversation');
  });

  testWidgets('screenshot: fallback error AI', (tester) async {
    await _pump(
      tester,
      const ChatPage(),
      overrides: [
        aiRepositoryProvider.overrideWithValue(
          _ScriptedAiRepository(
            error: const NetworkFailure(
              'API key belum diatur. Buka Settings untuk menyimpannya.',
            ),
          ),
        ),
      ],
    );

    await tester.enterText(
      find.byKey(const Key('chat-input-field')),
      'Jelaskan Riverpod singkat.',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    await _capture(tester, '03-chat-error');
  });

  testWidgets('screenshot: settings API key', (tester) async {
    await _pump(
      tester,
      const SettingsPage(),
      overrides: [
        apiKeyStoreProvider.overrideWithValue(
          _MemoryApiKeyStore('AIza-fake-key-untuk-screenshot'),
        ),
        forceOfflineProvider.overrideWith(_AlwaysOffline.new),
      ],
    );
    await _capture(tester, '04-settings-ai');
  });
}

class _AlwaysOffline extends ForceOfflineNotifier {
  @override
  bool build() => true;
}
