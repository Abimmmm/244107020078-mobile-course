import 'dart:async';

import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/features/notes/domain/entities/note.dart';
import 'package:campus_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:campus_notes/features/notes/domain/usecases/get_notes.dart';
import 'package:campus_notes/features/notes/presentation/providers/note_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository({this.items = const [], this.fail = false});

  final List<Note> items;
  final bool fail;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    if (fail) {
      return (
        notes: const <Note>[],
        failure: const LocalFailure('db locked (simulasi)'),
      );
    }

    return (notes: items, failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    if (fail) {
      return (note: null, failure: const LocalFailure('db locked (simulasi)'));
    }

    return (
      note: Note(
        id: items.length + 1,
        title: title,
        body: body,
        updatedAt: DateTime(2026, 11, 15),
      ),
      failure: null,
    );
  }
}

void main() {
  final sampleNotes = [Note(title: 'A', updatedAt: DateTime(2026, 9, 27))];

  group('GetNotes', () {
    test('meneruskan daftar dari repository', () async {
      final result = await GetNotes(FakeNoteRepository(items: sampleNotes))
          .call();

      expect(result.failure, isNull);
      expect(result.notes, hasLength(1));
      expect(result.notes.first.title, 'A');
    });

    test('meneruskan failure tanpa melempar', () async {
      final result = await GetNotes(FakeNoteRepository(fail: true)).call();

      expect(result.failure, isA<LocalFailure>());
      expect(result.notes, isEmpty);
    });
  });

  group('notesProvider', () {
    test('sukses dengan repository palsu', () async {
      final container = ProviderContainer(
        overrides: [
          noteRepositoryProvider.overrideWithValue(
            FakeNoteRepository(items: sampleNotes),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notes = await container.read(notesProvider.future);

      expect(notes, hasLength(1));
      expect(notes.first.title, 'A');
    });

    test('melempar FailureException saat repository gagal', () async {
      final container = ProviderContainer(
        overrides: [
          noteRepositoryProvider.overrideWithValue(
            FakeNoteRepository(fail: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      final settled = Completer<AsyncValue<List<Note>>>();
      final subscription = container.listen<AsyncValue<List<Note>>>(
        notesProvider,
        (previous, next) {
          if (!next.isLoading && !settled.isCompleted) {
            settled.complete(next);
          }
        },
      );
      addTearDown(subscription.close);

      final state = await settled.future.timeout(const Duration(seconds: 5));

      expect(state.hasError, isTrue);
      expect(state.error, isA<FailureException>());
    });
  });
}
