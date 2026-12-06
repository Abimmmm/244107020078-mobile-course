# Risk Register — Minggu 15

Risiko sisa setelah hardening. Keputusan “diterima” berarti risiko diketahui,
tidak diabaikan, dan ditinjau ulang pada tanggal yang tercantum.

| ID | Risiko | Kemungkinan | Dampak | Severity | Keputusan | Justifikasi | Pemilik | Review |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R1 | SQLite catatan masih plaintext; perangkat root dapat membacanya | Rendah | Tinggi | Sedang | **Diterima sementara** | Data lokal, tidak disinkronkan, backup dimatikan; SQLCipher menambah dependensi/migrasi dan belum dibutuhkan untuk skala tugas | Tim app | Minggu 16 |
| R2 | Certificate pinning belum diterapkan | Rendah | Tinggi | Sedang | **Diterima** | Endpoint Gemini/JSONPlaceholder milik pihak ketiga; pinning tanpa rencana rotasi berisiko memutus pengguna. TLS + trust OS tetap aktif | Tim app | Sebelum rilis publik |
| R3 | Build lokal tanpa secrets memakai debug signing | Sedang | Tinggi | Tinggi | **Dikontrol proses** | Hanya untuk build beta/uji; checklist melarang unggah; signing produksi via CI Secrets | Rilis | Setiap rilis |
| R4 | Log crash di SharedPreferences | Rendah | Rendah | Rendah | **Diterima** | Isi sudah diredaksi, maks 10 entri, lokal, tanpa data pribadi | Tim app | Minggu 16 |
| R5 | Screenshot/clipboard layar sensitif tidak diblokir | Rendah | Rendah | Rendah | **Diterima** | FLAG_SECURE global mengganggu penggunaan normal; field API key obscure | UX | Minggu 16 |
| R6 | Dependensi/action belum dipindai otomatis terhadap advisory | Sedang | Sedang | Sedang | **Diterima sementara** | Lockfile + review pembaruan; audit otomatis (mis. Dependabot) direncanakan | CI | Sprint berikut |
| R7 | Tidak ada otorisasi server-side | – | – | – | **N/A** | Tidak ada backend/login; API key AI milik pengguna, notes lokal | – | – |
| R8 | Obfuscation bukan enkripsi | Sedang | Rendah | Rendah | **Diterima** | Hanya menaikkan biaya reverse engineering; kontrol utama bukan ini | Rilis | – |

## Sign-off

| Peran | Nama | Tanggal | Catatan |
| --- | --- | --- | --- |
| Penulis/reviewer | Mahasiswa | 2026-12-06 | Review mandiri, bukan audit pihak ketiga |
| Dosen/reviewer eksternal | – | – | Belum dilakukan |

**Batas:** risk register ini disusun dari review statis dan test otomatis.
Pengujian dinamis pada perangkat root, MobSF, atau audit independen belum
dilakukan; hasilnya tidak diklaim.
