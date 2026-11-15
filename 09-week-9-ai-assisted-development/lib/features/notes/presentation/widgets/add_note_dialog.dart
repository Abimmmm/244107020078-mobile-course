import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/note_provider.dart';

class AddNoteDialog extends ConsumerStatefulWidget {
  const AddNoteDialog({super.key});

  static const titleFieldKey = Key('note-title-field');
  static const bodyFieldKey = Key('note-body-field');
  static const saveButtonKey = Key('save-note-button');

  @override
  ConsumerState<AddNoteDialog> createState() => _AddNoteDialogState();
}

class _AddNoteDialogState extends ConsumerState<AddNoteDialog> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  String? _titleError;
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _titleError = null;
    });

    final result = await ref
        .read(addNoteProvider)
        .call(title: _titleController.text, body: _bodyController.text);

    if (!mounted) {
      return;
    }

    if (result.failure != null) {
      setState(() {
        _saving = false;
        _titleError = result.failure!.message;
      });
      return;
    }

    ref.invalidate(notesProvider);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Catatan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: AddNoteDialog.titleFieldKey,
              controller: _titleController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Judul',
                hintText: 'Mis. Tugas Mobile Minggu 8',
                errorText: _titleError,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: AddNoteDialog.bodyFieldKey,
              controller: _bodyController,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Isi (opsional)',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: AddNoteDialog.saveButtonKey,
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
