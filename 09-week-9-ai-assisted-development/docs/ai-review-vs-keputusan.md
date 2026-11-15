# AI Review vs Keputusan Final — Minggu 8

AI berperan sebagai **reviewer awal**. Setiap temuan diperlakukan sebagai hipotesis
sampai dibuktikan dengan `grep`, test merah, atau reproduksi manual. Keputusan akhir
tetap milik penulis.

## Prompt yang dipakai

```text
Review PR Flutter ini sebagai senior Flutter dev.
Konteks: feature-first Clean Architecture (presentation -> domain <- data),
Riverpod 3, GoRouter, SQLite + Dio.
Fokus: kebenaran, arsitektur, dan test. Abaikan style.
Berikan 5 temuan teratas + level (blocker/saran)
+ alasan + usulan potongan kode perbaikan.
```

Konteks yang ditempel: struktur folder `lib/features/notes`, kontrak
`NoteRepository`, use case `GetNotes`, `note_provider.dart`, dan potongan
`pubspec.yaml` (tanpa token/secret). Tidak ada API key yang dikirim ke AI.

## Ringkasan output AI (5 temuan)

1. **Blocker** — `notesProvider` akan berputar di loading saat terjadi error karena
   Riverpod 3 melakukan retry otomatis.
2. **Blocker** — Validasi judul tidak berada di domain; `AddNote` belum ada.
3. **Saran arsitektur** — Hapus duplikasi entity `Note` dan hentikan import data
   layer dari presentation.
4. **Saran test** — Tambahkan test kegagalan repository; test sukses saja tidak cukup.
5. **Saran** — Pecah `AddNoteDialog` menjadi widget terpisah dan gunakan `Key`
   untuk field/tombol agar widget test stabil.

Output AI juga menyarankan mengganti nama `note_repository_tmpl.dart`, serta
beberapa nitpick gaya (garis kosong, urutan import) yang seharusnya diurus
formatter.

## Tabel usulan vs keputusan

| # | Usulan AI | Keputusan | Alasan teknis | Bukti |
| --- | --- | --- | --- | --- |
| 1 | Matikan retry pada `notesProvider` | **Terima** | Error harus menjadi `AsyncError`, bukan loading abadi | Sebelum: test error timeout 30 dtk (`AsyncLoading(retrying)`). Sesudah: `+1` lulus |
| 2 | Pindahkan validasi ke use case `AddNote` | **Terima** | Aturan bisnis harus dapat diuji tanpa widget; menghindari jalur tambah lain yang lolos | `test/validate_note_test.dart` 4 kasus; `grep -rn "isEmpty" lib/features/notes/domain` menemukan validasi |
| 3 | Hapus entity `Note` duplikat | **Terima** | Satu sumber kebenaran; presentation tidak boleh bergantung pada model data | `grep -rn "class Note" lib` → hanya `domain/entities/note.dart` |
| 4 | Tambahkan test error repository | **Terima** | Memastikan failure tidak berubah menjadi daftar kosong | Test `meneruskan kegagalan repository apa adanya` |
| 5 | Pecah dialog + tambahkan `Key` | **Terima** | Memudahkan widget test Minggu 12; satu widget satu tanggung jawab | `AddNoteDialog.titleFieldKey`, `saveButtonKey` |
| 6 | Validasi judul di `AddNoteDialog` (diusulkan di iterasi kedua AI) | **Tolak** | Melanggar dependency rule dan membuat aturan bisnis tidak dapat diuji tanpa widget; validasi ganda juga berisiko berbeda pesan | Validasi tetap di `AddNote`; UI hanya menampilkan `failure.message` |
| 7 | Buat use case terpisah untuk `deleteNote`, `getNoteById`, dll. | **Tolak / disederhanakan** | Operasi satu baris tanpa aturan bisnis hanya menambah boilerplate (alasan sama seperti Minggu 7) | Repository dipanggil langsung bila tidak ada aturan tambahan |
| 8 | Rapikan urutan import & garis kosong | **Abaikan** | Ditangani `dart format` dan lint; bukan temuan yang layak waktu review | `dart format --set-exit-if-changed` hijau |

## Temuan yang terbukti (dengan bukti)

### 1. Retry Riverpod 3 membuat error tidak pernah terlihat

Reproduksi pertama: `flutter test` berhenti pada test error provider dengan
`TimeoutException after 0:00:30` dan state `AsyncLoading<List<Note>>(..., retrying)`.
Setelah `retry` dimatikan:

```text
00:00 +4: notesProvider melempar FailureException saat repository gagal
```

Test juga memakai `Completer` + `container.listen` agar tidak bergantung pada
waktu tunggu tetap.

### 2. Entity ganda

```bash
$ grep -rn "class Note" lib
lib/features/notes/domain/entities/note.dart:1:class Note {
```

Sebelum perbaikan, hasilnya dua baris (`lib/data/local/note.dart` dan domain).
Setelah jalur lama dihapus, tersisa satu entity dan presentation tidak lagi
mengimpor `data/local/note.dart`.

## Temuan yang ditolak (dengan alasan tertulis)

AI menyarankan validasi di widget karena “lebih dekat ke input”. Usulan ini
ditolak: (a) domain menjadi tidak memiliki aturan yang dapat diuji, (b) setiap
entry point baru harus mengingat validasi yang sama, (c) pesan error di UI dan
domain bisa berbeda. Validasi tetap satu tempat: `AddNote`.

## Verifikasi akhir

```text
$ flutter analyze
No issues found!

$ dart format --set-exit-if-changed .
Formatted 0 files (0 changed)

$ flutter test
00:00 +8: All tests passed!
```

Keputusan akhir: **semua blocker AI diterima dan diperbaiki**, satu saran
arsitektur ditolak dengan alasan dependency rule, dan seluruh nitpick gaya
diserahkan ke formatter/CI.
