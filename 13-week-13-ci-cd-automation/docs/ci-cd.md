# CI/CD — Minggu 13

## 1. Alur pipeline

```text
commit / pull request
        |
        v
[ checkout ] -> [ Flutter stable ] -> [ pub get ]
        |
        v
[ dart format check ] -> [ flutter analyze --fatal-infos ] -> [ flutter test --coverage ]
        |
        v
[ flutter build apk --release ] -> [ flutter build appbundle --release ]
        |
        v
[ upload-artifact: APK + AAB, retensi 7 hari ]
```

Workflow: `.github/workflows/week13-ci.yml` (root repository).
Project: `13-week-13-ci-cd-automation/`.

## 2. Event, permission, dan concurrency

| Pengaturan | Nilai | Alasan |
| --- | --- | --- |
| `push` | `develop`, `main` | Memeriksa branch integrasi dan rilis |
| `pull_request` | semua | Menolak PR kotor sebelum dibaca manusia |
| `workflow_dispatch` | aktif | Menjalankan ulang tanpa commit |
| `permissions` | `contents: read` | CI hanya membaca source; tidak perlu tulis |
| `concurrency` | group per workflow+ref, `cancel-in-progress` | Commit baru membatalkan run lama agar antrean tidak menumpuk |

Pull request dari fork **tidak** mendapat GitHub Secrets. Workflow ini tidak
memakai secret sama sekali; build memakai debug signing.

## 3. Step dan kriteria lulus

| Step | Perintah | Gagal bila |
| --- | --- | --- |
| Dependensi | `flutter pub get` | `pubspec` tidak konsisten |
| Format | `dart format --output=none --set-exit-if-changed .` | Ada file tidak terformat |
| Analisis | `flutter analyze --fatal-infos` | Ada error/warning/info |
| Test | `flutter test --coverage` | Ada test gagal |
| Build APK | `flutter build apk --release` | Gradle/kompilasi gagal |
| Build AAB | `flutter build appbundle --release` | Gradle/kompilasi gagal |
| Artefak | `actions/upload-artifact@v4` | File tidak ditemukan |
| Retensi | 7 hari | – |

`if-no-files-found: error` mencegah pipeline “hijau” tanpa artefak.

## 4. Versioning

| Item | Nilai |
| --- | --- |
| Versi Minggu 13 | `1.1.0+13` (semver + build number) |
| Versi berikutnya | `1.2.0+14` (fitur deployment/monitoring) |
| Tag yang disarankan | `v1.1.0` pada commit yang lolos pipeline |
| Aturan | major = breaking, minor = fitur, patch = perbaikan; build number naik setiap unggahan |

Tag menghubungkan source, log pipeline, dan artefak. Jangan menandai commit yang
belum lolos pemeriksaan.

## 5. Secret dan konfigurasi

Tidak ada secret di repository. Untuk rilis bertanda tangan nanti, gunakan
GitHub Actions Secrets:

| Nama secret (rencana) | Isi |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | keystore produksi yang di-encode base64 |
| `ANDROID_STORE_PASSWORD` | password keystore |
| `ANDROID_KEY_PASSWORD` | password key |
| `ANDROID_KEY_ALIAS` | alias key |

Aturan:

- Jangan commit `key.properties`, `*.jks`, atau `*.keystore`.
- Jangan mencetak secret ke log.
- Jangan memberi workflow PR akses ke keystore produksi.
- `--dart-define` **bukan** secret: nilainya dapat diekstrak dari aplikasi.
- URL API/nama environment boleh menjadi konfigurasi publik; credential tidak.

## 6. Investigasi kegagalan

Informasi yang tersedia di halaman Actions:

1. Commit SHA dan branch/PR pemicu.
2. Step yang gagal beserta log lengkap.
3. Artefak dari run yang sukses (APK/AAB) + retensi.
4. Durasi tiap step untuk mendeteksi perlambatan.

Langkah penyelidikan: reproduksi perintah yang gagal secara lokal dengan commit
yang sama, baca error pertama (bukan error turunan), perbaiki, jalankan ulang
`dart format`/`analyze`/`test` sebelum push.

## 7. Yang masih manual

- **Signing produksi**: belum ada keystore; build memakai debug signing.
- **Unggah ke Play Store**: workflow hanya menyimpan artefak, tidak mengunggah.
- **Uji perangkat**: build sukses ≠ lolos uji instalasi, izin, dan FCM.
- **Persetujuan rilis**: rollout beta/closed testing tetap butuh keputusan manusia.
- **Rotasi secret** dan audit akses repository.

## 8. Risiko keamanan yang tersisa

| Risiko | Dampak | Mitigasi saat ini / berikutnya |
| --- | --- | --- |
| Debug signing pada build “release” | Tidak bisa dipublikasikan; identitas aplikasi salah | Tambahkan keystore produksi via secrets |
| Keystore bocor | APK/AAB palsu dapat ditandatangani | Simpan hanya di secrets, batasi akses, rotasi |
| Secret tercetak di log | Kredensial bocor | Tidak ada secret sekarang; review log sebelum rilis |
| Dependency/action tidak dipin | Supply-chain attack | Action resmi `@v4`/`@v2`; pertimbangkan pin ke commit SHA |
| Artefak publik di run | APK internal dapat diunduh | Retensi 7 hari; batasi akses repo bila perlu |
| Fork PR menjalankan kode | Penyalahgunaan runner | Permission read-only, tanpa secret, review manual |

## 9. Bukti lokal

Karena repo tidak di-push dari environment ini, workflow tidak dieksekusi di
GitHub. Semua step dijalankan lokal dengan perintah identik:
`docs/bukti-lokal.txt` + log mentah `build-apk-log.txt`, `build-aab-log.txt`.
Hasil: analyze bersih, 60 test lulus, APK 50,5 MB, AAB 49,5 MB.
