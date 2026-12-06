# Pemrograman Mobile — Campus Notes

Repository portfolio praktikum Pemrograman Mobile. Project berlanjut dari
Minggu 5–7 (`week5_offline_notes` + refactor Clean Architecture) dan menjadi
aplikasi **Campus Notes** pada Minggu 8–15.

## Tampilan aplikasi berjalan

Diambil dari aplikasi yang benar-benar berjalan di Chrome (viewport 390×844):

| Notes | Chat | Diagnostik |
| --- | --- | --- |
| <img src="15-week-15-secure-mobile-development/screenshots/run-01-notes.png" width="220" alt="Daftar catatan"> | <img src="15-week-15-secure-mobile-development/screenshots/run-04-chat.png" width="220" alt="Chat"> | <img src="15-week-15-secure-mobile-development/screenshots/run-05-diagnostics.png" width="220" alt="Diagnostik"> |

Detail dan screenshot lain: [README Minggu 15](15-week-15-secure-mobile-development/README.md#screenshot-aplikasi-berjalan).

## Peta minggu

| Minggu | Folder | Fokus | Test |
| --- | --- | --- | --- |
| 1–5 | `01-…` s/d `05-week-5-local-storage-offline-first/` | Dasar Flutter, UI, navigasi, REST, local storage | sesuai folder |
| 6 | `week6_campus_notify/` | Auth, security, FCM | `auth_push_test.dart` |
| 7 | `07-week-7-clean-architecture/` | Clean Architecture feature-first | 2 test |
| 8 | [`08-week-8-mid-project-review/`](08-week-8-mid-project-review/README.md) | Review kode, Git Flow, CI, mid review | 8 |
| 9 | [`09-week-9-ai-assisted-development/`](09-week-9-ai-assisted-development/README.md) | AI-assisted development + pencarian catatan | 17 |
| 10 | [`10-week-10-ai-feature-integration/`](10-week-10-ai-feature-integration/README.md) | Integrasi Gemini chat, secure key, fallback | 27 |
| 11 | [`11-week-11-performance-optimization/`](11-week-11-performance-optimization/README.md) | Debounce, builder, select, RepaintBoundary, cache | 33 |
| 12 | [`12-week-12-testing-quality-assurance/`](12-week-12-testing-quality-assurance/README.md) | Unit, widget, integration test, coverage 84,07% | 60 |
| 13 | [`13-week-13-ci-cd-automation/`](13-week-13-ci-cd-automation/README.md) | CI/CD, build APK/AAB, artefak, secrets | 60 |
| 14 | [`14-week-14-deployment-monitoring/`](14-week-14-deployment-monitoring/README.md) | Beta release, monitoring, crash log, diagnostik | 70 |
| 15 | [`15-week-15-secure-mobile-development/`](15-week-15-secure-mobile-development/README.md) | Threat model, redaksi log, hardening Android, obfuscation | 83 |
| 16 | – | Final Project Expo — **Coming Soon** (belum dikerjakan) | – |

## Status

| Pemeriksaan | Hasil |
| --- | --- |
| `flutter analyze --fatal-infos` (8 project) | No issues found |
| `dart format --set-exit-if-changed .` | 0 changed |
| `flutter test` | 8 + 17 + 27 + 33 + 60 + 60 + 70 + 83 = **358 test lulus** |
| Coverage Minggu 12 | 570/678 baris (84,07%) |
| Build Minggu 13 | APK 50,5 MB, AAB 49,5 MB |
| Build Minggu 14 | AAB 49,6 MB, signing diuji dengan keystore dummy |
| Build Minggu 15 | AAB ter-obfuscate 46,7 MB + 3 file simbol |
| CI | matrix 8 project + workflow rilis/keamanan Minggu 13–15 |

## Stack

Flutter 3.47 · Dart 3.13 · Riverpod 3 · sqflite · Dio · http ·
flutter_secure_storage · Gemini API

## Cara menjalankan salah satu project

```bash
cd 12-week-12-testing-quality-assurance
flutter pub get
flutter analyze
flutter test
flutter run
```

Fitur AI membutuhkan API key Gemini yang diatur dari tab **Settings**.
Test tidak membutuhkan API key karena memakai fake repository.

## CI/CD dan rilis

- `.github/workflows/ci.yml` — matrix 7 project: pub get, analyze, format, test.
- `.github/workflows/week13-ci.yml` — build APK + AAB, upload artefak (retensi 7 hari).
- `.github/workflows/week14-release.yml` — tag `v*`: test, build AAB beta
  bertanda tangan bila secrets tersedia, upload artefak, GitHub Release.
- `.github/workflows/week15-security-build.yml` — build AAB ter-obfuscate +
  simbol, secret scan, artefak retensi 14/30 hari.
- Keystore/secret tidak pernah masuk repository; build tanpa secret memakai
  debug signing dan tidak siap dirilis.

Artefak lokal Minggu 13: APK 50,5 MB + AAB 49,5 MB. Minggu 14: AAB 49,6 MB
dengan signing dummy yang sudah dihapus setelah verifikasi. Minggu 15: AAB
ter-obfuscate 46,7 MB + 3 file simbol.

## Struktur tiap folder Minggu 8–15

```text
<minggu>/
├── lib/            # aplikasi (kumulatif dari minggu sebelumnya)
├── test/           # unit + widget test
├── docs/           # review, AI log, performance, test plan, CI/CD, deployment,
│                   # threat model, security review, risk register
├── screenshots/    # UI asli hasil render widget
├── tool/           # generator screenshot (dev tool)
├── README.md
└── integration_test/ (Minggu 12)
```

## Catatan struktur

Setiap folder Minggu 8–15 adalah **salinan project utuh** agar dapat dibuka dan
dijalankan mandiri. Konsekuensinya diff Git antar minggu besar (scaffolding
platform ikut tersalin), sedangkan perubahan logis tiap minggu jauh lebih kecil.
Yang dijaga adalah satu tujuan per commit, pesan konvensional, dan dokumentasi
di setiap folder.

## Catatan lingkungan

Tidak tersedia emulator Android maupun Visual Studio C++ di mesin praktikum,
sehingga screenshot dihasilkan dari render widget asli
(`flutter test tool/screenshot_tool.dart`) dan integration test Minggu 12
disertakan beserta perintahnya tanpa diklaim sudah dijalankan. Profiling
DevTools diganti metrik test yang deterministik pada Minggu 11 (dijelaskan di
`docs/performance-report.md`).

Build Android Minggu 13–15 dijalankan lokal dan berhasil. Workflow GitHub
Actions tidak dieksekusi dari remote karena environment tidak melakukan push;
bukti lokal dan perintahnya disertakan di tiap README. **Modul resmi Minggu 16
masih “Coming Soon”**, jadi belum dikerjakan sampai materinya terbit (sesuai
arahan). Minggu 14 juga masih berstatus Coming Soon di situs; implementasinya
mengikuti deskripsi index dan dicatat di README Minggu 14.

## Alur Git

```text
main      -> selalu rilis
develop   -> integrasi mingguan
feat/*    -> pekerjaan fitur (validasi, pencarian, AI, performa, testing,
             CI/CD, deployment/monitoring, security hardening)
```

Commit memakai Conventional Commits. PR Minggu 8 disimulasikan secara lokal
(branch → commit → merge ke `develop`) karena environment tidak memiliki akses
kredensial remote; detailnya ada di
`08-week-8-mid-project-review/docs/review-checklist.md`.
