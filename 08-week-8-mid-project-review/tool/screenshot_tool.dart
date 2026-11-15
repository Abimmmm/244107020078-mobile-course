// Alat bantu pengembangan, bukan bagian dari test suite.
//
// Menghasilkan screenshot UI asli dari widget aplikasi tanpa emulator:
//   flutter test tool/screenshot_tool.dart
//
// Hasil ditulis ke folder screenshots/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/data/models/post.dart';
import 'package:campus_notes/data/providers.dart';
import 'package:campus_notes/features/notes/domain/entities/note.dart';
import 'package:campus_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:campus_notes/features/notes/presentation/pages/note_page.dart';
import 'package:campus_notes/features/notes/presentation/providers/note_provider.dart';
import 'package:campus_notes/features/notes/presentation/widgets/add_note_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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

Future<void> _pump(WidgetTester tester, {required List<Note> notes}) async {
  debugDisableShadows = false;
  tester.view.physicalSize = _surface * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('screenshot-boundary'),
      child: ProviderScope(
        overrides: [
          noteRepositoryProvider.overrideWithValue(_FakeNoteRepository(notes)),
          postsProvider.overrideWith((ref) async => const <Post>[]),
          forceOfflineProvider.overrideWith(() => _AlwaysOffline()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0B6E4F),
            ),
            useMaterial3: true,
          ),
          home: const NotesPage(),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

class _AlwaysOffline extends ForceOfflineNotifier {
  @override
  bool build() => true;
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('screenshot: notes kosong', (tester) async {
    await _pump(tester, notes: const []);
    await _capture(tester, '01-notes-empty');
  });

  testWidgets('screenshot: validasi judul', (tester) async {
    await _pump(tester, notes: const []);
    await tester.tap(find.byKey(const Key('add-note-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AddNoteDialog.saveButtonKey));
    await tester.pumpAndSettle();
    await _capture(tester, '02-add-note-validation');
  });

  testWidgets('screenshot: daftar catatan', (tester) async {
    await _pump(
      tester,
      notes: [
        Note(
          title: 'Tugas Mobile Minggu 8',
          body: 'Siapkan PR kecil, issue, dan bukti analyze + test.',
          updatedAt: DateTime(2026, 11, 15),
          dirty: true,
        ),
        Note(
          title: 'Review kode pasangan',
          body: 'Cek null-safety, error path, dan dependency rule.',
          updatedAt: DateTime(2026, 11, 14),
        ),
        Note(
          title: 'Catatan kuliah',
          body: 'Clean Architecture: presentation -> domain <- data.',
          updatedAt: DateTime(2026, 11, 12),
          dirty: true,
        ),
      ],
    );
    await _capture(tester, '03-notes-list');
  });
}
