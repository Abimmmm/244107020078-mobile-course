# Minggu 14 — Deployment & Monitoring

> **Status modul:** halaman resmi Minggu 14 masih **“Coming Soon”** di index
> codelab saat pekerjaan ini dibuat. Implementasi mengacu pada deskripsi resmi
> index: deployment beta, release management, monitoring aplikasi, serta
> analisis crash dan performa setelah rilis. Codelab lama “RESTful API/Pizza”
> yang muncul di URL slug tersebut tidak dipakai karena bukan modul ini.

Minggu 14 menambahkan **monitoring lokal + alur rilis beta** ke Campus Notes.

## Fitur

- Penangkap error global (`FlutterError.onError` dan
  `PlatformDispatcher.instance.onError`).
- Penyimpanan maksimal 10 error terakhir di perangkat (SharedPreferences):
  pesan, stack, waktu, status fatal. Tanpa data pribadi.
- Halaman **Settings → Diagnostik & Monitoring**:
  versi aplikasi, channel, riwayat error, tombol simulasi error, dan hapus log.
- Info versi/channel dari `--dart-define` (`APP_VERSION`, `APP_ENV`).
- Workflow rilis beta berbasis tag `v*`: build AAB bertanda tangan bila secrets
  tersedia, upload artefak, dan GitHub Release (prerelease).

## Screenshot

| File | Isi |
| --- | --- |
| `screenshots/01-diagnostics-empty.png` | Halaman diagnostik tanpa error |
| `screenshots/02-diagnostics-errors.png` | Riwayat error fatal & non-fatal |
| `screenshots/03-settings-diagnostics.png` | Menu Diagnostik di Settings |

Screenshot dirender dari widget asli (`flutter test tool/screenshot_tool.dart`).

### Aplikasi berjalan (Chrome)

Dijalankan lewat `tool/web_demo_main.dart` (notes in-memory untuk web) dan
diambil dengan Chromium headless viewport 390×844.

| Daftar catatan | Chat | Diagnostik |
| --- | --- | --- |
| <img src="screenshots/run-01-notes.png" width="240"> | <img src="screenshots/run-04-chat.png" width="240"> | <img src="screenshots/run-06-diagnostics.png" width="240"> |

## Arsitektur monitoring

```text
FlutterError / PlatformDispatcher
        -> MonitoringService.capture()
        -> CrashLogStore (interface)
        -> PrefsCrashLogStore (SharedPreferences, maks 10)
        -> crashLogsProvider
        -> DiagnosticsPage
```

`CrashLogStore` dapat diganti implementasi Crashlytics/Sentry tanpa mengubah UI.
Saat ini **tidak ada pengiriman ke jaringan** dan tidak ada SDK monitoring
eksternal, sehingga build/test tetap dapat direproduksi tanpa kredensial.

## Deployment beta

```bash
# lokal
flutter build appbundle --release \
  --dart-define=APP_ENV=beta \
  --dart-define=APP_VERSION=1.2.0+14

# CI: push tag v* (butuh secrets signing untuk rilis nyata)
```

Alur: internal testing → closed testing → rollout 10% → 50% → 100%, dengan gate
crash-free users ≥ 99% dan tanpa lonjakan ANR. Rollback: hentikan rollout,
hotfix dari tag stabil terakhir, naikkan build number.

Detail: [`docs/deployment.md`](docs/deployment.md) dan
[`docs/release-checklist.md`](docs/release-checklist.md).

## Versioning

| Item | Nilai |
| --- | --- |
| Versi Minggu 14 | `1.2.0+14` |
| Berikutnya | `1.3.0+15` (fitur) / `1.2.1+15` (hotfix) |
| Tag | `v1.2.0` pada commit yang lolos pipeline |

## Hasil mesin

```text
$ flutter analyze --fatal-infos
No issues found!

$ flutter test
00:21 +70: All tests passed!

$ flutter build appbundle --release
✓ Built app-release.aab (49.6 MB)
```

Signing diuji dengan keystore dummy: AAB terverifikasi membawa sertifikat
X.509. File dummy dihapus dan tidak masuk Git. Detail:
[`docs/bukti-lokal.txt`](docs/bukti-lokal.txt).

## Risiko dan mitigasi

| Risiko | Mitigasi |
| --- | --- |
| Crash tidak terlihat setelah rilis | Handler global + halaman Diagnostik; produksi dapat memakai Crashlytics/Sentry via `CrashLogStore` |
| Log memuat data pribadi | Hanya pesan/stack/waktu; batas 500/2000 karakter; tanpa isi catatan atau token |
| Keystore bocor | Hanya di CI Secrets; `key.properties`/`*.jks` di-ignore; tidak ada di repo |
| Build tanpa secret dipakai untuk rilis | Workflow menandai build sebagai beta; checklist melarang unggah build debug-signed |
| Rollout memperburuk crash | Rollout bertahap 10→50→100 dengan gate metrik dan rollback |
| Monitoring hanya lokal | Dicatat sebagai batasan; integrasi backend direncanakan |

## Cara menjalankan

```bash
flutter pub get
dart format --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
flutter run
```

Buka **Settings → Diagnostik & Monitoring** untuk melihat versi, channel, dan
log error. Tombol **Simulasikan error** mencatat error contoh.

## Dokumentasi

- [`docs/deployment.md`](docs/deployment.md) — alur beta, rollout, metrik,
  triage crash, privasi.
- [`docs/release-checklist.md`](docs/release-checklist.md) — checklist sebelum/
  sesudah rilis dan rollback.
- [`docs/bukti-lokal.txt`](docs/bukti-lokal.txt) — bukti analyze, test, build,
  signing.

## Refleksi

**Mengapa deployment beta, bukan langsung 100%?**
Beta membatasi dampak bug ke sekelompok kecil pengguna, memberi data crash nyata,
dan memungkinkan rollback cepat sebelum seluruh pengguna terkena.

**Metrik apa yang menentukan lanjut/tidaknya rollout?**
Crash-free users, ANR, error API/AI, dan ulasan. Ambang awal ≥ 99% crash-free
selama 24–48 jam; bila turun, rollout dihentikan dan hotfix disiapkan.

**Bagaimana crash dianalisis?**
Lihat pesan, stack, waktu, dan status fatal di Diagnostik; reproduksi pada tag
yang sama; perbaiki akar masalah; tambah test regresi; rilis hotfix dengan build
number baru.

**Apa yang masih manual?**
Unggah ke Play Console, verifikasi signing/listing, uji perangkat, keputusan
rollout, dan analisis tren crash. Pipeline hanya mengotomatiskan build + artefak.
