import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/note_provider.dart';
import '../widgets/add_note_dialog.dart';
import '../widgets/empty_notes_view.dart';
import '../widgets/error_view.dart';
import '../widgets/notes_list.dart';

class NotesPage extends ConsumerWidget {
  const NotesPage({super.key});

  Future<void> _openAddNote(BuildContext context) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const AddNoteDialog(),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Catatan disimpan.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(notesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Campus Notes')),
      body: notesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: '$error',
          onRetry: () => ref.invalidate(notesProvider),
        ),
        data: (notes) =>
            notes.isEmpty ? const EmptyNotesView() : NotesList(notes: notes),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-note-button'),
        onPressed: () => _openAddNote(context),
        icon: const Icon(Icons.add),
        label: const Text('Catatan'),
      ),
    );
  }
}
