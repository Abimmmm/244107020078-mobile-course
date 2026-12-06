# Security Review — Minggu 15

Ruang lingkup: kode `lib/`, konfigurasi `android/`, workflow build, dan
dependensi. Metode: review statis, grep pola sensitif, test otomatis, dan build
release ter-obfuscate. Uji dinamis pada perangkat root tidak dilakukan (tidak
ada perangkat) dan tidak diklaim.

## 1. Ringkasan temuan

| ID | Kategori OWASP | Temuan | Severity | Status |
| --- | --- | --- | --- | --- |
| SEC-001 | M9/M1 | Pesan & stack error disimpan mentah; API key pada pesan dapat ikut tersimpan | Tinggi | **Diperbaiki** |
| SEC-002 | M1/M6 | `LogInterceptor` mencetak `requestBody` dan aktif juga di release | Tinggi | **Diperbaiki** |
| SEC-003 | M8/M6 | `allowBackup` default aktif dan cleartext traffic diizinkan | Tinggi | **Diperbaiki** |
| SEC-004 | M8 | Manifest utama tidak memuat izin INTERNET; build release tidak dapat mengakses API | Sedang | **Diperbaiki** (izin minimum) |
| SEC-005 | M7 | Build release belum di-obfuscate | Sedang | **Diperbaiki** di workflow |
| SEC-006 | M1/M2 | Risiko secret di repo/pipeline | Sedang | **Dikontrol** (scan + secrets) |
| SEC-007 | M3 | Tidak ada otorisasi server-side | – | **N/A** (tidak ada backend/auth) |
| SEC-008 | M5 | Certificate pinning belum diterapkan | Sedang | **Diterima** (risiko sisa) |
| SEC-009 | M9 | SQLite catatan masih plaintext | Sedang | **Diterima sementara** |
| SEC-010 | M6/M8 | Layar sensitif belum memakai FLAG_SECURE | Rendah | **Diterima** |

## 2. Detail perbaikan

### SEC-001 — Redaksi log crash

**Sebelum:** `CrashLog.fromError` memakai `error.toString()` dan stack mentah.
Pesan error HTTP/klien dapat memuat token/API key.

**Sesudah:** `lib/core/security/redaction.dart` menyamarkan:
- Google API key `AIza...` → `[REDACTED_API_KEY]`
- `Bearer <token>` → `Bearer [REDACTED_TOKEN]`
- `token=`, `password=`, `secret:`, `api-key:` → `[REDACTED]`

`CrashLog.fromError` meredaksi pesan **dan** stack sebelum dipotong/disimpan.

**Bukti:** `test/redaction_test.dart` (5 test), `test/monitoring_service_test.dart`
("API key disamarkan sebelum disimpan"), screenshot
`screenshots/02-redacted-crash-log.png` yang menampilkan
`[REDACTED_API_KEY]`.

### SEC-002 — Logging HTTP

**Sebelum:**

```dart
dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: false));
```

**Sesudah:** `createDio({bool enableLogging = kDebugMode})`; interceptor hanya
ditambahkan saat debug, dengan `requestHeader`, `requestBody`, `responseHeader`,
dan `responseBody` semuanya `false`.

**Bukti:** `test/api_client_test.dart` (2 test) memastikan tidak ada interceptor
saat logging nonaktif dan tidak ada body/header saat aktif.

### SEC-003 — Hardening Android

**Sebelum:** manifest tanpa `allowBackup`, tanpa `usesCleartextTraffic`, tanpa
network security config.

**Sesudah** (`android/app/src/main/AndroidManifest.xml`):

```xml
<uses-permission android:name="android.permission.INTERNET" />
<application
    android:allowBackup="false"
    android:usesCleartextTraffic="false"
    android:networkSecurityConfig="@xml/network_security_config">
```

`res/xml/network_security_config.xml` menolak cleartext dan hanya memercayai
CA sistem. `android:debuggable` tidak diaktifkan.

**Bukti:** `test/security_config_test.dart` membaca manifest/XML dan gagal bila
atribut hilang, cleartext diizinkan, atau `debuggable=true` muncul.

### SEC-004 — Izin INTERNET

Manifest utama sebelumnya tidak memuat `INTERNET` (hanya manifest debug/profile).
Build release tidak dapat memanggil API. Ditambahkan satu izin minimum; tidak ada
izin lain yang diminta.

### SEC-005 — Obfuscation rilis

Workflow `.github/workflows/week15-security-build.yml` membangun AAB dengan
`--obfuscate --split-debug-info=build/symbols` dan mengunggah simbol (retensi 30
hari). Build lokal berhasil: AAB **46,7 MB**, tiga file simbol
(arm 2,3 MB; arm64 2,7 MB; x64 2,7 MB). Obfuscation bukan enkripsi dan bukan
pengganti kontrol lain.

### SEC-006 — Secret hygiene

- `.gitignore` mengecualikan `key.properties`, `*.jks`, `*.keystore`.
- Signing produksi hanya via GitHub Secrets (lihat `docs/deployment.md`).
- Workflow menjalankan secret scan pola `AIza...`/private key; lokal:
  **tidak ada pola ditemukan di `lib/` dan `android/app/src`**.
- `test/security_config_test.dart` juga memindai seluruh `lib/*.dart`.

## 3. AI review dan keputusan

Prompt yang dipakai (kode disamarkan, tanpa token):

```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: Flutter, Riverpod, Dio, flutter_secure_storage, SQLite lokal.
Tugas: petakan potongan kode ke OWASP Mobile Top 10 (2024).
Untuk tiap temuan: kategori, alasan, dampak, bukti yang perlu diperiksa,
langkah verifikasi. Tandai ketidakpastian.
```

| Usulan AI | Kategori | Keputusan | Alasan |
| --- | --- | --- | --- |
| Logging request body aktif di release | M1/M6 | **Diterima** | Terbukti dari kode `requestBody: true`; diperbaiki + test |
| `allowBackup`/cleartext default | M8 | **Diterima** | Terbukti di manifest; diperbaiki + test konfigurasi |
| Enkripsi SQLite dengan SQLCipher | M9 | **Ditolak sementara** | Menambah dependensi/kompleksitas; data lokal + backup mati; dicatat risiko R1 |
| Certificate pinning untuk Gemini | M5 | **Ditolak** | Endpoint pihak ketiga, rotasi sertifikat berisiko memutus semua pengguna; TLS + trust OS |
| Aktifkan FLAG_SECURE global | M6 | **Ditolak** | Mengganggu penggunaan screenshot normal; tidak ada layar kredensial persisten |
| Validasi API key diawali `AIza` | M1 | **Ditolak** | Format provider dapat berubah; validasi format bukan kontrol keamanan |

Dua temuan AI terbukti benar dan diperbaiki. Satu kategori false positive:
AI menuduh API key tersimpan di SharedPreferences — kode sudah memakai
`flutter_secure_storage` sejak Minggu 10; dibuktikan dengan grep dan provider.

## 4. Verifikasi

```text
flutter analyze --fatal-infos          : No issues found!
flutter test                           : 83 tests passed
flutter build appbundle --obfuscate    : 46,7 MB + 3 file simbol
secret scan (lib + android/app/src)    : tidak ada pola secret
```

## 5. Catatan bukti

Screenshot dan dokumen tidak memuat token/API key nyata. Nilai `AIza...` pada
screenshot adalah contoh yang sudah diREDAKSI oleh aplikasi.
