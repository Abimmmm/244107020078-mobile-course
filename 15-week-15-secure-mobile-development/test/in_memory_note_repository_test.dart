import 'package:campus_notes/features/notes/data/repositories/in_memory_note_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('addNote menyimpan catatan dan fetchNotes mengembalikannya', () async {
    final repository = InMemoryNoteRepository();

    final added = await repository.addNote(
      title: 'Tugas expo',
      body: 'Demo web',
    );
    final result = await repository.fetchNotes();

    expect(added.failure, isNull);
    expect(added.note?.id, 1);
    expect(result.failure, isNull);
    expect(result.notes, hasLength(1));
    expect(result.notes.single.title, 'Tugas expo');
  });

  test('catatan terbaru tampil lebih dulu', () async {
    final repository = InMemoryNoteRepository();

    await repository.addNote(title: 'Pertama');
    await repository.addNote(title: 'Kedua');

    final notes = (await repository.fetchNotes()).notes;

    expect(notes.map((note) => note.title), ['Kedua', 'Pertama']);
  });
}
