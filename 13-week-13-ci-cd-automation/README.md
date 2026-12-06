# Minggu 13 — CI/CD & Automation

Pipeline otomatis untuk **Campus Notes**: format, analisis, test, build APK/AAB,
dan penyimpanan artefak. Workflow dibuat di root repository
(`.github/workflows/week13-ci.yml`) dan mengarah ke folder project ini.

## Pipeline

| Tahap | Perintah | Fungsi |
| --- | --- | --- |
| Dependensi | `flutter pub get` | Menyiapkan package |
| Format | `dart format --output=none --set-exit-if-changed .` | Menolak kode tidak rapi |
| Analisis | `flutter analyze --fatal-infos` | Error/warning/info = gagal |
| Test | `flutter test --coverage` | 60 test + laporan cakupan |
| Build APK | `flutter build apk --release` | Artefak uji internal |
| Build AAB | `flutter build appbundle --release` | Artefak alur Play Store |
| Upload | `actions/upload-artifact@v4` | APK + AAB, retensi 7 hari |

Event: `push` (`develop`, `main`), `pull_request`, `workflow_dispatch`.
Permission hanya `contents: read`; concurrency membatalkan run lama.

## Bukti hasil

Workflow **belum dijalankan di GitHub** karena environment ini tidak melakukan
push/kredensial remote. Semua step dijalankan lokal dengan perintah identik:

```text
flutter analyze --fatal-infos : No issues found!
flutter test --coverage       : 60 tests passed, 570/678 baris (84,07%)
flutter build apk --release   : app-release.apk 50,5 MB
flutter build appbundle      : app-release.aab 49,5 MB
```

Detail, ukuran, dan SHA-256 ada di [`docs/bukti-lokal.txt`](docs/bukti-lokal.txt).
Log mentah: [`docs/build-apk-log.txt`](docs/build-apk-log.txt) dan
[`docs/build-aab-log.txt`](docs/build-aab-log.txt).

## Versioning

- Versi saat ini: **`1.1.0+13`** (`1.1.0` = versi aplikasi, `13` = build number).
- Versi berikutnya: `1.2.0+14` untuk fitur deployment/monitoring.
- Tag rilis: `v1.1.0` pada commit yang lolos pipeline.
- Build number dinaikkan setiap unggahan; tag menghubungkan commit, log, dan artefak.

## Secret dan konfigurasi

Repository tidak menyimpan secret. Rencana signing memakai GitHub Actions
Secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`,
`ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS`). `key.properties`/keystore tidak
boleh di-commit, dan `--dart-define` tidak dianggap secret karena dapat
diekstrak dari aplikasi.

## Risiko keamanan yang masih perlu ditangani

| Risiko | Status |
| --- | --- |
| Build release masih **debug signing** (tanpa keystore produksi) | Belum siap publikasi |
| Belum ada unggah otomatis ke Play Store | Rilis masih manual |
| Belum ada uji perangkat/emulator di CI | Perlu job emulator terpisah |
| Action belum dipin ke commit SHA | Risiko supply chain |
| Artefak APK dapat diunduh dari run | Retensi 7 hari, akses repo perlu dibatasi |
| Fork PR tidak punya secrets | Sudah aman secara default, tetap review manual |

Detail lengkap: [`docs/ci-cd.md`](docs/ci-cd.md).

## Menjalankan pemeriksaan secara lokal

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release
flutter build appbundle --release
```

Artefak:

```text
build/app/outputs/flutter-apk/app-release.apk
build/app/outputs/bundle/release/app-release.aab
```

## Screenshot

- `screenshots/01-notes-optimized.png`
- `screenshots/02-chat-optimized.png`
- `screenshots/03-add-note-validation.png`

UI tidak berubah pada Minggu 13; screenshot berasal dari widget asli
(`flutter test tool/screenshot_tool.dart`).

### Aplikasi berjalan (Chrome)

Dijalankan lewat `tool/web_demo_main.dart` (notes in-memory untuk web) dan
diambil dengan Chromium headless viewport 390×844.

| Daftar catatan | Chat | Settings |
| --- | --- | --- |
| <img src="screenshots/run-01-notes.png" width="240"> | <img src="screenshots/run-04-chat.png" width="240"> | <img src="screenshots/run-05-settings.png" width="240"> |

## Refleksi

**Masalah apa yang ditemukan otomatis sebelum merge?**
Format tidak konsisten, info analyzer, dan test gagal. `--fatal-infos` membuat
info sekecil apa pun menggagalkan pipeline, sehingga kualitas tidak bergantung
pada kedisiplinan manual.

**Informasi apa yang dibutuhkan untuk menyelidiki build gagal?**
Commit SHA, nama step, log lengkap, dan artefak run terakhir. Dengan concurrency,
run lama dibatalkan agar log yang dibaca selalu dari commit terbaru.

**Bagian mana yang masih butuh persetujuan manual?**
Signing produksi, uji instalasi di perangkat, rollout beta, dan unggah ke Play
Store. Pipeline hanya membuktikan build dan test, bukan kesiapan rilis.
