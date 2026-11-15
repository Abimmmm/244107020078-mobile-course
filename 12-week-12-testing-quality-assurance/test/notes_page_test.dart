import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/features/notes/domain/entities/note.dart';
import 'package:campus_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:campus_notes/features/notes/presentation/pages/note_page.dart';
import 'package:campus_notes/features/notes/presentation/providers/note_provider.dart';
import 'package:campus_notes/features/notes/presentation/widgets/add_note_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository({List<Note> items = const [], this.failure})
    : items = List.of(items);

  final List<Note> items;
  final Failure? failure;
  int _nextId = 100;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    if (failure != null) {
      return (notes: const <Note>[], failure: failure);
    }

    return (notes: List.of(items), failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    final note = Note(
      id: _nextId++,
      title: title,
      body: body,
      updatedAt: DateTime(2026, 11, 15),
    );
    items.insert(0, note);
    return (note: note, failure: null);
  }
}

Future<void> pumpNotesPage(
  WidgetTester tester,
  FakeNoteRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [noteRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(home: NotesPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan empty state saat belum ada catatan', (tester) async {
    await pumpNotesPage(tester, FakeNoteRepository());

    expect(find.text('Belum ada catatan'), findsOneWidget);
    expect(find.byKey(const Key('add-note-button')), findsOneWidget);
  });

  testWidgets('menampilkan error dan tombol coba lagi', (tester) async {
    await pumpNotesPage(
      tester,
      FakeNoteRepository(failure: const LocalFailure('Gagal membaca catatan.')),
    );

    expect(find.text('Gagal membaca catatan.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('menolak judul kosong saat menambah catatan', (tester) async {
    await pumpNotesPage(tester, FakeNoteRepository());

    await tester.tap(find.byKey(const Key('add-note-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AddNoteDialog.saveButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Judul catatan tidak boleh kosong.'), findsOneWidget);
    expect(find.byKey(AddNoteDialog.titleFieldKey), findsOneWidget);
  });

  testWidgets('menambah catatan valid lalu tampil di daftar', (tester) async {
    await pumpNotesPage(tester, FakeNoteRepository());

    await tester.tap(find.byKey(const Key('add-note-button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(AddNoteDialog.titleFieldKey),
      'Tugas Mobile Minggu 12',
    );
    await tester.tap(find.byKey(AddNoteDialog.saveButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Tugas Mobile Minggu 12'), findsOneWidget);
    expect(find.text('Catatan disimpan.'), findsOneWidget);
  });

  testWidgets('pencarian menyaring daftar', (tester) async {
    await pumpNotesPage(
      tester,
      FakeNoteRepository(
        items: [
          Note(title: 'Belanja bulanan', updatedAt: DateTime(2026, 11, 15)),
          Note(title: 'Kuliah Mobile', updatedAt: DateTime(2026, 11, 14)),
        ],
      ),
    );

    await tester.enterText(
      find.byKey(const Key('note-search-field')),
      'belanja',
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Belanja bulanan'), findsOneWidget);
    expect(find.text('Kuliah Mobile'), findsNothing);
  });

  testWidgets('pencarian tanpa hasil menampilkan empty state khusus', (
    tester,
  ) async {
    await pumpNotesPage(
      tester,
      FakeNoteRepository(
        items: [
          Note(title: 'Belanja bulanan', updatedAt: DateTime(2026, 11, 15)),
        ],
      ),
    );

    await tester.enterText(
      find.byKey(const Key('note-search-field')),
      'zzz-tak-ada',
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Catatan tidak ditemukan'), findsOneWidget);
    expect(
      find.text('Coba kata kunci lain atau hapus filter pencarian.'),
      findsOneWidget,
    );
  });
}
