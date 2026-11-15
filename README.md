# Pemrograman Mobile — Campus Notes

Repository portfolio praktikum Pemrograman Mobile. Project berlanjut dari
Minggu 5–7 (`week5_offline_notes` + refactor Clean Architecture) dan menjadi
aplikasi **Campus Notes** pada Minggu 8–12.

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

## Status

| Pemeriksaan | Hasil |
| --- | --- |
| `flutter analyze` (5 project) | No issues found |
| `dart format --set-exit-if-changed .` | 0 changed |
| `flutter test` | 8 + 17 + 27 + 33 + 60 = **145 test lulus** |
| Coverage Minggu 12 | 570/678 baris (84,07%) |
| CI | `.github/workflows/ci.yml` matrix 5 project |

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

## Struktur tiap folder Minggu 8–12

```text
<minggu>/
├── lib/            # aplikasi (kumulatif dari minggu sebelumnya)
├── test/           # unit + widget test
├── docs/           # review, AI log, performance report, test plan
├── screenshots/    # UI asli hasil render widget
├── tool/           # generator screenshot (dev tool)
├── README.md
└── integration_test/ (Minggu 12)
```

## Catatan struktur

Setiap folder Minggu 8–12 adalah **salinan project utuh** agar dapat dibuka dan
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

## Alur Git

```text
main      -> selalu rilis
develop   -> integrasi mingguan
feat/*    -> pekerjaan fitur (validasi, pencarian, AI, performa, testing)
```

Commit memakai Conventional Commits. PR Minggu 8 disimulasikan secara lokal
(branch → commit → merge ke `develop`) karena environment tidak memiliki akses
kredensial remote; detailnya ada di
`08-week-8-mid-project-review/docs/review-checklist.md`.
