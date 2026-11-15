import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/features/notes/domain/entities/note.dart';
import 'package:campus_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:campus_notes/features/notes/presentation/providers/note_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNoteRepository implements NoteRepository {
  _FakeNoteRepository(this.items);

  final List<Note> items;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    return (notes: items, failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    return (note: null, failure: null);
  }
}

void main() {
  final notes = [
    Note(title: 'Belanja bulanan', updatedAt: DateTime(2026, 11, 15)),
    Note(title: 'Kuliah Mobile', updatedAt: DateTime(2026, 11, 14)),
  ];

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: [
        noteRepositoryProvider.overrideWithValue(_FakeNoteRepository(notes)),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('visibleNotesProvider menampilkan semua saat query kosong', () async {
    final container = createContainer();
    await container.read(notesProvider.future);
    final filtered = container.read(visibleNotesProvider).requireValue;

    expect(filtered, hasLength(2));
  });

  test('visibleNotesProvider memfilter berdasarkan query', () async {
    final container = createContainer();
    await container.read(notesProvider.future);
    expect(container.read(visibleNotesProvider).requireValue, hasLength(2));

    container.read(searchQueryProvider.notifier).setQuery('belanja');

    final filtered = container.read(visibleNotesProvider).requireValue;
    expect(filtered, hasLength(1));
    expect(filtered.single.title, 'Belanja bulanan');
  });

  test('clear mengembalikan seluruh daftar', () async {
    final container = createContainer();
    await container.read(notesProvider.future);

    container.read(searchQueryProvider.notifier).setQuery('kuliah');
    expect(container.read(visibleNotesProvider).requireValue, hasLength(1));

    container.read(searchQueryProvider.notifier).clear();
    expect(container.read(visibleNotesProvider).requireValue, hasLength(2));
  });
}
