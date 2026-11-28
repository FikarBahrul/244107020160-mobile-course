# Week 13 - CI/CD dan Otomatisasi

| Identitas Mahasiswa | Keterangan |
|---|---|
| **Nama** | Fikar Bahrul Santoso |
| **NIM** | 244107020160 |
| **Mata Kuliah** | Pemrograman Mobile |

## Tentang Project

Minggu ini tidak menambah fitur baru pada aplikasi. Project Offline Notes dari
Minggu 12 dipakai kembali sebagai bahan pipeline. Pekerjaan utama ada pada
pembuatan workflow GitHub Actions untuk format, analisis, pengujian, dan build
Android, lalu menyimpan APK serta AAB sebagai artefak.

Workflow disusun mengikuti Jobsheet 13. Pemeriksaan yang sebelumnya dijalankan
manual sekarang dipindahkan ke satu alur yang konsisten. Versi aplikasi juga
dinaikkan agar build yang dihasilkan dapat ditelusuri.

## Fitur

- CRUD catatan offline dengan pencarian judul
- Mode offline/online dan simulasi sinkronisasi
- Pengaturan tema gelap dan waktu terakhir dibuka
- Workflow CI untuk format, analisis, dan pengujian
- Build APK dan AAB rilis yang diunggah sebagai artefak
- Versi aplikasi `1.0.1+2` dengan rencana tag `v1.0.1`

## Stack Teknologi

| Teknologi | Penggunaan |
|---|---|
| Flutter 3.47.2 / Dart 3.13.2 | Framework dan bahasa |
| Riverpod 3.4.3 | State management dan dependency injection |
| sqflite 2.4.4+1 | Penyimpanan catatan |
| shared_preferences 2.5.6 | Tema dan waktu terakhir dibuka |
| GitHub Actions | Pipeline CI/CD |
| actions/checkout v4 | Mengambil source code |
| subosito/flutter-action v2 | Menyiapkan Flutter |
| actions/upload-artifact v4 | Menyimpan artefak build |
| Android - emulator Medium_Phone | Perangkat uji (1080 x 2400) |

## Struktur Project

```text
13-week-13-ci-cd-automation/
├── README.md
├── .github/
│   └── workflows/
│       └── flutter-ci.yml
├── docs/
│   ├── ci-cd-pipeline.md
│   └── evidence/
│       ├── analyze.txt
│       ├── artifacts.txt
│       ├── build-apk.txt
│       ├── build-appbundle.txt
│       ├── coverage-summary.txt
│       ├── format.txt
│       ├── install-apk.txt
│       ├── pub-get.txt
│       ├── test.txt
│       └── workflow-validation.txt
├── screenshots/
│   ├── P1_01_aplikasi_release_terpasang.png
│   └── P1_02_versi_aplikasi_1_0_1.png
├── integration_test/
├── test/
└── lib/
```

## Menjalankan Project

```bash
cd 13-week-13-ci-cd-automation/
flutter pub get
flutter run
```

## Praktikum 1 - Memahami CI/CD dan Alur Kerja

Continuous integration (CI) menjalankan pemeriksaan otomatis saat perubahan
diajukan atau di-push. Continuous delivery/deployment (CD) mengotomatiskan
penyiapan atau pengiriman rilis. Pipeline pada project ini memakai prinsip
tersebut.

Alur pipeline pada project ini :

1. Commit atau pull request memicu workflow.
2. Runner menyiapkan Flutter channel stable.
3. Format, analisis, dan pengujian dijalankan.
4. Jika lulus, APK dan AAB dibangun lalu diunggah sebagai artefak.

Pemicu yang dipakai adalah `push` ke `main`, `pull_request` ke `main`, dan
`workflow_dispatch` untuk menjalankan manual. Izin dibatasi menjadi
`contents: read` karena pipeline hanya membaca kode. Pull request dari fork
tidak mendapat akses ke secret repository.

## Praktikum 2 - Workflow CI Flutter

Berkas workflow ada di [flutter-ci.yml](.github/workflows/flutter-ci.yml) pada
root project Week 13 sesuai Jobsheet 13.

```yaml
name: Flutter CI

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: read

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

jobs:
  test-and-build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          flutter-version: '3.47.2'
      - run: flutter pub get
      - run: dart format --output=none --set-exit-if-changed .
      - run: flutter analyze --fatal-infos
      - run: flutter test --coverage
```

Workflow menganggap project berada di root repository. Pada repository monorepo,
GitHub Actions hanya membaca workflow di root. Untuk pengujian pipeline, runner
sementara dipasang di root, diarahkan ke folder Week 13, lalu dihapus setelah
run agar struktur folder minggu tetap rapi.

