# Test Plan — Minggu 12

## 1. Prinsip

- Uji **perilaku yang dilihat pengguna** dan aturan bisnis, bukan detail implementasi.
- Setiap test mengikuti Arrange → Act → Assert.
- Kasus sukses selalu berpasangan dengan kasus gagal/tepi.
- Tidak memakai jeda waktu tetap untuk “menunggu”; memakai `pump`,
  `pumpAndSettle`, atau durasi yang memang ditentukan fitur (debounce 300 ms).
- Data uji kecil, eksplisit, dan tidak bergantung jaringan.

## 2. Data uji

| Data | Nilai | Dipakai di |
| --- | --- | --- |
| Judul valid | `Tugas Mobile Minggu 12` | Unit + widget catatan |
| Judul tidak valid | `''`, `'   '` | Validasi |
| Query cocok | `belanja` / `BELANJA` | Pencarian |
| Query tidak cocok | `zzz-tak-ada` | Empty state |
| Jawaban AI | `Gunakan teknik Pomodoro.` | Chat sukses |
| Error AI | `Layanan AI sibuk.` (429/offline) | Chat gagal + retry |
| API key palsu | `AIza-fake-key-untuk-test` | Settings |
| Respons Gemini | JSON `candidates[0].content.parts[*].text` | Repository AI |

Tidak ada API key, token, atau data pribadi nyata di test.

## 3. Matriks skenario

### 3.1 Catatan

| # | Skenario | Langkah | Harapan | Jenis |
| --- | --- | --- | --- | --- |
| 1 | Daftar kosong | Buka halaman | Teks “Belum ada catatan” | Widget |
| 2 | Error baca | Repository mengembalikan `LocalFailure` | Pesan gagal + tombol coba lagi | Widget |
| 3 | Judul kosong | Tambah → Simpan tanpa isi | Pesan validasi, dialog tetap terbuka | Unit + Widget |
| 4 | Judul spasi | `AddNote(title: '   ')` | `ValidationFailure`, repository tidak dipanggil | Unit |
| 5 | Judul valid | Isi judul → Simpan | Catatan muncul di daftar + snackbar | Unit + Widget |
| 6 | Trim | Judul/isi berspasi | Disimpan tanpa spasi tepi | Unit |
| 7 | Gagal simpan | Repository melempar failure | Failure diteruskan, bukan daftar kosong | Unit |

### 3.2 Pencarian

| # | Skenario | Harapan | Jenis |
| --- | --- | --- | --- |
| 1 | Query kosong | Semua catatan | Unit |
| 2 | Huruf besar/kecil | Tetap cocok | Unit |
| 3 | Spasi tepi | Diabaikan | Unit |
| 4 | Tidak cocok | Daftar kosong | Unit |
| 5 | Hanya judul | Isi catatan tidak dicocokkan | Unit |
| 6 | Empty state | “Catatan tidak ditemukan” | Widget |
| 7 | Debounce | 7 ketikan cepat = 1 eksekusi filter | Widget |
| 8 | Provider | Filter mengikuti query + clear | Unit |

### 3.3 Chat AI

| # | Skenario | Harapan | Jenis |
| --- | --- | --- | --- |
| 1 | Empty state | Saran pertanyaan tampil | Widget |
| 2 | Kirim sukses | Pesan user + jawaban asisten | Unit + Widget |
| 3 | Input kosong | Tombol nonaktif, tidak ada request | Unit + Widget |
| 4 | Error 429/offline | Pesan error + banner retry | Unit + Widget |
| 5 | Retry | Error dihapus, pertanyaan diulang, sukses | Unit + Widget |
| 6 | Reset | Percakapan kosong | Unit |
| 7 | Parsing Gemini | Header key, prompt, multi-part, tanpa candidate, JSON rusak | Unit |
| 8 | API key belum ada | Pesan arahkan ke Settings | Unit (AskAi) |

### 3.4 Settings & data

| # | Skenario | Harapan | Jenis |
| --- | --- | --- | --- |
| 1 | Status awal | “Belum diatur” | Widget |
| 2 | Key kosong | Ditolak | Widget |
| 3 | Simpan key | Tersimpan + status berubah | Widget |
| 4 | Hapus key | Kembali “Belum diatur” | Widget |
| 5 | Cache post | 2 fetch = 1 request; force refresh = 2 | Unit |
| 6 | JSON post parsial | Field hilang memakai default | Unit |
| 7 | Model catatan | Round-trip map/entity | Unit |

### 3.5 Integration

| # | Skenario | Langkah | Harapan |
| --- | --- | --- | --- |
| 1 | Tambah catatan | Buka app → FAB → isi judul → simpan | Catatan tampil, tersimpan di SQLite |

Perintah:

```bash
flutter test integration_test/app_test.dart -d <device_id>
```

Status: **belum dijalankan** di environment ini (tanpa AVD/Visual Studio;
web tidak mendukung `sqflite`). Bukan diklaim lulus.

## 4. Hasil eksekusi

```text
flutter analyze              : No issues found!
dart format --set-exit-if-changed : 0 changed
flutter test                 : 60 tests passed
flutter test --coverage      : 570/678 lines (84,07%)
```

## 5. Catatan cakupan

Cakupan rendah pada `note_repository_impl.dart`, `db.dart`, `sync.dart`, dan
`secure_api_key_store.dart` karena membutuhkan SQLite/secure storage native.
Rencana perbaikan: `sqflite_common_ffi` untuk unit test database dan fake
`FlutterSecureStorage`, atau menjalankan integration test di CI dengan emulator.

## 6. Bug yang ditemukan saat menulis test

**JSON Gemini rusak membuat aplikasi melempar `FormatException`.**
Test `menangani JSON rusak tanpa crash` gagal karena `jsonDecode` tidak berada
dalam `try`. Perbaikan: tangkap `FormatException` di `_extractText`, kembalikan
`null`, lalu `AskAi` memberi pesan fallback. Test yang sama menjadi hijau.

## 7. Kriteria selesai

- [x] Minimal 3 skenario (sukses, tidak valid, gagal) untuk fitur utama.
- [x] Unit test untuk validasi/pencarian/chat.
- [x] Fake repository + fake HTTP adapter (tanpa jaringan).
- [x] Widget test untuk empty state, validasi, pencarian, chat, settings.
- [x] Integration test ditulis + perintah disertakan (belum dijalankan).
- [x] `flutter analyze`, `dart format`, `flutter test` hijau.
- [x] Cakupan dicatat dan celahnya dijelaskan.
