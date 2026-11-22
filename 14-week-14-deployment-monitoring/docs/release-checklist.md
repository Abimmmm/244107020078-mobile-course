# Release Checklist — Minggu 14

## Sebelum build

- [ ] `pubspec.yaml` versi sudah dinaikkan (`1.2.0+14` atau hotfix).
- [ ] Semua perubahan sudah di-merge ke `develop` dan lolos CI.
- [ ] `flutter analyze --fatal-infos` bersih.
- [ ] `flutter test` hijau (70 test).
- [ ] Tidak ada secret/keystore di repository (`git status`, `git ls-files`).
- [ ] `android/key.properties` dan `*.jks` tidak ter-commit.
- [ ] Catatan rilis disiapkan (fitur, perbaikan, known issues).

## Build beta

- [ ] Tag `v1.2.0` dibuat pada commit yang lolos pipeline.
- [ ] Workflow `week14-release.yml` selesai tanpa error.
- [ ] AAB terunduh dan ukurannya wajar (± 49,6 MB pada build ini).
- [ ] Verifikasi signing:
      `jarsigner -verify -verbose -certs app-release.aab`
- [ ] Channel benar: `--dart-define=APP_ENV=beta`.
- [ ] Versi di halaman Diagnostik sesuai `pubspec.yaml`.

## Distribusi

- [ ] AAB diunggah ke Play Console track **internal testing**.
- [ ] Catatan rilis diisi; tester ditambahkan.
- [ ] Instalasi dari Play berhasil di minimal satu perangkat fisik.
- [ ] Alur utama diuji: tambah catatan, pencarian, chat, atur API key, diagnostik.
- [ ] Izin aplikasi (internet, notifikasi) sesuai kebutuhan.

## Setelah rilis

- [ ] Pantau crash-free users, ANR, ulasan, dan error API/AI selama 48 jam.
- [ ] Cek halaman Diagnostik pada build beta (error lokal).
- [ ] Bila crash/ANR naik: hentikan rollout dan siapkan hotfix.
- [ ] Naikkan build number untuk setiap unggahan berikutnya.
- [ ] Catat hasil rollout dan keputusan di dokumen rilis.

## Rollback

- [ ] Hentikan rollout di Play Console.
- [ ] Siapkan hotfix dari tag stabil terakhir.
- [ ] Naikkan build number, build ulang, uji, lalu rilis.
- [ ] Jangan menurunkan versionCode.
