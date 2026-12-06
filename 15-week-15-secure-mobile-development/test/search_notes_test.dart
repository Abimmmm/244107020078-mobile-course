import 'package:campus_notes/features/notes/domain/entities/note.dart';
import 'package:campus_notes/features/notes/domain/usecases/search_notes.dart';
import 'package:flutter_test/flutter_test.dart';

Note _note(String title, {String body = ''}) {
  return Note(title: title, body: body, updatedAt: DateTime(2026, 11, 15));
}

void main() {
  const search = SearchNotes();

  final notes = [
    _note('Belanja bulanan'),
    _note('Belanja online'),
    _note('Kuliah Mobile', body: 'jangan lupa belanja alat tulis'),
  ];

  group('SearchNotes', () {
    test('query kosong mengembalikan semua catatan', () {
      expect(search(notes: notes, query: ''), hasLength(3));
      expect(search(notes: notes, query: '   '), hasLength(3));
    });

    test('mengabaikan huruf besar/kecil', () {
      expect(search(notes: notes, query: 'belanja'), hasLength(2));
      expect(search(notes: notes, query: 'BELANJA'), hasLength(2));
    });

    test('memangkas spasi di awal dan akhir query', () {
      expect(search(notes: notes, query: '  Belanja  '), hasLength(2));
    });

    test('query tanpa kecocokan mengembalikan daftar kosong', () {
      expect(search(notes: notes, query: 'zzz-tak-ada'), isEmpty);
    });

    test('hanya mencari judul, bukan isi catatan', () {
      expect(search(notes: notes, query: 'alat tulis'), isEmpty);
      expect(search(notes: notes, query: 'Kuliah'), hasLength(1));
    });

    test('tidak mengubah daftar asli', () {
      final original = List<Note>.of(notes);
      search(notes: notes, query: 'belanja');
      expect(notes, original);
    });
  });
}
