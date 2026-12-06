# Minggu 8 — Mid Project Review & Code Review

Project lanjutan dari **Minggu 5–7** (`week5_offline_notes` + refactor Clean Architecture).
Aplikasi diberi nama **Campus Notes** dan tetap memakai fitur yang sama seperti akhir Minggu 7;
Minggu 8 tidak menambah fitur besar, tetapi merapikan fondasi, menutup celah review, dan
membuktikan kualitas lewat mesin.

## Status paruh semester

| Aspek | Status | Bukti |
| --- | --- | --- |
| Aplikasi & UI | Siap dijalankan; UI terverifikasi | Render widget asli + 8 test; `flutter run` di perangkat/emulator |
| Struktur feature-first | Ya | `lib/features/notes/{domain,data,presentation}` |
| Dependency rule | Ya | `grep` sterilitas di `docs/review-checklist.md` |
| `flutter analyze` | Bersih | `No issues found!` |
| `dart format` | Rapi | `dart format --set-exit-if-changed .` → 0 changed |
| `flutter test` | Hijau | 8 test lulus |
| PR kecil + review | Ya (simulasi lokal) | `docs/review-checklist.md` §4 |
| CI menolak PR kotor | Ya | `.github/workflows/ci.yml` |

> Environment praktikum tidak menyediakan emulator Android maupun Visual Studio
> C++ untuk desktop, sehingga `flutter run` tidak dieksekusi di sini. UI
> diverifikasi lewat render widget asli (`tool/screenshot_tool.dart`) dan seluruh
> test otomatis; aplikasi tetap dapat dijalankan di perangkat dengan
> `flutter run`.

## Peta issue / PR

| ID | Jenis | Judul | Branch | Status |
| --- | --- | --- | --- | --- |
| #81 | issue | Pengguna bisa menyimpan catatan tanpa judul | – | closed |
| #82 | PR | `feat(notes): validasi judul kosong + test` | `feat/notes-validation` | merged ke `develop` |
| #83 | issue | Kelas `Note` ganda di data layer dan domain | – | closed oleh PR #82 |

> Catatan jujur: PR di atas disimulasikan **secara lokal** pada repository ini
> (branch → commit → merge ke `develop`). Tidak ada reviewer manusia kedua dan tidak ada
> push ke GitHub karena environment praktikum tidak memiliki akses kredensial remote.
> Alur, commit, temuan review, dan tindak lanjutnya tetap didokumentasikan lengkap.

## Fitur utama (kondisi akhir Minggu 8)

- Daftar catatan dari SQLite (`sqflite`) dengan status sinkronisasi.
- Tambah catatan dengan validasi judul di **domain use case** (bukan di widget).
- Empty state dan error state dengan tombol coba lagi.
- Daftar post dari REST API (`Dio`) dengan cache-first + mode offline.
- Navigasi bawah: Notes, Posts, Settings.

## Stack

- Flutter 3.47 / Dart 3.13
- Riverpod 3 (`FutureProvider`, `NotifierProvider`)
- `sqflite`, `shared_preferences`, `dio`

## Struktur

```text
lib/
├── app.dart
├── main.dart
├── core/                    # Failure, format tanggal
├── data/                    # Dio, SQLite, Post, cache, provider global
├── features/notes/
│   ├── domain/              # entity, repository interface, use case
│   ├── data/                # model + implementasi repository SQLite
│   └── presentation/        # provider, page, widget
└── pages/                   # Posts & Settings
```

## Cara menjalankan

```bash
flutter pub get
flutter analyze
dart format --set-exit-if-changed .
flutter test
flutter run
```

## Hasil pemeriksaan mesin

```text
$ flutter analyze
No issues found!

$ dart format --set-exit-if-changed .
Formatted 0 files (0 changed)

$ flutter test
00:00 +8: All tests passed!
```

Screenshot UI dihasilkan dari widget asli aplikasi (bukan mockup) dengan
`flutter test tool/screenshot_tool.dart`, karena environment tidak memiliki
emulator Android maupun Visual Studio untuk desktop.

## Screenshot

| File | Isi |
| --- | --- |
| `screenshots/01-notes-empty.png` | Empty state saat belum ada catatan |
| `screenshots/02-add-note-validation.png` | Validasi judul kosong di dialog |
| `screenshots/03-notes-list.png` | Daftar catatan + status sinkronisasi |

### Aplikasi berjalan (Chrome)

Dijalankan lewat `tool/web_demo_main.dart` (notes in-memory untuk web) dan
diambil dengan Chromium headless viewport 390×844.

| Daftar catatan | Tambah catatan | Settings |
| --- | --- | --- |
| <img src="screenshots/run-01-notes.png" width="240"> | <img src="screenshots/run-02-add-note.png" width="240"> | <img src="screenshots/run-05-settings.png" width="240"> |

## Dokumen

- [`docs/review-checklist.md`](docs/review-checklist.md) — audit commit, alur branch/PR,
  review sejawat, checklist kesiapan.
- [`docs/ai-review-vs-keputusan.md`](docs/ai-review-vs-keputusan.md) — prompt,
  temuan review, keputusan terima/tolak, dan bukti.

## Refleksi

**Apa beda LGTM buta dengan approve yang bertanggung jawab?**
LGTM buta hanya melihat PR “terlihat rapi”, tanpa checkout dan menjalankan test. Approve yang
bertanggung jawab berarti reviewer membuktikan klaim penulis: menjalankan `flutter analyze`,
`flutter test`, menguji manual kasus gagal, dan memeriksa dependency rule. Risiko LGTM buta
adalah bug lolos ke `develop` dan baru ketahuan saat demo/rilis.

**Kapan komentar wajib request changes?**
Saat temuan menyentuh kebenaran (null/error path), keamanan data, pelanggaran arsitektur,
atau tidak adanya bukti uji untuk perubahan perilaku. Saran gaya, penamaan, atau penyederhanaan
kecil cukup sebagai komentar biasa karena formatter/CI yang menanganinya.

**Bagian review awal yang ditolak atau disederhanakan?**
Review awal mengusulkan validasi judul di widget dan use case terpisah untuk setiap operasi CRUD.
Keduanya ditolak: validasi harus di domain agar dapat diuji tanpa widget, dan use case per CRUD
satu baris hanya menambah boilerplate. Detail ada di `docs/ai-review-vs-keputusan.md`.

**Satu perbaikan setelah review dan dampaknya?**
Menghapus dua definisi `Note` yang berbeda (data layer vs domain). Dampaknya: hanya ada satu
sumber kebenaran model, import lintas layer hilang, dan `notesProvider` memakai use case yang
sama dengan UI.
