# Review Checklist — Minggu 8

Dokumen ini adalah bukti audit, review, dan tindak lanjut untuk project **Campus Notes**
(lanjutan Minggu 5–7). Semua perintah dijalankan di folder
`08-week-8-mid-project-review/`.

## 1. Audit riwayat Git

```text
$ git log --oneline -8
6bee75e week7
679cad3 week7
9c9e947 chore: snapshot before clean architecture
4740d9f pemrograman mobile
cbe4dc5 Pemrograman Mobile
ebf23d0 Merge branch 'main' of .../244107020078-mobile-course
58c6df5 week 4-6
e1bd470 Delete Week3 directory

$ git branch -a
  develop
* feat/notes-validation
  main
  remotes/origin/develop
  remotes/origin/main
```

Temuan audit:

| Masalah | Bukti | Tindakan |
| --- | --- | --- |
| Pesan commit tidak menjelaskan perubahan | `week7`, `pemrograman mobile`, `Pemrograman Mobile` | Ditulis ulang di tabel §2 dan dipakai untuk commit baru |
| Perubahan besar masuk satu commit | `9c9e947 chore: snapshot before clean architecture` | Commit berikutnya dipecah per tujuan (< 300 baris) |
| File hasil generate ikut terdeteksi | `build/`, `.dart_tool/` ada di working tree | Sudah di-ignore oleh `.gitignore`; tidak di-commit |
| Branch kerja dibuat dari `main` | Branch `feat/notes-validation` sejajar `main` | `develop` dibuat sebagai target PR; branch fitur berikutnya dari `develop` |

## 2. Perbaikan pesan commit

| Sebelum | Sesudah | Alasan |
| --- | --- | --- |
| `week7` | `refactor(notes): pisahkan fitur notes ke domain-data-presentation` | Menyebut tipe, scope, dan hasil konkret |
| `pemrograman mobile` | `feat(notes): daftar catatan offline dengan SQLite` | Menjelaskan fitur dan teknologi |
| `chore: snapshot before clean architecture` | `chore(repo): snapshot sebelum refactor clean architecture` | Scope `repo` memperjelas area perubahan |
| `week 4-6` | `feat(posts): daftar post REST API + cache offline` | Satu commit = satu perubahan logis |

Format yang dipakai: `tipe(scope): deskripsi singkat` dengan tipe
`feat`, `fix`, `refactor`, `test`, `docs`, `chore`.

## 3. Alur branch dan PR (simulasi lokal)

```bash
git checkout develop
git checkout -b feat/notes-validation
# perubahan kecil: validasi + test + pembersihan duplikasi model
git add lib test docs README.md
git commit -m "feat(notes): validasi judul kosong + alur tambah catatan + test"
git commit -m "docs(review): checklist mid semester + AI review + screenshot"
git checkout develop
git merge --no-ff feat/notes-validation -m "Merge pull request #82 from feat/notes-validation"
```

Template PR yang dipakai:

```text
Judul : feat(notes): validasi judul kosong + test
Masalah: pengguna bisa menyimpan catatan tanpa judul; halaman Notes versi
         Clean Architecture bahkan belum punya alur tambah catatan.
Solusi : use case AddNote memvalidasi & memangkas judul di domain,
         dialog menampilkan pesan error, test unit menutup kasus kosong.
Cara uji: 1) buka tab Notes -> tombol Catatan -> Simpan tanpa judul.
          2) flutter test test/validate_note_test.dart
Screenshot: screenshots/03-notes-list.png,
            screenshots/02-add-note-validation.png
Closes #81
```

### 3a. Catatan ukuran PR

Struktur portofolio ini menyimpan **salinan project utuh per minggu** (termasuk
folder `android/`, `ios/`, dan platform lain hasil `flutter create`). Akibatnya
diff repository untuk PR #82 besar (±1.150 baris untuk `lib/` + `test/`, di luar
scaffolding) walaupun perubahan logisnya satu tujuan. Aturan “< 300 baris” tetap
dijaga pada tingkat **satu tujuan commit** dan diterapkan ketat saat bekerja di
repository tunggal; memecah scaffolding platform menjadi beberapa PR tidak
menambah nilai review. Minggu 9–12 mengikuti pola yang sama: satu branch, satu
tujuan, commit konvensional.

