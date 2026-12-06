# Minggu 9 — AI-Assisted Development / Vibe Coding

Minggu 9 menambah **satu fitur kecil** ke project Minggu 8: pencarian judul catatan
beserta empty state. Setiap perubahan dibaca, diuji, dipindahkan ke layer yang
benar, dan didokumentasikan sebelum diterima.

## Fitur yang ditambahkan

- Kotak pencarian di halaman Notes (`note-search-field`).
- Filter **judul** catatan, tidak peka huruf besar/kecil, spasi awal/akhir diabaikan.
- Tombol hapus pencarian.
- Empty state khusus saat pencarian tidak menemukan hasil.
- Filter berupa use case domain murni (`SearchNotes`), bukan logika di widget.

| Sebelum | Sesudah |
| --- | --- |
| Daftar penuh, tidak ada cara mencari | Pencarian judul + hasil langsung + empty state |

## Struktur perubahan

```text
lib/features/notes/
├── domain/usecases/search_notes.dart        # aturan filter murni
└── presentation/
    ├── providers/note_provider.dart         # searchQueryProvider, visibleNotesProvider
    ├── pages/note_page.dart                 # search field + empty state
    └── widgets/empty_notes_view.dart        # dua varian empty state
test/
├── search_notes_test.dart                   # 6 test domain
└── search_provider_test.dart                # 3 test provider
```

Alur data: `TextField` → `searchQueryProvider` → `visibleNotesProvider` →
`SearchNotes` (domain) → daftar hasil. Widget tidak pernah memanggil
`where`/`contains` sendiri.

## Prompt inti (5 slot)

```text
Peran : senior Flutter dev
Konteks: feature-first (presentation -> domain <- data), Riverpod 3,
         SQLite, entity Note {title, body, updatedAt, dirty}
Tugas : tambah pencarian judul notes + empty state
Batas : jangan ubah arsitektur, maks 80 baris, filter di domain
Output: kode + 3 test case + cara uji
```

Konteks yang ditempel: `note_provider.dart`, `note_page.dart`, entity `Note`,
dan struktur folder. Tidak ada token/secret yang dikirim.

## Hasil yang dicapai

- Pencarian judul berjalan case-insensitive, trim, dan memiliki empty state.
- Filter dipindahkan dari widget ke use case domain `SearchNotes`.
- 9 test baru (6 unit + 3 provider); total 17 test lulus.
- `flutter analyze` dan `dart format` bersih.

## Hasil mesin

```text
$ flutter analyze
No issues found!

$ dart format --set-exit-if-changed .
Formatted 0 files (0 changed)

$ flutter test
00:00 +17: All tests passed!
```

## Dokumentasi proses

- [`docs/ai-log.md`](docs/ai-log.md) — prompt, output awal, 6 langkah verifikasi,
  temuan yang terbukti, refactor, dan tabel terima/tolak.
- [`docs/bukti-test-merah.txt`](docs/bukti-test-merah.txt) — output test merah
  sebelum bug case-sensitive diperbaiki.

## Screenshot

- `screenshots/01-notes-list.png` — daftar penuh.
- `screenshots/02-search-results.png` — pencarian "belanja".
- `screenshots/03-search-empty.png` — empty state saat tidak ada kecocokan.

Screenshot dirender dari widget asli dengan `flutter test tool/screenshot_tool.dart`
(tanpa emulator).

### Aplikasi berjalan (Chrome)

Dijalankan lewat `tool/web_demo_main.dart` (notes in-memory untuk web) dan
diambil dengan Chromium headless viewport 390×844.

| Daftar catatan | Pencarian "belanja" | Settings |
| --- | --- | --- |
| <img src="screenshots/run-01-notes.png" width="240"> | <img src="screenshots/run-03-search.png" width="240"> | <img src="screenshots/run-05-settings.png" width="240"> |

## Cara menjalankan

```bash
flutter pub get
flutter analyze
dart format --set-exit-if-changed .
flutter test
flutter run
```

## Stack

Flutter 3.47 · Dart 3.13 · Riverpod 3 · sqflite · Dio · shared_preferences

## Refleksi

**Temuan yang terbukti salah?**
Filter awal memakai `title.contains(query)` tanpa normalisasi, padahal klaimnya
"case-insensitive". Dibuktikan dengan test `mengabaikan huruf besar/kecil` yang gagal
(`Expected length 2, actual 0`), lalu diperbaiki dengan `trim().toLowerCase()`.

**Prompt mana yang paling membantu?**
Prompt 5 slot dengan batas eksplisit "filter di domain, maks 80 baris". Batas ini
membuat output awal langsung kecil dan tidak mencampur SQLite ke widget.

**Refactor apa yang dilakukan setelah verifikasi?**
Filter dipindahkan dari `build` widget ke use case `SearchNotes`, lalu UI hanya
membaca `visibleNotesProvider`. Hasilnya filter dapat diuji tanpa `pumpWidget`.

**Keputusan terima/tolak paling sulit?**
Menolak saran memakai `SearchBar` + `SearchController`. Secara UX terlihat modern,
tetapi menambah state controller kedua dan menyulitkan sinkronisasi tombol clear;
`TextField` dengan satu `TextEditingController` sudah memenuhi kebutuhan.

## Yang dipertahankan dari Minggu 8

Validasi judul tetap di use case `AddNote`, dependency rule tetap terjaga
(domain bebas Flutter/Dio/SQLite), dan CI tetap menjalankan analyze + format + test.
