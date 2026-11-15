# AI Log — Integrasi Fitur AI (Minggu 10)

Dokumen ini mencatat prompt yang dipakai untuk membangun fitur, output awal AI,
verifikasi, dan keputusan final. Tidak ada API key atau data pribadi yang
disertakan di sini.

## 1. Prompt perancangan

```text
Peran: senior Flutter dev.
Konteks: Campus Notes, feature-first Clean Architecture
(presentation -> domain <- data), Riverpod 3, Dio/SQLite sudah ada.
Tugas: tambah fitur chat AI memakai Gemini API.
Batas:
- API key tidak boleh hardcode; gunakan flutter_secure_storage.
- domain tidak boleh impor Flutter/http.
- sertakan loading, error, fallback, dan retry.
- maksimal 4 file baru untuk domain/data.
Output: struktur file, kontrak repository, contoh implementasi HTTP,
3 test case, dan daftar risiko.
```

Konteks yang ditempel: `Failure`, `AskAi` yang sudah ada, dan `pubspec.yaml`
(tanpa secret).

## 2. Prompt runtime fitur (system + user)

System prompt yang dikirim pada setiap request (konstanta
`GeminiAiRepository.systemPrompt`):

```text
Kamu asisten kampus yang ramah. Jawab dalam Bahasa Indonesia, maksimal 2 kalimat
singkat. Jangan meminta atau mengulang data pribadi pengguna.
```

User prompt: pertanyaan pengguna yang sudah di-trim. Contoh:

```text
Apa tips belajar efektif?
```

Parameter lain: `temperature: 0.4`, `maxOutputTokens: 256`. Prompt tidak
mengandung NIK, alamat, nomor HP, token, atau API key.

Output awal yang diharapkan dari API (bentuk mentah
`candidates[0].content.parts[*].text`, diparse dan digabung menjadi satu
jawaban):

```json
{
  "candidates": [
    {
      "content": {
        "parts": [
          {"text": "Gunakan teknik Pomodoro: 25 menit fokus, lalu 5 menit istirahat."}
        ]
      }
    }
  ]
}
```

Output awal **kode** dari AI untuk fitur ini diringkas pada §3.

## 3. Ringkasan output awal AI

1. `AiRepository` + `GeminiAiRepository` dengan `http.post`.
2. Endpoint `.../models/gemini-pro:generateContent?key=API_KEY`.
3. Parsing langsung `data['candidates'][0]['content']['parts'][0]['text']`.
4. API key dibaca dari `SharedPreferences`.
5. `ChatPage` dengan `FutureBuilder` dan `setState`.
6. Saran menambahkan streaming `http.StreamedResponse`.

## 4. Verifikasi (6 langkah)

| Langkah | Hasil |
| --- | --- |
| Baca tiap baris | Ditemukan 4 masalah: model usang, key di query string, key di SharedPreferences, parsing tanpa null-check |
| Cek import | Usulan awal menaruh `http` di dalam `ChatPage`; ditolak, dipindah ke data layer |
| Cek API | `flutter_secure_storage` 11.2.0 tersedia; `http` 1.6.0; `x-goog-api-key` didukung Gemini API |
| `flutter analyze` | Bersih setelah perbaikan |
| Test | 5 test `AskAi` + 5 test `ChatNotifier` |
| Uji manual | Tanpa key → pesan “API key belum diatur”; dengan fake repo → bubble muncul; error → banner retry |

### Halusinasi / keputusan yang terbukti salah

| Klaim AI | Bukti | Perbaikan |
| --- | --- | --- |
| “Model `gemini-pro` masih direkomendasikan” | Dokumentasi Gemini memakai nama model ber-versi (`gemini-2.0-flash`); nama lama dapat berubah/dipensiunkan | Model dijadikan parameter dengan default `gemini-2.0-flash` |
| “API key aman di query string” | Query string mudah tercatat di log proxy/riwayat | Key dikirim lewat header `x-goog-api-key` |
| “Simpan key di SharedPreferences cukup” | SharedPreferences tidak terenkripsi | `flutter_secure_storage` |
| “`candidates[0]` selalu ada” | Respons error/limit dapat tidak punya `candidates` | `_extractText` memeriksa tipe dan mengembalikan `null`; use case memberi fallback |
| “`setState` cukup untuk chat” | State harus bisa diuji tanpa widget dan dipakai ulang | `ChatNotifier` + `ChatState` di Riverpod |

Catatan: kegagalan parsing tidak dapat dibuktikan lewat API sungguhan tanpa key,
sehingga dibuktikan dengan test domain untuk respons kosong/error dan dengan
pemeriksaan tipe pada `_extractText`. Fallback error diuji lewat fake repository.

## 5. Tabel usulan vs keputusan

| Usulan AI | Keputusan | Alasan |
| --- | --- | --- |
| `AiRepository` di domain | **Terima** | Domain tidak bergantung pada HTTP |
| `AskAi` memvalidasi input | **Terima** | Aturan bisnis dapat diuji tanpa widget |
| Streaming response | **Tolak (ditunda)** | Menambah kompleksitas; requirement cukup jawaban akhir. Bisa menjadi pengembangan berikutnya |
| `FutureBuilder` + `setState` | **Tolak** | Sulit diuji, state tersebar; diganti `ChatNotifier` |
| Key di query string | **Tolak** | Berisiko muncul di log |
| Key di SharedPreferences | **Tolak** | Tidak terenkripsi |
| Model `gemini-pro` | **Tolak → ganti** | Nama model usang/berisiko |
| `maxOutputTokens` 2048 | **Sederhanakan → 256** | Jawaban diminta maksimal 2 kalimat; menghemat biaya |
| Retry otomatis 3x saat 429 | **Tolak** | Berisiko biaya berulang; retry manual oleh pengguna |

## 6. Implementasi final

- `lib/features/chat/domain/usecases/ask_ai.dart` — validasi + normalisasi error.
- `lib/features/chat/data/repositories/gemini_ai_repository.dart` — HTTP, header
  key, parsing aman, timeout 20 detik.
- `lib/features/chat/data/repositories/secure_api_key_store.dart` — secure storage.
- `lib/features/chat/presentation/providers/chat_provider.dart` — state, send,
  retry, reset.
- `lib/features/chat/presentation/pages/chat_page.dart` — UI + indikator + banner.
- `lib/pages/settings_page.dart` — atur/hapus key.

## 7. Verifikasi akhir

```text
$ flutter analyze
No issues found!

$ dart format --set-exit-if-changed .
Formatted 0 files (0 changed)

$ flutter test
00:00 +27: All tests passed!
```

Tidak ada API key di repository. Pencarian cepat:

```bash
$ grep -RIn "AIza" lib test docs README.md
# (tidak ada hasil)
```
