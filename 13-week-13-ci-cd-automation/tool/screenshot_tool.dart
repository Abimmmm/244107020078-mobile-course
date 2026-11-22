// Alat bantu pengembangan, bukan bagian dari test suite.
//
// Menghasilkan screenshot UI asli dari widget aplikasi tanpa emulator:
//   flutter test tool/screenshot_tool.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/features/chat/domain/repositories/ai_repository.dart';
import 'package:campus_notes/features/chat/presentation/pages/chat_page.dart';
import 'package:campus_notes/features/chat/presentation/providers/chat_provider.dart';
import 'package:campus_notes/features/notes/domain/entities/note.dart';
import 'package:campus_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:campus_notes/features/notes/presentation/pages/note_page.dart';
import 'package:campus_notes/features/notes/presentation/providers/note_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod/misc.dart' show Override;

const _surface = Size(390, 844);

class _FakeNoteRepository implements NoteRepository {
  _FakeNoteRepository(this.notes);

  final List<Note> notes;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    return (notes: notes, failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    return (
      note: Note(title: title, body: body, updatedAt: DateTime(2026, 11, 15)),
      failure: null,
    );
  }
}

class _ScriptedAiRepository implements AiRepository {
  _ScriptedAiRepository({this.answer});

  final String? answer;

  @override
  Future<String> ask(String prompt) async {
    return answer ?? 'Baik, saya bantu.';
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

  final notes = [
    Note(
      title: 'Belanja bulanan',
      body: 'Beras, telur, sayur, dan sabun.',
      updatedAt: DateTime(2026, 11, 15),
      dirty: true,
    ),
    Note(
      title: 'Belanja online',
      body: 'Cek ongkir sebelum checkout.',
      updatedAt: DateTime(2026, 11, 14),
    ),
    Note(
      title: 'Kuliah Mobile',
      body: 'Baca ulang materi Riverpod dan clean architecture.',
      updatedAt: DateTime(2026, 11, 13),
    ),
    Note(
      title: 'Tugas Mobile Minggu 11',
      body: 'Ukur baseline, terapkan minimal tiga optimasi.',
      updatedAt: DateTime(2026, 11, 12),
      dirty: true,
    ),
  ];

  testWidgets('screenshot: notes setelah optimasi', (tester) async {
    await _pump(
      tester,
      const NotesPage(),
      overrides: [
        noteRepositoryProvider.overrideWithValue(_FakeNoteRepository(notes)),
      ],
    );

    await tester.enterText(
      find.byKey(const Key('note-search-field')),
      'belanja',
    );
    // Debounce 300 ms + rebuild hasil.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await _capture(tester, '01-notes-optimized');
  });

  testWidgets('screenshot: validasi tambah catatan', (tester) async {
    await _pump(
      tester,
      const NotesPage(),
      overrides: [
        noteRepositoryProvider.overrideWithValue(_FakeNoteRepository(const [])),
      ],
    );

    await tester.tap(find.byKey(const Key('add-note-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-note-button')));
    await tester.pumpAndSettle();

    await _capture(tester, '03-add-note-validation');
  });

  testWidgets('screenshot: chat setelah optimasi', (tester) async {
    await _pump(
      tester,
      const ChatPage(),
      overrides: [
        aiRepositoryProvider.overrideWithValue(
          _ScriptedAiRepository(
            answer:
                'Gunakan teknik Pomodoro: 25 menit fokus, 5 menit '
                'istirahat, ulangi empat kali.',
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

    await _capture(tester, '02-chat-optimized');
  });
}
