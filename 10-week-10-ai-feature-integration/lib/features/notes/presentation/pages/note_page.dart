import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/note_provider.dart';
import '../widgets/add_note_dialog.dart';
import '../widgets/empty_notes_view.dart';
import '../widgets/error_view.dart';
import '../widgets/notes_list.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddNote() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const AddNoteDialog(),
    );

    if (saved == true && mounted) {
      // Catatan baru mungkin tidak cocok dengan filter yang sedang aktif.
      _searchController.clear();
      ref.read(searchQueryProvider.notifier).clear();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Catatan disimpan.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final notesAsync = ref.watch(visibleNotesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Notes'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              key: const Key('note-search-field'),
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                ref.read(searchQueryProvider.notifier).setQuery(value);
              },
              decoration: InputDecoration(
                hintText: 'Cari judul catatan',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        key: const Key('clear-search-button'),
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(searchQueryProvider.notifier).clear();
                        },
                      ),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
              ),
            ),
          ),
        ),
      ),
      body: notesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: '$error',
          onRetry: () => ref.invalidate(notesProvider),
        ),
        data: (notes) => notes.isEmpty
            ? EmptyNotesView(isSearching: query.trim().isNotEmpty)
            : NotesList(notes: notes),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-note-button'),
        onPressed: _openAddNote,
        icon: const Icon(Icons.add),
        label: const Text('Catatan'),
      ),
    );
  }
}
