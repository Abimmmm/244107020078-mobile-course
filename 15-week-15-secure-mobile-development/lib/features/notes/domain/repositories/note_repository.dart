import '../../../../core/failures.dart';
import '../entities/note.dart';

/// Kontrak data layer yang dibutuhkan domain.
///
/// Interface berada di domain agar dependency rule tetap terjaga:
/// domain tidak boleh mengetahui SQLite, Dio, ataupun Flutter.
abstract class NoteRepository {
  Future<({List<Note> notes, Failure? failure})> fetchNotes();

  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  });
}