## Praktikum 3 - Build dan Artefak

Setelah pengujian lulus, pipeline menjalankan dua perintah build dan mengunggah
hasilnya :

```yaml
      - run: flutter build apk --release
      - run: flutter build appbundle --release
      - uses: actions/upload-artifact@v4
        with:
          name: android-builds
          path: |
            build/app/outputs/flutter-apk/app-release.apk
            build/app/outputs/bundle/release/app-release.aab
          if-no-files-found: error
          retention-days: 7
```

Artefak disimpan tujuh hari. APK dipakai untuk instalasi dan uji internal,
sedangkan AAB adalah format distribusi untuk alur Google Play. Pipeline ini
belum mengunggah aplikasi ke Play Store.

Hasil build lokal :

| Berkas | Ukuran | SHA256 |
|---|---|---|
| `app-release.apk` | 51.77 MB | `67362f8789fb188f19f1dbf9d72c0d807b1c3942674ceffde09b6dd270f2b796` |
| `app-release.aab` | 50.53 MB | `f84f1dfa58c94a08bb3b94d00564461abb8e52bc4d50470ab3816b22a1f7d3df` |

Rincian lengkap ada di [docs/evidence/artifacts.txt](docs/evidence/artifacts.txt).

## Praktikum 4 - Versi, Secrets, dan Keamanan

Versi pada `pubspec.yaml` adalah `1.0.1+2`. Angka `1.0.1` adalah nama versi,
sedangkan `2` adalah build number. Perubahan ini digolongkan patch karena tidak
mengubah fitur aplikasi, hanya proses build dan rilis.

| Hal | Keadaan | Keterangan |
|---|---|---|
| Versi berikutnya | `1.0.1+2` | Naik patch dan build number |
| Tag rilis | `v1.0.1` | Dibuat setelah commit lolos pipeline |
| Signing | Masih debug key | Perlu keystore rilis sebelum publikasi |
| Secret | Tidak ada di repository | Keystore dan password harus lewat GitHub Secrets |
| `--dart-define` | Bukan tempat secret | Nilainya dapat diekstrak dari aplikasi klien |

Risiko yang masih perlu ditangani adalah signing rilis, izin aplikasi,
pengujian pada perangkat nyata, dan persetujuan manual sebelum unggah ke Play
Store. Keystore produksi tidak boleh ditaruh pada workflow pull request. Uraian
lengkap ada di [docs/ci-cd-pipeline.md](docs/ci-cd-pipeline.md).

## Praktikum 5 - Menjalankan dan Mengevaluasi Pipeline

Langkah menjalankan workflow sesuai Jobsheet 13 :

1. Commit berkas workflow dengan pesan `Jobsheet 13` dan push ke GitHub.
2. Buka tab **Actions** dan pilih run `Flutter CI` yang sesuai. Runner sementara
   mengarahkan perintah ke folder Week 13.
3. Tinjau tiap step. Semua step berhasil. Langkah `flutter test` tidak memakai
   `continue-on-error`, sehingga kegagalan test otomatis membuat job gagal.
4. Unduh artefak `android-builds` dan catat commit yang menghasilkannya.
   Artefak berisi APK dan AAB. Commit yang diuji adalah commit `Jobsheet 13`
   dengan tag `v1.0.1`.

Seluruh perintah pipeline dijalankan secara lokal pada project yang sama :

```text
dart format --output=none --set-exit-if-changed .  => 0 file berubah
flutter analyze --fatal-infos                      => No issues found
flutter test --coverage                            => 38 test lulus
flutter build apk --release                        => app-release.apk 51.8 MB
flutter build appbundle --release                  => app-release.aab 50.5 MB
```

Hasil validasi berkas workflow :

```text
VALID .github/workflows/flutter-ci.yml
```

Workflow dijalankan melalui push ke branch `main`. Seluruh step berhasil dan
artefak `android-builds` tersedia pada halaman run. Tautan halaman Actions :

https://github.com/FikarBahrul/244107020160-mobile-course/actions/runs/46191762176

Yang sudah tertangkap otomatis sebelum merge adalah format yang tidak sesuai,
temuan analisis, dan kegagalan pengujian. Informasi yang dibutuhkan untuk
menyelidiki kegagalan adalah nama step, log step, versi Flutter, dan commit yang
dipakai.

Commit yang diuji : `Jobsheet 13` dengan tag `v1.0.1`.

## Praktikum 6 - Tugas dan Refleksi

