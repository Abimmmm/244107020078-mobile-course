import 'package:campus_notes/core/format.dart';
import 'package:campus_notes/features/notes/data/models/note_model.dart';
import 'package:campus_notes/features/notes/domain/entities/note.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NoteModel', () {
    test('round-trip toMap/fromMap mempertahankan field', () {
      final model = NoteModel(
        id: 3,
        title: 'Tugas',
        body: 'Isi',
        updatedAt: DateTime(2026, 11, 15, 10, 30),
        dirty: true,
      );

      final map = model.toMap();
      final restored = NoteModel.fromMap(map);

      expect(map['dirty'], 1);
      expect(restored.id, 3);
      expect(restored.title, 'Tugas');
      expect(restored.body, 'Isi');
      expect(restored.updatedAt, DateTime(2026, 11, 15, 10, 30));
      expect(restored.dirty, isTrue);
    });

    test('fromMap aman terhadap field yang hilang', () {
      final model = NoteModel.fromMap({'title': 'Hanya judul'});

      expect(model.title, 'Hanya judul');
      expect(model.body, '');
      expect(model.dirty, isFalse);
      expect(model.updatedAt, DateTime.fromMillisecondsSinceEpoch(0));
    });

    test('toEntity menghasilkan entity domain', () {
      final model = NoteModel(
        title: 'A',
        body: 'B',
        updatedAt: DateTime(2026, 1, 1),
      );

      final entity = model.toEntity();

      expect(entity, isA<Note>());
      expect(entity.title, 'A');
      expect(entity.body, 'B');
    });
  });

  group('format', () {
    test('formatDate memberi nol di depan', () {
      expect(formatDate(DateTime(2026, 1, 5)), '05/01/2026');
    });

    test('normalizeRoute menambahkan slash', () {
      expect(normalizeRoute(''), '/');
      expect(normalizeRoute('home'), '/home');
      expect(normalizeRoute('/home'), '/home');
    });
  });
}
