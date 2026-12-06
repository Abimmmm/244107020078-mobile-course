# Minggu 15 — Secure Mobile Development

Security review dan hardening pada **Campus Notes** (lanjutan Minggu 14).
Fokus: OWASP Mobile Top 10 (2024), secure storage, manajemen secret, redaksi log,
hardening build/jaringan, serta risk register.

## Ruang lingkup

- Kode `lib/`, konfigurasi `android/`, dependensi, dan workflow rilis.
- Data: API key Gemini, catatan lokal (SQLite), prompt/jawaban chat, log crash,
  keystore rilis.
- Tidak ada backend/auth milik sendiri; API key AI diisi pengguna.

## Ringkasan hasil

| # | Hardening | Bukti |
| --- | --- | --- |
| 1 | Redaksi API key/token/password sebelum log crash disimpan | `test/redaction_test.dart`, `test/monitoring_service_test.dart`, screenshot |
| 2 | Logging HTTP hanya debug dan **tanpa** header/body | `test/api_client_test.dart` |
| 3 | `allowBackup=false`, `usesCleartextTraffic=false`, network security config | `test/security_config_test.dart` |
| 4 | Izin `INTERNET` minimum di manifest utama (release bisa akses API) | manifest + test |
| 5 | Build AAB ter-obfuscate + simbol disimpan | build lokal 46,7 MB + 3 simbol |
| 6 | Secret scan CI + `.gitignore` keystore | workflow + scan lokal |
| 7 | Secure storage API key (sudah ada sejak Minggu 10, diverifikasi ulang) | `SecureApiKeyStore` + review |

Bukti redaksi (render widget): `screenshots/01-settings-secure-key.png`,
`screenshots/02-redacted-crash-log.png` (nilai key sudah diredaksi/dihidden).

## Screenshot aplikasi berjalan

Aplikasi dijalankan di Chrome (headless Chromium via Playwright, viewport
390×844) dari build web. Catatan ditambahkan **lewat UI**, lalu tab Chat,
Settings, dan Diagnostik dibuka; screenshot diambil dari aplikasi yang benar-benar
berjalan, bukan mockup.

```bash
flutter build web --release --dart-define=WEB_DEMO=true
python -m http.server 8081 --directory build/web
# buka http://127.0.0.1:8081/ lalu ambil screenshot (Playwright)
```

| Daftar catatan | Tambah catatan |
| --- | --- |
| <img src="screenshots/run-01-notes.png" width="300" alt="Daftar catatan"> | <img src="screenshots/run-02-add-note.png" width="300" alt="Dialog tambah catatan"> |

| Chat | Settings & Diagnostik |
| --- | --- |
| <img src="screenshots/run-04-chat.png" width="300" alt="Chat"> | <img src="screenshots/run-03-settings.png" width="300" alt="Settings"> |

<img src="screenshots/run-05-diagnostics.png" width="300" alt="Diagnostik">

Catatan: build web demo memakai `InMemoryNoteRepository` karena `sqflite` tidak
tersedia di browser (hanya aktif dengan `WEB_DEMO=true`); build Android tetap
memakai SQLite. Ini bukan bukti uji perangkat fisik.

## Dokumen wajib

- [`docs/threat-model.md`](docs/threat-model.md) — 6 aset, 10 ancaman, kontrol,
  tingkat risiko awal.
- [`docs/security-review.md`](docs/security-review.md) — 10 temuan (SEC-001–010),
  bukti sebelum/sesudah, status, dan keputusan review.
- [`docs/risk-register.md`](docs/risk-register.md) — 8 risiko sisa + justifikasi
  menerima risiko.
- [`docs/bukti-hardening.txt`](docs/bukti-hardening.txt) — analyze, test, scan,
  build, simbol.

## Hasil mesin

```text
$ flutter analyze --fatal-infos
No issues found!

$ flutter test
00:17 +83: All tests passed!

$ flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
✓ Built app-release.aab (46.7 MB), 3 file simbol
```

Secret scan `lib/` + `android/app/src`: **tidak ada pola API key/private key**.

## Risiko yang masih diterima

| Risiko | Alasan |
| --- | --- |
| SQLite plaintext (R1) | Data lokal, backup mati; enkripsi SQLCipher belum diperlukan untuk skala tugas |
| Tanpa certificate pinning (R2) | Endpoint pihak ketiga; rotasi sertifikat berisiko memutus pengguna |
| Debug signing pada build lokal (R3) | Hanya untuk uji; rilis produksi wajib CI Secrets + checklist |
| Screenshot/clipboard tidak diblokir (R5) | FLAG_SECURE global mengganggu penggunaan normal |

Detail dan tanggal review ada di `docs/risk-register.md`.

## Review AI dan verifikasi

Prompt, konteks yang disamarkan, dan tabel keputusan ada di
`docs/security-review.md` §3. Dua temuan AI diterima (logging body, backup/cleartext)
karena terbukti di kode; tiga usulan ditolak dengan alasan tertulis
(SQLCipher, pinning pihak ketiga, FLAG_SECURE global). Satu false positive
(API key di SharedPreferences) dibantah dengan grep karena kode sudah memakai
secure storage.

## Cara memverifikasi

```bash
flutter pub get
dart format --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols

# demo web (in-memory notes, tanpa SQLite)
flutter run -d chrome --dart-define=WEB_DEMO=true
```

Untuk uji dinamis di perangkat sendiri (tidak dijalankan di environment ini):

```bash
adb shell run-as com.example.week5_offline_notes ls shared_prefs
adb shell run-as com.example.week5_offline_notes cat shared_prefs/FlutterSharedPreferences.xml
```

## Keterbatasan

- Tidak ada emulator/perangkat, sehingga uji `run-as`, backup, dan storage
  dinamis tidak dilakukan; tidak ada bukti yang dibuat-buat.
- Screenshot aplikasi berjalan berasal dari build web di Chrome; catatan pada
  demo web disimpan in-memory (bukan SQLite), sehingga bukan bukti uji Android.
- MobSF/audit independen belum dijalankan.
- Build release lokal memakai debug signing dan tidak siap distribusi.
- Pinning & enkripsi database diputuskan sebagai risiko sisa (terdokumentasi).

## Refleksi

**Risiko paling berdampak?**
Kebocoran API key melalui log/body HTTP: dampaknya biaya dan quota, dan jalurnya
sangat mudah terjadi tanpa sengaja. Karena itu redaksi + logging debug menjadi
prioritas pertama.

**Kontrol yang gagal/belum ada?**
Sebelum minggu ini, log crash menyimpan pesan mentah dan Android mengizinkan
backup/cleartext secara default. Keduanya diperbaiki dan dikunci dengan test.

**Hasil AI yang ditolak?**
SQLCipher untuk database dan pinning sertifikat Gemini. Keduanya menambah risiko
operasional lebih besar daripada manfaatnya pada tahap ini; dicatat sebagai
risiko sisa, bukan diabaikan.

**Risiko sisa yang diterima?**
SQLite plaintext, tanpa pinning, dan tanpa FLAG_SECURE — dengan justifikasi dan
tanggal review di risk register.
