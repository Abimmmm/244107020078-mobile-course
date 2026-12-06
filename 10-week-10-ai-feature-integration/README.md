# Minggu 10 — Integrasi Fitur AI

Minggu 10 menambahkan satu fitur AI ke **Campus Notes**: asisten chat yang memanggil
Google Gemini API. Fokusnya bukan sekadar “bisa jawab”, tetapi keamanan kunci,
penanganan error, fallback, dan pemisahan layer.

## Fitur

- Halaman **Chat** dengan bubble percakapan, indikator “Asisten sedang mengetik…”,
  dan tombol kirim.
- System prompt membatasi persona: Bahasa Indonesia, maksimal 2 kalimat,
  tidak meminta data pribadi.
- **API key disimpan di `flutter_secure_storage`**, tidak ditulis di source code.
- Fallback ramah saat API error/limit: pesan error + tombol **Coba lagi**.
- Pengaturan API key di tab **Settings** (atur/hapus, status tersimpan).
- Tiga saran pertanyaan di empty state.
- Reset percakapan dari AppBar.

## Screenshot

| File | Isi |
| --- | --- |
| `screenshots/01-chat-empty.png` | Empty state + saran pertanyaan + peringatan privasi |
| `screenshots/02-chat-conversation.png` | Percakapan user dan jawaban asisten |
| `screenshots/03-chat-error.png` | Fallback saat API key belum diatur + tombol coba lagi |
| `screenshots/04-settings-ai.png` | Status API key di secure storage |

Screenshot dirender dari widget asli (`flutter test tool/screenshot_tool.dart`),
tanpa emulator dan tanpa memanggil API sungguhan.

### Aplikasi berjalan (Chrome)

Dijalankan lewat `tool/web_demo_main.dart` (notes in-memory untuk web) dan
diambil dengan Chromium headless viewport 390×844.

| Daftar catatan | Chat | Settings |
| --- | --- | --- |
| <img src="screenshots/run-01-notes.png" width="240"> | <img src="screenshots/run-04-chat.png" width="240"> | <img src="screenshots/run-05-settings.png" width="240"> |

## Arsitektur

```text
ChatPage (UI)
  -> chatProvider (ChatNotifier: state percakapan)
  -> AskAi (domain: validasi + normalisasi error)
  -> AiRepository (kontrak domain)
  -> GeminiAiRepository (data: HTTP + parsing JSON)
  -> SecureApiKeyStore (data: flutter_secure_storage)
```

Domain tidak mengimpor Flutter, HTTP, maupun secure storage.

## Prompt design

```text
System prompt:
"Kamu asisten kampus yang ramah. Jawab dalam Bahasa Indonesia,
 maksimal 2 kalimat singkat. Jangan meminta atau mengulang data
 pribadi pengguna."

User prompt: pertanyaan pengguna (sudah di-trim, maksimal 4 baris input)

Batas:
- temperature 0.4, maxOutputTokens 256 (kontrol biaya + jawaban singkat)
- API key dikirim lewat header x-goog-api-key, bukan query string
```

## Tabel risiko dan mitigasi

| Risiko | Dampak | Mitigasi |
| --- | --- | --- |
| Data pribadi bocor ke AI | Privasi pengguna | Peringatan di empty state; system prompt melarang meminta data pribadi; tidak ada pengiriman profil/NIK otomatis |
| API key dicuri | Penyalahgunaan biaya | Disimpan di secure storage, bukan source code/SharedPreferences; input obscure; key tidak masuk log/URL |
| Biaya melonjak | Tagihan provider | `maxOutputTokens: 256`, jawaban singkat, satu request per kirim; tidak ada auto-retry berulang |
| API down / rate limit (429) | Fitur tidak tersedia | Pesan error ramah + tombol **Coba lagi**; percakapan sebelumnya tetap tampil |
| Respons tidak relevan | Jawaban menyesatkan | System prompt + temperature rendah; pengguna dapat menghapus percakapan; tidak ada klaim otomatis sebagai kebenaran final |
| Timeout jaringan | UI menggantung | Timeout 20 detik, lalu fallback error |
| Kunci tidak sengaja terkirim ke AI saat prompting | Kebocoran | Dokumentasi dan prompt memakai placeholder; tidak ada secret di `docs/ai-log.md` |

## Hasil mesin

```text
$ flutter analyze
No issues found!

$ dart format --set-exit-if-changed .
Formatted 0 files (0 changed)

$ flutter test
00:00 +27: All tests passed!
```

Test memakai `FakeAiRepository`, sehingga **tidak butuh API key** dan tidak
memanggil jaringan. Kasus yang diuji: input kosong, trim, sukses, error API,
error tak dikenal, retry, reset, dan validasi domain.

## Cara menjalankan

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Mengaktifkan fitur AI di perangkat:

1. Buat API key di Google AI Studio (`https://aistudio.google.com/apikey`).
2. Buka tab **Settings** → **API Key Gemini** → **Atur**.
3. Tempel key, simpan. Status berubah menjadi “Tersimpan di secure storage”.
4. Buka tab **Chat**, kirim pertanyaan.

Model default `gemini-2.0-flash` dapat diganti lewat parameter `model` pada
`GeminiAiRepository` bila provider merilis versi baru.

## Dokumentasi

- [`docs/ai-log.md`](docs/ai-log.md) — prompt, output awal, temuan,
  verifikasi, dan tabel terima/tolak.

## Refleksi

**Fitur AI yang dipilih dan alasannya?**
Chat asisten, karena paling relevan dengan kebutuhan mahasiswa (tanya materi,
susun jadwal) dan melatih seluruh rantai integrasi: UI streaming-like, state,
HTTP, parsing, keamanan kunci, dan fallback.

**Bagaimana privasi dilindungi?**
Key hanya di secure storage; tidak ada pengiriman data profil otomatis; UI
memperingatkan agar tidak mengirim NIK/alamat/nomor HP; system prompt melarang
meminta data pribadi; API key dikirim lewat header dan tidak dicatat di log.

**Fallback saat AI error?**
Bubble error yang jelas + banner “Coba lagi” yang mengulang pertanyaan terakhir
tanpa menduplikasi pesan user. Bila key belum diatur, aplikasi mengarahkan ke
Settings, bukan crash.

**Pelajaran UX fitur AI di mobile?**
Pengguna butuh umpan balik segera (indikator mengetik), jawaban pendek, dan
tombol retry yang jelas. Error jaringan harus diperlakukan sebagai keadaan
normal, bukan bug yang membingungkan.
