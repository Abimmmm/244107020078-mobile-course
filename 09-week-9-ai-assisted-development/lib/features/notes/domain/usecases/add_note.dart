import '../../../../core/failures.dart';
import '../entities/note.dart';
import '../repositories/note_repository.dart';

/// Use case penambahan catatan.
///
/// Validasi judul berada di domain supaya aturan bisnis yang sama
/// dipakai oleh UI mana pun dan bisa diuji tanpa widget/database.
class AddNote {
  const AddNote(this._repository);

  final NoteRepository _repository;

  Future<({Note? note, Failure? failure})> call({
    required String title,
    String body = '',
  }) {
    final normalizedTitle = title.trim();

    if (normalizedTitle.isEmpty) {
      return Future.value((
        note: null,
        failure: const ValidationFailure('Judul catatan tidak boleh kosong.'),
      ));
    }

    return _repository.addNote(title: normalizedTitle, body: body.trim());
  }
}
