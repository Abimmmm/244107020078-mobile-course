import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failures.dart';
import '../../../../data/local/db.dart';
import '../../data/repositories/in_memory_note_repository.dart';
import '../../data/repositories/note_repository_impl.dart';
import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../../domain/usecases/add_note.dart';
import '../../domain/usecases/get_notes.dart';
import '../../domain/usecases/search_notes.dart';

/// Data layer: pembuka database disuntikkan agar mudah diganti fake saat test.
final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  // shortcut: web demo memakai memori karena sqflite tidak jalan di browser,
  // upgrade ke sqflite_common_ffi_web bila web perlu persistensi nyata.
  if (kIsWeb && const bool.fromEnvironment('WEB_DEMO')) {
    return InMemoryNoteRepository();
  }

  return NoteRepositoryImpl(openNotesDb);
});

/// Domain layer: use case hanya menerima abstraksi repository.
final getNotesProvider = Provider<GetNotes>((ref) {
  return GetNotes(ref.watch(noteRepositoryProvider));
});

final addNoteProvider = Provider<AddNote>((ref) {
  return AddNote(ref.watch(noteRepositoryProvider));
});

/// Pencarian adalah aturan domain murni; provider hanya menjembatani UI.
final searchNotesProvider = Provider<SearchNotes>((ref) {
  return const SearchNotes();
});

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) {
    state = value;
  }

  void clear() {
    state = '';
  }
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

/// Daftar catatan yang sudah difilter. UI tidak pernah memfilter sendiri.
final visibleNotesProvider = Provider<AsyncValue<List<Note>>>((ref) {
  final query = ref.watch(searchQueryProvider);
  final search = ref.watch(searchNotesProvider);

  return ref
      .watch(notesProvider)
      .whenData((notes) => search(notes: notes, query: query));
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
