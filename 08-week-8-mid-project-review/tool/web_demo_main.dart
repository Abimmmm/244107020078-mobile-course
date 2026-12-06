import 'package:campus_notes/app.dart';
import 'package:campus_notes/core/failures.dart';
import 'package:campus_notes/features/notes/domain/entities/note.dart';
import 'package:campus_notes/features/notes/domain/repositories/note_repository.dart';
import 'package:campus_notes/features/notes/presentation/providers/note_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Entrypoint demo web (sqflite tidak tersedia di browser).
///
/// Build: flutter build web --release -t tool/web_demo_main.dart
/// Tidak dipakai oleh aplikasi Android.
class _DemoNoteRepository implements NoteRepository {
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

void main() {
  runApp(
    ProviderScope(
      overrides: [
        noteRepositoryProvider.overrideWithValue(_DemoNoteRepository()),
      ],
      child: const CampusNotesApp(),
    ),
  );
}
