# Deployment, Release, dan Monitoring — Minggu 14

> **Status modul:** halaman resmi Minggu 14 di
> `jti-polinema.github.io/flutter-codelab` masih **“Coming Soon”** saat dokumen
> ini dibuat. Implementasi ini mengacu pada deskripsi resmi index: *deployment
> beta, release management, monitoring aplikasi, analisis crash dan performa
> setelah rilis*. Tidak memakai codelab lama “RESTful API/Pizza” yang muncul di
> URL slug Minggu 14 karena itu bukan modul kurikulum ini.

## 1. Fitur yang ditambahkan

| Fitur | Implementasi |
| --- | --- |
| Penangkap error global | `FlutterError.onError` + `PlatformDispatcher.instance.onError` |
| Penyimpanan crash lokal | `PrefsCrashLogStore` (SharedPreferences), maksimal 10 entri |
| Halaman Diagnostik | Versi, channel, riwayat error, simulasi error, hapus log |
| Info versi/channel | `AppInfo` dari `--dart-define`, default `1.2.0+14` / `dev` |
| Release beta | Workflow tag `v*` membangun AAB bertanda tangan (jika secret tersedia) |

Data yang disimpan: pesan error (maks 500 karakter), stack trace (maks 2000),
waktu, dan status fatal. **Tidak ada** NIK, alamat, nomor HP, token, atau isi
catatan pengguna.

## 2. Alur deployment beta

```text
tag v* / workflow_dispatch
        |
        v
[ format + analyze + test ]
        |
        v
[ decode keystore dari secrets (jika ada) ]
        |
        v
[ flutter build appbundle --release
  --dart-define=APP_ENV=beta
  --dart-define=APP_VERSION=<pubspec> ]
        |
        v
[ upload-artifact: AAB, retensi 14 hari ]
        |
        v
[ GitHub Release (prerelease) ]
        |
        v
[ unggah AAB ke Play Console -> Internal testing -> Closed testing ]
```

Workflow: `.github/workflows/week14-release.yml`.
Build lokal: `flutter build appbundle --release --dart-define=APP_ENV=beta`.

## 3. Release management

| Tahap | Aksi | Kriteria lanjut |
| --- | --- | --- |
| Internal testing | Pasang AAB di track internal, uji alur catatan, chat, settings | Tidak ada crash fatal, login/API key berfungsi |
| Closed testing | 10–20 tester, pantau crash & feedback 48 jam | Crash-free session ≥ 99% |
| Beta rollout 10% | Rilis bertahap | Tidak ada lonjakan crash/ANR |
| Beta rollout 50% | Perluas | Metrik stabil 24–48 jam |
| 100% | Rilis penuh | Tidak ada blocker |

Rollback: hentikan rollout di Play Console, siapkan hotfix dari tag terakhir yang
stabil, naikkan build number, lalu rilis ulang. Jangan menurunkan versi.

## 4. Versioning

| Item | Nilai |
| --- | --- |
| Versi saat ini | `1.2.0+14` |
| Versi berikutnya | `1.3.0+15` (fitur baru) / `1.2.1+15` (hotfix) |
| Tag | `v1.2.0` pada commit yang lolos pipeline |
| Aturan | semver + build number naik setiap unggahan |

## 5. Monitoring setelah rilis

Metrik yang dipantau:

| Metrik | Sumber | Ambang awal |
| --- | --- | --- |
| Crash-free users | Play Console / Crashlytics | ≥ 99% |
| ANR | Play Console | < 0,5% |
| Startup time | DevTools/profile + log | wajar untuk perangkat low-end |
| Error API/AI | log lokal (beta) / backend | tidak naik setelah rilis |
| Rating & ulasan | Play Console | tinjau keluhan berulang |

Di aplikasi ini, error global disimpan lokal dan dapat dilihat di
**Settings → Diagnostik & Monitoring**. Untuk produksi, ganti
`CrashLogStore` dengan implementasi Crashlytics/Sentry; UI dan
`MonitoringService` tidak perlu berubah.

### Triage crash

1. Lihat pesan + stack + waktu di halaman Diagnostik (beta).
2. Kelompokkan berdasarkan kemunculan dan status fatal.
3. Reproduksi di build yang sama (commit/tag).
4. Perbaiki akar masalah + tambah test regresi.
5. Rilis hotfix dengan build number baru.
6. Pantau metrik 48 jam; tutup temuan bila stabil.

## 6. Privasi dan keamanan

- Log tidak memuat data pribadi; jangan menambahkan dump request/response yang
  mengandung token atau isi catatan.
- API key tetap di secure storage; tidak pernah masuk log.
- Keystore produksi hanya di GitHub Actions Secrets; `key.properties`/`*.jks`
  di-ignore.
- Build tanpa secret memakai debug signing dan **tidak boleh** diunggah ke Play.
- Batasi akses artefak dan release ke tim yang berwenang.

## 7. Yang otomatis vs manual

| Otomatis | Manual |
| --- | --- |
| Format, analyze, test | Uji instalasi di perangkat |
| Build AAB beta | Unggah ke Play Console |
| Tanda tangan jika secret ada | Verifikasi sertifikat & isi listing |
| Upload artefak + GitHub Release | Rollout 10→50→100%, keputusan rollback |
| Pencatatan error global | Analisis tren crash dan prioritas perbaikan |

## 8. Bukti

```text
flutter analyze --fatal-infos : No issues found!
flutter test                  : 70 tests passed
flutter build appbundle       : app-release.aab 49,6 MB
signing test (dummy key)      : AAB terverifikasi X.509 CN=Campus Notes Test
```

File dummy keystore dan `key.properties` sudah dihapus setelah verifikasi; tidak
ada material signing yang tersimpan di repository. Log build:
`docs/build-aab-log.txt`.
