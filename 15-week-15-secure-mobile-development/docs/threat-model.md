# Threat Model — Campus Notes

Dokumen ini menghubungkan aset nyata aplikasi dengan ancaman dan kontrol.
Ruang lingkup: aplikasi Flutter **Campus Notes** (catatan lokal, chat Gemini,
diagnostik), konfigurasi Android, dan pipeline rilis. Tidak ada backend milik
sendiri; aplikasi memakai JSONPlaceholder (publik) dan Gemini API.

## 1. Aset

| ID | Aset | Lokasi | Klasifikasi | Dampak jika bocor/berubah |
| --- | --- | --- | --- | --- |
| A1 | API key Gemini | `flutter_secure_storage` | Terbatas | Biaya/quota disalahgunakan |
| A2 | Isi catatan pengguna | SQLite lokal | Konfidensial | Privasi akademik/pribadi terbuka |
| A3 | Prompt & jawaban chat | Memori aplikasi | Konfidensial | Data yang diketik ke AI terbaca |
| A4 | Log crash lokal | SharedPreferences | Internal | Stack trace/pesan error terbaca |
| A5 | Keystore signing rilis | GitHub Secrets | Terbatas | APK/AAB palsu dapat ditandatangani |
| A6 | Integritas binary | APK/AAB | Publik | Reverse engineering/modifikasi |

## 2. Aktor dan jalur serangan

| Aktor | Kemampuan | Jalur |
| --- | --- | --- |
| Penyerang dengan akses fisik | Perangkat tidak terkunci, backup, ADB debug | Storage, backup, log |
| Penyerang jaringan | Wi-Fi publik, MITM | HTTP/TLS, DNS |
| Pengguna jahat | Input berbahaya | Form, prompt AI |
| Pihak ketiga supply chain | Paket/action berbahaya | Dependensi, CI |
| Peneliti/reverse engineer | Membongkar APK | Binary, string, simbol |

## 3. Ancaman dan kontrol

| ID | Ancaman | Aset | Kemungkinan | Dampak | Risiko awal | Kontrol |
| --- | --- | --- | --- | --- | --- | --- |
| T1 | API key tertulis di log crash | A1 | Sedang | Tinggi | **Tinggi** | Redaksi pola key sebelum disimpan + test |
| T2 | Body/header HTTP tercetak saat release | A1, A2 | Sedang | Tinggi | **Tinggi** | Logging hanya debug, body/header nonaktif + test |
| T3 | Backup Android menyalin data ke cloud | A2, A4 | Sedang | Tinggi | **Tinggi** | `allowBackup=false` + test konfigurasi |
| T4 | Cleartext HTTP disadap | A1, A2 | Rendah | Tinggi | **Sedang** | `usesCleartextTraffic=false`, network security config, base URL HTTPS |
| T5 | Binary release mudah dibongkar | A6 | Sedang | Sedang | **Sedang** | Build `--obfuscate` + simpan simbol |
| T6 | Keystore/secret masuk repo | A5 | Rendah | Tinggi | **Sedang** | `.gitignore`, CI secrets, secret scan |
| T7 | Perangkat di-root membaca SQLite | A2 | Rendah | Tinggi | **Sedang** | Sandbox OS + backup mati; enkripsi DB belum (risiko diterima) |
| T8 | MITM dengan sertifikat palsu | A1 | Rendah | Tinggi | **Sedang** | TLS + trust OS; pinning belum (risiko diterima) |
| T9 | Screenshot/clipboard layar sensitif | A1, A4 | Rendah | Rendah | **Rendah** | Field key obscure; FLAG_SECURE belum (diterima) |
| T10 | Dependensi usang/berbahaya | A5, A6 | Sedang | Sedang | **Sedang** | Lockfile, action resmi, review pembaruan |

## 4. Asumsi dan batas

- Tidak ada autentikasi pengguna/backend sendiri, sehingga otorisasi server-side
  (M3) tidak berlaku pada aplikasi ini. API key AI adalah milik pengguna.
- Data catatan tidak disinkronkan ke server; seluruh data lokal.
- Pengujian dinamis pada perangkat root tidak dilakukan (tidak ada perangkat);
  kontrol diverifikasi lewat test konfigurasi dan audit kode, bukan klaim.
- Pinning sertifikat tidak diterapkan karena endpoint pihak ketiga
  (Gemini/JSONPlaceholder) dan risiko operasional rotasi sertifikat.

## 5. Prioritas

Urutan perbaikan: **T1, T2, T3** (risiko tinggi, dapat diperbaiki di kode),
lalu **T4/T5** (konfigurasi build), lalu T6 (proses). T7–T9 dicatat sebagai
risiko sisa dengan justifikasi di `risk-register.md`.
