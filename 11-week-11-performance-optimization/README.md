# Minggu 11 — Optimasi Performa

Minggu 11 tidak menambah fitur baru. Fokusnya mengukur, memperbaiki, lalu
membuktikan bahwa perbaikan benar-benar bekerja pada project Minggu 10.

## Ringkasan optimasi

| # | Teknik | Perubahan kode | Bukti |
| --- | --- | --- | --- |
| 1 | Debounce pencarian 300 ms | `note_page.dart` memakai `Timer` sebelum `setQuery` | 7 ketikan cepat: 7 → 1 eksekusi filter |
| 2 | Ekstrak widget pencarian | `NoteSearchBar` dipisah dari halaman | Ketikan hanya membangun ulang search bar, bukan seluruh daftar |
| 3 | `ListView.builder` | Daftar catatan & chat memakai builder | 1000 item: 1000 instance → 22 instance |
| 4 | Riverpod `select` | Badge jumlah hasil memakai `visibleNotesProvider.select` | Rebuild badge hanya saat jumlah berubah |
| 5 | `RepaintBoundary` per item | `NoteTile` dan `MessageBubble` dibungkus | Perubahan satu item tidak memicu repaint tetangga |
| 6 | Cache repository | `PostRepository` menyimpan hasil di memori + `clearCache()` saat refresh | 2 fetch berurutan: 2 request → 1 request |
| 7 | Audit `const` & widget kecil | Widget statis memakai `const`; item dipisah per class | Menurunkan biaya rebuild (dicek analyzer + review) |

## Baseline vs sesudah

Baseline diukur dengan mereproduksi pola kode Minggu 10 di test yang sama,
bukan dengan angka karangan.

| Metrik | Baseline Minggu 10 | Sesudah Minggu 11 | Perubahan |
| --- | --- | --- | --- |
| Eksekusi filter untuk 7 ketikan cepat | 7 | 1 | −86% |
| Instance widget untuk daftar 1000 item | 1000 | 22 | −97,8% |
| Request HTTP untuk 2 kali `fetchPosts()` | 2 | 1 | −50% |
| Cakupan rebuild saat mengetik | Seluruh halaman + daftar | Search bar + satu update daftar | Lebih sempit |
| Repaint saat satu item berubah | Berpotensi satu layar | Satu item (RepaintBoundary) | Terisolasi |

Catatan metodologi: angka di atas berasal dari `test/performance_test.dart`
yang dijalankan dengan `flutter test`. Eksperimen 1000 item memakai viewport
default test 800×600 dan item setinggi 40 px.

## Keterbatasan lingkungan (jujur)

DevTools **Performance/Memory** membutuhkan aplikasi berjalan di perangkat atau
emulator dengan mode `--profile`. Environment praktikum ini tidak memiliki AVD
Android dan Visual Studio C++ untuk desktop, sehingga Flame Chart, frame time,
dan heap snapshot tidak dapat direkam. Sebagai gantinya:

- Baseline dan sesudah diukur dengan test deterministik di atas (jumlah instance,
  eksekusi filter, request HTTP) — bukan perasaan “terasa lebih cepat”.
- Pemeriksaan memori dilakukan lewat review kepemilikan resource: `TextEditingController`,
  `ScrollController`, `Timer`, dan `StreamSubscription` dibuang di `dispose()`;
  aplikasi tidak memuat gambar besar atau stream berkelanjutan.
- Perintah profiling tetap didokumentasikan di bawah agar dapat dijalankan saat
  perangkat tersedia.

## Cara memverifikasi

```bash
flutter analyze
dart format --set-exit-if-changed .
flutter test
flutter test test/performance_test.dart -r expanded
```

Untuk profiling di perangkat:

```bash
flutter run --profile
# buka DevTools -> Performance -> Record
# skenario: buka daftar, ketik pencarian, scroll cepat, buka chat, kirim pesan
```

## Hasil mesin

```text
$ flutter analyze
No issues found!

$ dart format --set-exit-if-changed .
Formatted 0 files (0 changed)

$ flutter test
00:00 +33: All tests passed!
```

## Screenshot

- `screenshots/01-notes-optimized.png` — pencarian setelah debounce + badge hasil.
- `screenshots/02-chat-optimized.png` — daftar chat dengan `RepaintBoundary`.

Screenshot dirender dari widget asli (`flutter test tool/screenshot_tool.dart`).
Flame Chart before/after tidak tersedia karena tidak ada perangkat `--profile`;
alasannya dijelaskan di `docs/performance-report.md` §1.1.

### Aplikasi berjalan (Chrome)

Dijalankan lewat `tool/web_demo_main.dart` (notes in-memory untuk web) dan
diambil dengan Chromium headless viewport 390×844.

| Pencarian + badge | Chat |
| --- | --- |
| <img src="screenshots/run-03-search.png" width="280"> | <img src="screenshots/run-04-chat.png" width="280"> |

## Trade-off

| Optimasi | Keuntungan | Biaya |
| --- | --- | --- |
| Debounce 300 ms | Filter jauh lebih jarang | Hasil muncul 300 ms setelah berhenti mengetik |
| Cache memori post | Request berulang hilang | Data bisa basi; disediakan `clearCache()` dan tombol refresh |
| `RepaintBoundary` | Repaint terisolasi | Sedikit memori tambahan per layer; tidak dipasang di semua widget |
| `select` | Rebuild lebih sempit | Menambah satu selector yang harus dipahami |

## Refleksi

**Optimasi paling berdampak?**
`ListView.builder` + menghindari pembuatan 1000 widget: instance turun 97,8%.
Untuk aplikasi nyata dengan daftar panjang, ini yang paling terasa di memori
dan waktu layout. Debounce juga besar untuk UX pencarian.

**Bagaimana memastikan bukan placebo?**
Setiap klaim punya test yang bisa gagal: jumlah instance, jumlah eksekusi filter,
dan jumlah request HTTP. Bila optimasi dicabut, test kembali merah.

**Trade-off yang dihadapi?**
Debounce menunda hasil 300 ms dan cache memori berisiko basi. Keduanya dipilih
karena pencarian lokal masih cepat dan data post tidak kritis; tombol refresh
membersihkan cache.

**Kapan optimasi premature dihindari?**
Sebelum ada bukti bottleneck: tidak memasang `RepaintBoundary` di semua widget,
tidak memaksa `itemExtent` pada item yang tingginya bervariasi, dan tidak
membuat pagination untuk 100 post. Optimasi dilakukan pada titik yang terukur.
