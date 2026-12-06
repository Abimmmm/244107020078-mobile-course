import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../../../../core/failures.dart';

/// Repository in-memory untuk demo web.
///
/// `sqflite` tidak tersedia di browser; jalur ini hanya dipakai ketika build
/// web dijalankan dengan `--dart-define=WEB_DEMO=true`. Aplikasi Android tetap
/// memakai SQLite.
class InMemoryNoteRepository implements NoteRepository {
  final List<Note> _notes = [];
  int _nextId = 1;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    return (notes: List<Note>.unmodifiable(_notes), failure: null);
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
      updatedAt: DateTime.now(),
      dirty: true,
    );
    _notes.insert(0, note);

    return (note: note, failure: null);
  }
}
