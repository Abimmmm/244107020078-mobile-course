import '../entities/note.dart';

/// Use case pencarian judul catatan.
///
/// Sengaja murni: tidak menyentuh widget, database, maupun HTTP sehingga
/// dapat diuji dengan daftar biasa.
class SearchNotes {
  const SearchNotes();

  List<Note> call({required List<Note> notes, required String query}) {
    final normalized = query.trim().toLowerCase();

    if (normalized.isEmpty) {
      return notes;
    }

    return notes
        .where((note) => note.title.toLowerCase().contains(normalized))
        .toList(growable: false);
  }
}