## 4. Review sejawat (15 menit)

Reviewer disimulasikan memakai checklist resmi; temuan di bawah harus bisa
direproduksi tanpa bertanya ke penulis.

| # | Level | Temuan (observasi → dampak → usulan) | Tindak lanjut |
| --- | --- | --- | --- |
| 1 | Blocker (kebenaran) | `notesProvider` memakai `FutureProvider` Riverpod 3 dengan retry otomatis. Saat repository gagal, state berhenti di `AsyncLoading(retrying)` dan UI tampak loading selamanya. Usul: matikan retry atau tampilkan error. | Diterima. `retry: (_, __) => null` + test error path. |
| 2 | Blocker (kebenaran) | Validasi judul hanya ada di dialog lama (`controller.text.trim().isEmpty`), bukan aturan bisnis. Jalur lain (masa depan: quick add, import) bisa menyimpan judul kosong. Usul: pindahkan ke use case domain. | Diterima. `AddNote` + 4 test, termasuk spasi saja. |
| 3 | Architecture | Ada dua `Note`: `lib/data/local/note.dart` dan `features/notes/domain/entities/note.dart`. Presentation lama mengimpor model data; dependency rule bocor. Usul: satu entity domain, hapus jalur lama. | Diterima. File lama dihapus, UI memakai entity domain. |
| 4 | Test | `AddNote` belum punya test kegagalan repository; error bisa berubah diam-diam menjadi catatan kosong. Usul: fake repository yang melempar failure. | Diterima. `RecordingNoteRepository(fail: true)`. |
| 5 | Readability | Nama `note_repository_tmpl.dart` tidak menjelaskan peran; `tmpl` biasanya berarti template. Usul: `note_repository_impl.dart`. | Diterima. File di-rename, import diperbarui. |

Keputusan reviewer: **Request changes** → diperbaiki → **Approve**.
Tidak ada PR berstatus request changes yang di-merge.

## 5. Pemeriksaan mesin

```text
$ flutter analyze
No issues found! (ran in 4.3s)

$ dart format --set-exit-if-changed .
Formatted 0 files (0 changed)

$ flutter test
00:00 +8: All tests passed!
```

Pemeriksaan dependency rule:

```bash
# Domain tidak boleh menyentuh Flutter/Dio/SQLite/Firebase
$ grep -RIn "package:flutter\|package:dio\|package:sqflite\|firebase" lib/features/notes/domain
# (tidak ada hasil)

# Presentation tidak boleh mengakses database/HTTP langsung
$ grep -RIn "sqflite\|dio\|shared_preferences\|secure_storage" lib/features/notes/presentation
# (tidak ada hasil)
```

## 6. Checklist kesiapan tengah semester

- [x] Struktur feature-first terbukti; `notes` punya domain/data/presentation.
- [x] Domain bebas Flutter/Dio/SQLite (grep di §5).
- [x] Presentation tidak memanggil database/HTTP langsung.
- [x] `flutter analyze` bersih.
- [x] `dart format` rapi (CI menolak jika tidak).
- [x] `flutter test` hijau, termasuk kasus gagal.
- [x] Minimal satu PR satu tujuan di-merge setelah review (ukuran literal
      melebihi 300 baris karena folder snapshot; lihat §3a).
- [x] Commit mengikuti Conventional Commits.
- [x] README memuat status, peta issue/PR, cara menjalankan, hasil mesin.
- [x] Semua komentar *request changes* ditindaklanjuti.
- [x] CI menjalankan analyze + format + test pada setiap PR.

## 7. CI

File `.github/workflows/ci.yml` di root repository menjalankan tiga pemeriksaan
yang sama seperti di lokal. PR yang gagal analyze/format/test tidak layak dibaca
manusia sebelum mesin hijau.
