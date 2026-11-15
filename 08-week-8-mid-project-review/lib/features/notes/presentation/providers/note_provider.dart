import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failures.dart';
import '../../../../data/local/db.dart';
import '../../data/repositories/note_repository_impl.dart';
import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../../domain/usecases/add_note.dart';
import '../../domain/usecases/get_notes.dart';

/// Data layer: pembuka database disuntikkan agar mudah diganti fake saat test.
final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepositoryImpl(openNotesDb);
});

/// Domain layer: use case hanya menerima abstraksi repository.
final getNotesProvider = Provider<GetNotes>((ref) {
  return GetNotes(ref.watch(noteRepositoryProvider));
});

final addNoteProvider = Provider<AddNote>((ref) {
  return AddNote(ref.watch(noteRepositoryProvider));
});

/// Presentation layer: state yang dikonsumsi UI.
final notesProvider = FutureProvider<List<Note>>(
  (ref) async {
    final result = await ref.watch(getNotesProvider).call();

    if (result.failure != null) {
      throw FailureException(result.failure!);
    }

    return result.notes;
  },
  // Riverpod 3 mencoba ulang otomatis; matikan agar kegagalan langsung
  // tampil sebagai AsyncError dan dapat diuji secara deterministik.
  retry: (retryCount, error) => null,
);
