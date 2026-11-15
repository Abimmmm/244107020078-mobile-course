# AI Log — Fitur Pencarian Catatan (Minggu 9)

Dokumen ini menyimpan prompt, output awal AI, bukti verifikasi, dan keputusan
final. AI hanya mengusulkan; keputusan teknis ada di penulis.

## 1. Prompt yang dikirim

```text
Peran: senior Flutter dev.
Konteks: project Campus Notes, feature-first Clean Architecture
(presentation -> domain <- data), Riverpod 3, SQLite, Dio.
Entity Note { int? id, String title, String body, DateTime updatedAt, bool dirty }.
File terkait: features/notes/presentation/providers/note_provider.dart,
features/notes/presentation/pages/note_page.dart.
Tugas: tambah pencarian judul notes + empty state.
Batas: jangan ubah arsitektur, jangan panggil SQLite dari widget,
maksimal 80 baris, filter harus bisa diuji tanpa widget.
Output: kode + 3 test case + cara uji.
```

Konteks yang ditempel hanya potongan file relevan. Tidak ada API key, token,
maupun data pribadi.

## 2. Output awal AI (ringkas)

AI mengusulkan tiga bagian: use case, provider, dan UI. Inti use case yang
diusulkan:

```dart
class SearchNotes {
  const SearchNotes();

  List<Note> call({required List<Note> notes, required String query}) {
    return notes
        .where((note) => note.title.contains(query))
        .toList(growable: false);
  }
}
```

AI juga mengusulkan:

- `searchQueryProvider` sebagai `StateProvider<String>` dan
  `visibleNotesProvider` yang memfilter di provider.
- `SearchBar` + `SearchController` untuk UI.
- Filter juga mencocokkan `body`, bukan hanya judul.
- `ref.listen` untuk debounce 300 ms.

## 3. Verifikasi 6 langkah

| Langkah | Yang dilakukan | Hasil |
| --- | --- | --- |
| Baca tiap baris | Menandai `contains` tanpa normalisasi, filter `body`, dan controller ganda | 3 hal perlu keputusan |
| Cek import | `domain/usecases/search_notes.dart` hanya mengimpor entity | Sesuai dependency rule |
| Cek API | `AsyncValue.whenData`, `Notifier`, `NotifierProvider` dicek lewat autocomplete/analyzer | Semua ada di Riverpod 3.4.3 |
| `flutter analyze` | Setelah integrasi | `No issues found!` |
| Test | 6 unit test domain + 3 test provider | 9 test lulus setelah perbaikan |
| Uji manual | Query kosong, `belanja`, `BELANJA`, `zzz-tak-ada` | 2 hasil, 0 hasil + empty state |

### Halusinasi/logika yang terbukti salah

Klaim AI: pencarian “sudah case-insensitive”. Faktanya `contains` peka huruf besar/kecil.

Bukti test merah (tersimpan di `docs/bukti-test-merah.txt`):

```text
00:00 +1 -1: SearchNotes mengabaikan huruf besar/kecil [E]
  Expected: an object with length of <2>
    Actual: []
```

Perbaikan:

```dart
final normalized = query.trim().toLowerCase();
return notes
    .where((note) => note.title.toLowerCase().contains(normalized))
    .toList(growable: false);
```

Test yang sama menjadi hijau. Ini contoh "logika yakin tapi salah" yang hanya
terbukti lewat test, bukan lewat membaca kode.

## 4. Refactor ke layer yang benar

Output AI menaruh filter di dua tempat (provider dan widget). Keduanya digabung
menjadi satu use case murni:

```text
TextField
  -> searchQueryProvider (state UI)
  -> visibleNotesProvider (menjembatani AsyncValue)
  -> SearchNotes (aturan filter, domain)
  -> NotesList (render)
```

Tidak ada `where`/`toLowerCase` di widget. Tidak ada akses database dari widget.
Total use case ±20 baris, jauh di bawah batas 80 baris.

## 5. Tabel usulan vs keputusan

| Usulan AI | Keputusan | Alasan |
| --- | --- | --- |
| Use case `SearchNotes` di domain | **Terima** | Dapat diuji tanpa widget, sesuai dependency rule |
| `visibleNotesProvider` menurunkan hasil dari `notesProvider` | **Terima** | Satu sumber data, UI hanya membaca |
| `contains` tanpa normalisasi | **Tolak → perbaiki** | Test merah membuktikan tidak case-insensitive |
| Filter juga pada `body` | **Tolak** | Spesifikasi fitur adalah pencarian **judul**; menambah cakupan berarti perilaku dan test berubah |
| `SearchBar` + `SearchController` | **Tolak** | Menambah state kedua; `TextField` + satu controller lebih sederhana dan sudah memenuhi kebutuhan |
| Debounce 300 ms via `ref.listen` | **Tunda** | Bukan kebutuhan Minggu 9; dipertimbangkan pada optimasi Minggu 11 |
| `StateProvider<String>` | **Ganti** | Riverpod 3 mendorong `Notifier`; memakai `NotifierProvider` agar konsisten dengan kode lain |
| Test hanya kasus sukses | **Tolak** | Wajib ada kasus kosong, spasi, tidak cocok, dan judul vs isi |

## 6. Verifikasi akhir

```text
$ flutter analyze
No issues found!

$ dart format --set-exit-if-changed .
Formatted 0 files (0 changed)

$ flutter test
00:00 +17: All tests passed!

$ flutter test test/search_notes_test.dart
00:00 +6: All tests passed!
```

Keputusan akhir: fitur diterima dengan **satu perbaikan bug** (case folding),
**satu penyederhanaan** (satu controller), dan **satu penolakan cakupan**
(filter body). Semua keputusan dapat dijelaskan tanpa membuka AI.
