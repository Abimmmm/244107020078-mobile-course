import 'dart:convert';
import 'dart:typed_data';

import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/data/models/post.dart';
import 'package:campus_notes/data/repositories/post_repository.dart';
import 'package:campus_notes/features/notes/domain/entities/note.dart';
import 'package:campus_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:campus_notes/features/notes/domain/usecases/search_notes.dart';
import 'package:campus_notes/features/notes/presentation/pages/note_page.dart';
import 'package:campus_notes/features/notes/presentation/providers/note_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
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

class _CountingSearchNotes extends SearchNotes {
  _CountingSearchNotes();

  int calls = 0;

  @override
  List<Note> call({required List<Note> notes, required String query}) {
    calls++;
    return super.call(notes: notes, query: query);
  }
}

class _TrackedItem extends StatelessWidget {
  _TrackedItem() {
    constructed++;
  }

  static int constructed = 0;
  static int built = 0;

  static void reset() {
    constructed = 0;
    built = 0;
  }

  @override
  Widget build(BuildContext context) {
    built++;
    return const SizedBox(height: 40);
  }
}

class _FakeHttpAdapter implements HttpClientAdapter {
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString(
      jsonEncode([
        {'userId': 1, 'id': 1, 'title': 'Post satu', 'body': 'Isi satu'},
        {'userId': 1, 'id': 2, 'title': 'Post dua', 'body': 'Isi dua'},
      ]),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets('ListView(children) membuat 1000 instance widget', (
    tester,
  ) async {
    _TrackedItem.reset();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(children: List.generate(1000, (_) => _TrackedItem())),
        ),
      ),
    );

    expect(_TrackedItem.constructed, 1000);
    // Element yang benar-benar dibangun tetap terbatas pada viewport.
    expect(_TrackedItem.built, lessThan(100));
  });

  testWidgets('ListView.builder hanya membuat widget yang terlihat', (
    tester,
  ) async {
    _TrackedItem.reset();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView.builder(
            itemCount: 1000,
            itemBuilder: (context, index) => _TrackedItem(),
          ),
        ),
      ),
    );

    expect(_TrackedItem.constructed, lessThan(100));
    expect(_TrackedItem.constructed, greaterThan(0));
  });

  testWidgets('debounce 300 ms mengurangi eksekusi filter', (tester) async {
    final search = _CountingSearchNotes();
    final notes = List.generate(
      30,
      (index) =>
          Note(title: 'Belanja $index', updatedAt: DateTime(2026, 11, 15)),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noteRepositoryProvider.overrideWithValue(_FakeNoteRepository(notes)),
          searchNotesProvider.overrideWithValue(search),
        ],
        child: const MaterialApp(home: NotesPage()),
      ),
    );
    await tester.pumpAndSettle();

    final callsBeforeTyping = search.calls;
    final field = find.byKey(const Key('note-search-field'));

    // Mengetik cepat: tanpa debounce ini memicu 7 eksekusi filter.
    for (final text in [
      'b',
      'be',
      'bel',
      'bela',
      'belan',
      'belanj',
      'belanja',
    ]) {
      await tester.enterText(field, text);
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(search.calls, callsBeforeTyping);

    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(search.calls - callsBeforeTyping, 1);
    expect(find.text('Belanja 0'), findsOneWidget);
    expect(find.text('Kuliah'), findsNothing);
  });

  test(
    'baseline: 7 perubahan query langsung memicu 7 eksekusi filter',
    () async {
      final search = _CountingSearchNotes();
      final notes = List.generate(
        30,
        (index) =>
            Note(title: 'Belanja $index', updatedAt: DateTime(2026, 11, 15)),
      );

      final container = ProviderContainer(
        overrides: [
          noteRepositoryProvider.overrideWithValue(_FakeNoteRepository(notes)),
          searchNotesProvider.overrideWithValue(search),
        ],
      );
      addTearDown(container.dispose);

      await container.read(notesProvider.future);
      final before = search.calls;

      for (final text in [
        'b',
        'be',
        'bel',
        'bela',
        'belan',
        'belanj',
        'belanja',
      ]) {
        container.read(searchQueryProvider.notifier).setQuery(text);
        container.read(visibleNotesProvider);
      }

      expect(search.calls - before, 7);
    },
  );

  test('cache repository mengurangi panggilan HTTP berulang', () async {
    final adapter = _FakeHttpAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    final repository = PostRepository(dio);

    final first = await repository.fetchPosts();
    final second = await repository.fetchPosts();

    expect(first, hasLength(2));
    expect(second, hasLength(2));
    expect(adapter.calls, 1);

    await repository.fetchPosts(forceRefresh: true);
    expect(adapter.calls, 2);
  });

  test('Post.fromJson tahan terhadap payload parsial', () {
    final post = Post.fromJson({'id': 7, 'title': 'Parsial'});

    expect(post.id, 7);
    expect(post.userId, 0);
    expect(post.body, '');
  });
}