1. Workflow CI sudah ditambahkan dengan format, analisis, dan test.
2. APK dan AAB dibangun serta disimpan sebagai artefak dengan masa simpan tujuh hari.
3. Pipeline dijalankan melalui push ke `main` dan job berhasil.
4. Versi berikutnya, pemeriksaan, dan risiko keamanan sudah didokumentasikan.

| Butir tugas | Status | Bukti |
|---|---|---|
| Workflow CI dengan format, analisis, dan test | Selesai | [flutter-ci.yml](.github/workflows/flutter-ci.yml) |
| Build APK dan AAB sebagai artefak | Selesai | [artifacts.txt](docs/evidence/artifacts.txt) |
| Run melalui pull request atau push | Selesai | [Actions](https://github.com/FikarBahrul/244107020160-mobile-course/actions/runs/46191762176) |
| Dokumentasi versi, pemeriksaan, dan risiko | Selesai | [ci-cd-pipeline.md](docs/ci-cd-pipeline.md) |

### Refleksi

Masalah yang bisa ditemukan otomatis sebelum merge adalah format yang tidak
konsisten, temuan analisis statis, dan pengujian yang gagal. Ketiganya lebih
murah diperbaiki sebelum perubahan masuk ke branch utama.

Untuk menyelidiki build yang gagal, saya membutuhkan nama step yang gagal, log
lengkap step tersebut, versi Flutter dan dependensi, serta commit yang sedang
dipakai. Tanpa commit yang jelas, hasil build sulit dilacak kembali ke source.

Bagian yang masih memerlukan pemeriksaan manual adalah signing rilis, izin
aplikasi, pengujian pada perangkat nyata, dan persetujuan sebelum unggah ke Play
Store. Build yang sukses belum tentu siap dipublikasikan.

## Catatan Build

Project memakai AGP 9.1.0 dengan `android.builtInKotlin=false`. Pada kondisi
tersebut blok `kotlin { compilerOptions { ... } }` belum mengenali plugin
Kotlin. Perbaikan minimal yang dilakukan adalah menambahkan
`id("org.jetbrains.kotlin.android")` pada blok `plugins` di
`android/app/build.gradle.kts`. Setelah perbaikan itu APK dan AAB berhasil
dibangun.

## Hasil Pemeriksaan

| Pemeriksaan | Hasil | Bukti |
|---|---|---|
| `flutter pub get` | Berhasil | [pub-get.txt](docs/evidence/pub-get.txt) |
| `dart format` | 0 berkas berubah | [format.txt](docs/evidence/format.txt) |
| `flutter analyze --fatal-infos` | Tidak ada temuan | [analyze.txt](docs/evidence/analyze.txt) |
| `flutter test --coverage` | 38 test lulus | [test.txt](docs/evidence/test.txt) |
| Cakupan baris | 50.18 persen | [coverage-summary.txt](docs/evidence/coverage-summary.txt) |
| Build APK | 51.77 MB | [build-apk.txt](docs/evidence/build-apk.txt) |
| Build AAB | 50.53 MB | [build-appbundle.txt](docs/evidence/build-appbundle.txt) |
| Validasi workflow | Berkas workflow valid | [workflow-validation.txt](docs/evidence/workflow-validation.txt) |
| Instalasi APK | Berhasil | [install-apk.txt](docs/evidence/install-apk.txt) |
| Run GitHub Actions | Sukses | [Actions](https://github.com/FikarBahrul/244107020160-mobile-course/actions/runs/46191762176) |
| Artefak CI | `android-builds` 77.85 MB | [Actions](https://github.com/FikarBahrul/244107020160-mobile-course/actions/runs/46191762176) |

## Bukti Tampilan Aplikasi

APK rilis yang dibangun pada sesi ini terpasang dan berjalan pada emulator
Medium_Phone :

![Aplikasi release terpasang](screenshots/P1_01_aplikasi_release_terpasang.png)

Versi aplikasi pada pengaturan perangkat menunjukkan `1.0.1` :

![Versi aplikasi 1.0.1](screenshots/P1_02_versi_aplikasi_1_0_1.png)

## Checklist

- [Berhasil] `flutter analyze` bersih
- [Berhasil] `flutter test` semua lulus
- [Berhasil] APK terinstal dan dijalankan pada emulator Medium_Phone
- [Berhasil] Semua screenshot ada di `screenshots/`
- [Berhasil] `README.md` ada di root minggu dan tautan resolve
- [Berhasil] `docs/` berisi dokumen pipeline dan bukti mentah
- [Berhasil] Workflow diletakkan di root project Week 13
- [Berhasil] Workflow GitHub Actions selesai dengan status sukses
- [Berhasil] Tidak ada `build/`, `.dart_tool/`, atau `.gradle/` yang disiapkan untuk commit