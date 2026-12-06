# Minggu 12 — Testing & Quality Assurance

Minggu 12 tidak mengubah fitur. Fokusnya menjaga perilaku yang sudah ada dengan
pengujian unit, widget, dan satu integration test, lalu mengevaluasi cakupan.

## Piramida pengujian

| Jenis | Jumlah | Cakupan |
| --- | --- | --- |
| Unit | 42 | Use case, provider, repository AI, cache, model, format |
| Widget | 18 | Notes, chat, settings, perilaku daftar |
| Integration | 1 skenario | Tambah catatan lewat UI + SQLite (perangkat) |
| **Total otomatis** | **60** | `flutter test` |

## Skenario yang diuji

| Fitur | Skenario | Jenis | File |
| --- | --- | --- | --- |
| Catatan | Judul valid disimpan & tampil | Unit + Widget | `validate_note_test.dart`, `notes_page_test.dart` |
| Catatan | Judul kosong / spasi ditolak | Unit + Widget | sama |
| Catatan | Repository gagal → error state + coba lagi | Unit + Widget | `get_notes_test.dart`, `notes_page_test.dart` |
| Catatan | Daftar kosong → empty state | Widget | `notes_page_test.dart` |
| Pencarian | Case-insensitive, trim, tanpa hasil | Unit + Widget | `search_notes_test.dart`, `notes_page_test.dart` |
| Pencarian | Debounce 300 ms | Widget | `performance_test.dart` |
| Chat | Kirim pertanyaan → jawaban | Unit + Widget | `ask_ai_test.dart`, `chat_page_test.dart` |
| Chat | Input kosong tidak mengirim | Unit + Widget | sama |
| Chat | Error API → pesan + retry | Unit + Widget | `chat_provider_test.dart`, `chat_page_test.dart` |
| Chat | Retry berhasil pada percobaan kedua | Unit + Widget | sama |
| API key | Kosong ditolak, simpan, hapus | Widget | `settings_page_test.dart` |
| Gemini | Header key, prompt, parsing, 429, JSON rusak, offline | Unit | `gemini_ai_repository_test.dart` |
| Post | Cache mengurangi HTTP; payload parsial | Unit | `performance_test.dart` |
| Daftar | Builder vs eager | Widget | `performance_test.dart` |
| Alur utama | Tambah catatan di perangkat | Integration | `integration_test/app_test.dart` |

## Hasil

```text
$ flutter analyze
No issues found!

$ dart format --set-exit-if-changed .
Formatted 0 files (0 changed)

$ flutter test
00:00 +60: All tests passed!

$ flutter test --coverage
Lines hit: 570 / 678
Coverage  : 84,07%
```

Cakupan naik dari 74,15% setelah menambahkan test parsing Gemini dan model
catatan. Angka cakupan adalah baris yang **dieksekusi**, bukan jaminan semua
perilaku diperiksa.

### Bagian dengan cakupan rendah (disengaja/diketahui)

| File | Cakupan | Alasan |
| --- | --- | --- |
| `data/local/db.dart` | 0% | Membutuhkan SQLite native; diuji lewat integration test di perangkat |
| `data/sync.dart` | 0% | Cache disk SQLite; sama seperti di atas |
| `features/notes/data/repositories/note_repository_impl.dart` | 0% | Query SQL native; diuji manual + integration test |
| `features/chat/data/repositories/secure_api_key_store.dart` | 0% | Plugin platform secure storage; diuji manual di perangkat |

## Integration test

Perintah:

```bash
flutter test integration_test/app_test.dart -d <device_id>
```

**Tidak dijalankan di environment ini** karena tidak ada emulator Android/AVD
maupun Visual Studio C++ untuk desktop, dan target web tidak mendukung
`sqflite`. Skenario dan perintahnya tetap disediakan agar dapat dijalankan di
perangkat dosen/mahasiswa.

## Cara menjalankan

```bash
flutter pub get
flutter analyze
dart format --set-exit-if-changed .
flutter test
flutter test --coverage
# di perangkat:
flutter test integration_test/app_test.dart -d <device_id>
```

## Screenshot

- `screenshots/01-notes-optimized.png` — daftar + pencarian + badge.
- `screenshots/02-chat-optimized.png` — percakapan chat.
- `screenshots/03-add-note-validation.png` — validasi judul (widget test).

### Aplikasi berjalan (Chrome)

Dijalankan lewat `tool/web_demo_main.dart` (notes in-memory untuk web) dan
diambil dengan Chromium headless viewport 390×844.

| Daftar catatan | Chat | Settings |
| --- | --- | --- |
| <img src="screenshots/run-01-notes.png" width="240"> | <img src="screenshots/run-04-chat.png" width="240"> | <img src="screenshots/run-05-settings.png" width="240"> |

## Temuan yang belum terselesaikan

1. Integration test belum dieksekusi di CI karena runner tidak menyediakan
   emulator; perlu job terpisah dengan `reactivecircus/android-emulator-runner`.
2. `NoteRepositoryImpl` dan `SecureApiKeyStore` bergantung pada plugin platform,
   sehingga belum punya unit test murni. Alternatifnya `sqflite_common_ffi` +
   fake secure storage, tetapi menambah dependensi test.
3. Belum ada golden test untuk tampilan; screenshot saat ini dihasilkan manual
   lewat `tool/screenshot_tool.dart`.
4. Cakupan 84,07%; cabang error pada beberapa widget (mis. gagal hapus API key)
   belum diuji.

## Dokumentasi

- [`docs/test-plan.md`](docs/test-plan.md) — rencana, data uji, dan pemetaan
  skenario ke test.

## Refleksi

**Bug apa yang paling mungkin terlewat tanpa test?**
Parsing respons Gemini yang rusak/kosong. Saat menulis test, `jsonDecode` pada
body non-JSON melempar `FormatException` mentah; sekarang ditangkap dan
diterjemahkan menjadi pesan fallback. Tanpa test, aplikasi bisa crash di
produksi saat provider mengubah format error.

**Bagian mana yang perlu fake dan bagaimana fake membuat konsisten?**
Repository catatan, `AiRepository`, `ApiKeyStore`, dan adapter HTTP. Fake
menghilangkan ketergantungan jaringan, API key, dan SQLite, sehingga kasus
gagal (429, offline, JSON rusak) dapat diuji berulang tanpa biaya.

**Beda nilai widget test dan integration test di aplikasi ini?**
Widget test membuktikan interaksi UI + state (dialog, empty state, retry) dalam
hitungan milidetik tanpa perangkat. Integration test membuktikan seluruh rantai
nyata termasuk `sqflite` dan `main()`, tetapi lambat dan butuh perangkat; itulah
sebabnya hanya satu alur utama yang diuji di sana.
