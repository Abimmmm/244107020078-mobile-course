import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/features/notes/domain/entities/note.dart';
import 'package:campus_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:campus_notes/features/notes/domain/usecases/add_note.dart';
import 'package:flutter_test/flutter_test.dart';

class RecordingNoteRepository implements NoteRepository {
  RecordingNoteRepository({this.fail = false});

  final bool fail;
  String? lastTitle;
  String? lastBody;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    return (notes: const <Note>[], failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    lastTitle = title;
    lastBody = body;

    if (fail) {
      return (
        note: null,
        failure: const LocalFailure('Gagal menyimpan catatan.'),
      );
    }

    return (
      note: Note(
        id: 1,
        title: title,
        body: body,
        updatedAt: DateTime(2026, 11, 15),
      ),
      failure: null,
    );
  }
}

void main() {
  group('AddNote', () {
    test('menolak judul kosong tanpa menyentuh repository', () async {
      final repository = RecordingNoteRepository();
      final result = await AddNote(repository).call(title: '');

      expect(result.note, isNull);
      expect(result.failure, isA<ValidationFailure>());
      expect(repository.lastTitle, isNull);
    });

    test('menolak judul yang hanya berisi spasi', () async {
      final repository = RecordingNoteRepository();
      final result = await AddNote(repository).call(title: '   ');

      expect(result.failure?.message, 'Judul catatan tidak boleh kosong.');
      expect(repository.lastTitle, isNull);
    });

    test('memangkas spasi judul dan isi sebelum disimpan', () async {
      final repository = RecordingNoteRepository();
      final result = await AddNote(repository)
          .call(title: '  Tugas Mobile  ', body: '  kumpulkan Jumat  ');

      expect(result.failure, isNull);
      expect(result.note?.title, 'Tugas Mobile');
      expect(repository.lastTitle, 'Tugas Mobile');
      expect(repository.lastBody, 'kumpulkan Jumat');
    });

    test('meneruskan kegagalan repository apa adanya', () async {
      final repository = RecordingNoteRepository(fail: true);
      final result = await AddNote(repository).call(title: 'Valid');

      expect(result.note, isNull);
      expect(result.failure, isA<LocalFailure>());
    });
  });
}
