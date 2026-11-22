import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/note_provider.dart';
import '../widgets/add_note_dialog.dart';
import '../widgets/empty_notes_view.dart';
import '../widgets/error_view.dart';
import '../widgets/note_search_bar.dart';
import '../widgets/notes_list.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    // Tanpa debounce, setiap ketikan menjalankan filter + rebuild seluruh
    // daftar. Dengan 300 ms, hanya input terakhir yang diproses.
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) {
        return;
      }
      ref.read(searchQueryProvider.notifier).setQuery(value);
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    ref.read(searchQueryProvider.notifier).clear();
  }

  Future<void> _openAddNote() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const AddNoteDialog(),
    );

    if (saved == true && mounted) {
      // Catatan baru mungkin tidak cocok dengan filter yang sedang aktif.
      _clearSearch();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Catatan disimpan.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final notesAsync = ref.watch(visibleNotesProvider);

    // select: badge hanya rebuild saat jumlah hasil berubah, bukan setiap
    // kali AsyncValue berganti instance dengan isi yang sama.
    final resultCount = ref.watch(
      visibleNotesProvider.select((value) => value.asData?.value.length ?? 0),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Notes'),
        actions: [
          if (resultCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Badge(
                  label: Text('$resultCount'),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: NoteSearchBar(
              controller: _searchController,
              onChanged: _onSearchChanged,
              onClear: _clearSearch,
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
