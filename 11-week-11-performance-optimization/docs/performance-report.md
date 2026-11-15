# Laporan Performa — Minggu 11

## 1. Lingkungan dan metode

| Item | Nilai |
| --- | --- |
| Flutter | 3.47.2 (stable) |
| Dart | 3.13.2 |
| Target profiling | Tidak tersedia (tanpa AVD Android / Visual Studio C++) |
| Metode pengganti | Widget test deterministik + unit test cache |
| Perintah | `flutter test test/performance_test.dart -r expanded` |

Karena `flutter run --profile` tidak dapat dijalankan tanpa perangkat, laporan ini
tidak mengklaim angka frame time dari DevTools. Yang dilaporkan adalah metrik
yang benar-benar diukur oleh test dan dapat direproduksi.

### 1.1 Flame Chart before/after

**Tidak tersedia di environment ini.** Tidak ada file
`screenshots/before-profile.png` atau `screenshots/after-profile.png` karena
Flame Chart hanya dapat direkam dari aplikasi `--profile` di perangkat/emulator.
File tersebut tidak dibuat palsu. Bukti pengganti yang benar-benar diukur ada di
§2 (baseline) dan §5 (sesudah). Saat perangkat tersedia, rekam dengan:

```bash
flutter run --profile
# DevTools -> Performance -> Record
# skenario: buka daftar, ketik pencarian, scroll, buka chat, kirim pesan
# simpan Flame Chart ke screenshots/before-profile.png / after-profile.png
```

## 2. Baseline (pola Minggu 10)

| Metrik | Cara mengukur | Baseline |
| --- | --- | --- |
| Eksekusi filter untuk 7 ketikan | `setQuery` + baca `visibleNotesProvider` 7 kali | 7 eksekusi |
| Instance widget daftar 1000 item | `ListView(children: List.generate(1000, ...))` | 1000 instance dibuat, 22 dibangun |
| Request HTTP 2 fetch | adapter Dio palsu menghitung `fetch` | 2 request |
| Scope rebuild saat mengetik | Review kode: `setState`/query di level halaman | Seluruh halaman ikut rebuild |
| Repaint item | Tanpa `RepaintBoundary` | Repaint dapat menjalar ke item tetangga |

## 3. Temuan profiling (proxy)

1. **Widget dibuat terlalu banyak.** `ListView(children:)` membuat 1000 objek
   widget sekalipun hanya 22 yang terlihat.
2. **Filter dijalankan per ketikan.** Setiap perubahan query memicu perhitungan
   ulang daftar dan rebuild halaman.
3. **HTTP berulang.** Setiap pemanggilan `fetchPosts()` menembak jaringan lagi
   walau data baru saja diambil.
4. **Rebuild badge.** Membaca seluruh `AsyncValue` membuat badge ikut dihitung
   ulang saat isi daftar belum berubah.

## 4. Optimasi yang diterapkan

### 4.1 Debounce 300 ms

```dart
_searchDebounce?.cancel();
_searchDebounce = Timer(const Duration(milliseconds: 300), () {
  if (!mounted) return;
  ref.read(searchQueryProvider.notifier).setQuery(value);
});
```

Hasil: 7 ketikan cepat → **1 eksekusi filter** (sebelumnya 7).

### 4.2 Ekstraksi `NoteSearchBar`

Widget pencarian memiliki controller dan `ValueListenableBuilder` sendiri,
sehingga perubahan teks hanya membangun ulang input, bukan `NotesPage`.
Tombol clear tetap muncul/hilang tanpa rebuild halaman.

### 4.3 `ListView.builder`

Daftar catatan dan chat memakai builder. Pengukuran:

```text
ListView(children) : constructed=1000, built=22
ListView.builder   : constructed=22,   built=22
```

Instance turun **97,8%** pada daftar 1000 item.

### 4.4 Riverpod `select`

```dart
final resultCount = ref.watch(
  visibleNotesProvider.select((value) => value.asData?.value.length ?? 0),
);
```

Badge hanya bergantung pada jumlah hasil, bukan seluruh `AsyncValue`.

### 4.5 `RepaintBoundary`

`NoteTile` dan `MessageBubble` dibungkus `RepaintBoundary`, sehingga animasi
atau perubahan satu bubble tidak memaksa repaint seluruh daftar.

### 4.6 Cache memori `PostRepository`

```dart
if (!forceRefresh && _cache != null) return _cache!;
```

Hasil: dua fetch berurutan → **1 request**; `forceRefresh`/tombol refresh
membersihkan cache → request berikutnya tetap terjadi.

### 4.7 `const` dan widget kecil

Widget statis (`EmptyNotesView`, `TypingBubble`, ikon, teks tetap) memakai
`const`. Item daftar dipisah menjadi class sendiri agar rebuild terbatas pada
item yang berubah.

## 5. Sesudah optimasi

| Metrik | Sebelum | Sesudah |
| --- | --- | --- |
| Filter untuk 7 ketikan | 7 | 1 |
| Instance daftar 1000 item | 1000 | 22 |
| Request 2 fetch | 2 | 1 |
| Test suite | 27 | 33 |

## 6. Verifikasi memori dan resource

- `NotesPage` membuang `TextEditingController` dan `Timer` di `dispose()`.
- `ChatPage` membuang `TextEditingController` dan `ScrollController`.
- Tidak ada `StreamSubscription` yang dibiarkan terbuka.
- Tidak ada gambar jaringan berukuran besar; cache gambar native tidak dipakai.
- `ProviderScope` menutup provider saat widget dihapus; test memakai
  `addTearDown(container.dispose)`.

Heap snapshot DevTools tidak tersedia di environment ini; poin di atas adalah
hasil audit kode, bukan klaim pengukuran memori.

## 7. Risiko dan mitigasi

| Risiko | Mitigasi |
| --- | --- |
| Cache basi | Tombol refresh memanggil `clearCache()`; provider di-invalidate |
| Debounce terasa lambat | 300 ms masih di bawah ambang “lambat” untuk pencarian lokal |
| `RepaintBoundary` berlebihan | Hanya dipasang pada item daftar yang sering berubah |
| Optimasi mengubah perilaku | Semua test Minggu 8–10 tetap dijalankan; tidak ada yang dihapus |

## 8. Kesimpulan

Tiga optimasi dengan dampak terbesar: **ListView.builder** (instance −97,8%),
**debounce** (filter −86%), dan **cache repository** (HTTP −50%). Alasan
pemilihan adalah bukti terukur, bukan asumsi. Optimasi lain diterapkan secara
terbatas agar tidak menambah kompleksitas tanpa manfaat.
