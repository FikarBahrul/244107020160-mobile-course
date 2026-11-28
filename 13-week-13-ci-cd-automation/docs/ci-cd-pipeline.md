# Pipeline CI/CD Week 13

Dokumen ini menjelaskan pipeline yang dipakai pada project Week 13, cara
menjalankannya, aturan versi, serta risiko keamanan yang masih terbuka.

## 1. Letak berkas workflow

Sesuai Jobsheet 13, workflow diletakkan di root project Week 13 :

```text
13-week-13-ci-cd-automation/.github/workflows/flutter-ci.yml
```

Karena repository ini berbentuk monorepo, GitHub Actions hanya membaca workflow
pada root repository. Untuk pengujian pipeline, runner sementara dipasang di
root dan diarahkan ke folder Week 13. Runner tersebut dihapus setelah run agar
struktur folder minggu tetap rapi.

## 2. Pemicu dan izin

| Bagian | Nilai | Alasan |
|---|---|---|
| `push` | branch `main` | Memeriksa perubahan yang masuk ke branch utama |
| `pull_request` | branch `main` | Memeriksa perubahan sebelum merge |
| `workflow_dispatch` | aktif | Memungkinkan menjalankan pipeline secara manual |
| `permissions` | `contents: read` | Pipeline hanya membaca kode |
| `concurrency` | per workflow dan ref | Menjalankan ulang membatalkan proses lama |

Pull request dari fork tidak mendapat akses ke GitHub Secrets. Pipeline ini juga
tidak membutuhkan secret karena hanya melakukan pemeriksaan dan build.

## 3. Langkah pipeline

| Urutan | Perintah | Kegunaan |
|---|---|---|
| 1 | `actions/checkout@v4` | Mengambil source code |
| 2 | `subosito/flutter-action@v2` | Menyiapkan Flutter channel stable versi 3.47.2 |
| 3 | `flutter pub get` | Mengambil dependensi |
| 4 | `dart format --output=none --set-exit-if-changed .` | Gagal jika ada berkas belum diformat |
| 5 | `flutter analyze --fatal-infos` | Gagal jika ada temuan analisis, termasuk info |
| 6 | `flutter test --coverage` | Menjalankan seluruh pengujian dan membuat lcov |
| 7 | `flutter build apk --release` | Membuat APK rilis |
| 8 | `flutter build appbundle --release` | Membuat AAB rilis |
| 9 | `actions/upload-artifact@v4` | Menyimpan APK dan AAB sebagai artefak |

Artefak diberi nama `android-builds` dengan masa simpan tujuh hari. Jika salah
satu berkas tidak ditemukan, langkah unggah sengaja dibuat gagal melalui
`if-no-files-found: error`.

## 4. Versi

`pubspec.yaml` memakai versi `1.0.1+2`. Artinya nama versi aplikasi `1.0.1` dan
build number `2`.

| Bagian | Nilai | Keterangan |
|---|---|---|
| Versi aplikasi | `1.0.1` | Naik patch karena perubahan proses build, bukan fitur baru |
| Build number | `2` | Naik satu dari build sebelumnya |
| Tag rilis | `v1.0.1` | Ditautkan ke commit yang lolos pipeline |

Aturan yang dipakai mengikuti semantic versioning :

1. Major naik jika ada perubahan yang tidak kompatibel.
2. Minor naik jika ada fitur baru yang tetap kompatibel.
3. Patch naik untuk perbaikan atau perubahan proses yang tidak mengubah fitur.

Build number harus selalu naik untuk setiap unggahan baru, walaupun nama versi
tetap. Tag `v1.0.1` baru boleh dibuat setelah commit tersebut lolos pemeriksaan.

Workflow memakai Flutter `3.47.2` agar hasil CI sama dengan hasil lokal.
Migrasi ke `package:material_ui/material_ui.dart` menjadi tindak lanjut saat
project dinaikkan ke SDK yang lebih baru.

## 5. Artefak lokal

Build lokal menghasilkan berkas berikut :

```text
build/app/outputs/flutter-apk/app-release.apk      51.77 MB
build/app/outputs/bundle/release/app-release.aab   50.53 MB
```

Ukuran dan checksum dicatat di
[evidence/artifacts.txt](evidence/artifacts.txt). Berkas APK dan AAB tidak
disalin ke dalam repository karena ukurannya besar.

Pada GitHub Actions, kedua berkas diunggah dalam satu artefak bernama
`android-builds` berukuran 77.85 MB. Artefak dapat diunduh dari halaman run.

## 6. Menjalankan pipeline

### Lokal

Jalankan dari folder `13-week-13-ci-cd-automation` :

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release
flutter build appbundle --release
```

### GitHub Actions

1. Commit workflow dan project dengan pesan `Jobsheet 13`, lalu push ke branch
   `main`.
2. Buka tab **Actions** pada repository.
3. Pilih run `Flutter CI` yang sesuai dengan commit.
4. Periksa setiap step. Kegagalan test atau analisis harus membuat job gagal.
5. Unduh artefak `android-builds` dan catat commit yang menghasilkannya.

Run terakhir berstatus sukses. Seluruh step berhasil, termasuk build APK, build
AAB, dan unggah artefak. Tautan run :

https://github.com/FikarBahrul/244107020160-mobile-course/actions/runs/46191762176

## 7. Keamanan

| Risiko | Keadaan sekarang | Penanganan |
|---|---|---|
| Keystore produksi | Belum ada | Simpan keystore dan password di GitHub Secrets, bukan repository |
| Signing rilis | Masih memakai debug key | Buat signing config rilis sebelum publikasi |
| Fork pull request | Tidak mendapat secret | Jangan memberi izin tulis atau secret pada job PR |
| `--dart-define` | Bisa diekstrak dari aplikasi | Jangan pernah memakai `--dart-define` untuk nilai rahasia |
| Unggah ke Play Store | Belum ada | Tambahkan workflow rilis terpisah dengan persetujuan manual |
| Pengujian perangkat | Belum ada di CI | Jalankan pengujian integrasi pada perangkat atau emulator terpisah |

Nilai seperti URL API dan nama environment dianggap konfigurasi publik. Password,
token privat, dan material signing tidak boleh masuk ke source code, log, atau
artefak.

## 8. Evaluasi

Yang sudah tertangkap otomatis sebelum merge adalah format yang tidak sesuai,
temuan analisis statis, dan kegagalan pengujian. Informasi yang dibutuhkan untuk
menyelidiki build gagal adalah nama job, step yang gagal, log step, versi
Flutter, dan commit yang dipakai.

Bagian yang masih memerlukan pemeriksaan manual adalah signing rilis, izin
aplikasi, pengujian pada perangkat nyata, dan persetujuan sebelum unggah ke Play
Store.

## 9. Catatan build

Project dibuat dengan AGP 9.1.0 dan `android.builtInKotlin=false`. Pada kondisi
tersebut, blok `kotlin { compilerOptions { ... } }` di
`android/app/build.gradle.kts` belum mengenali plugin Kotlin. Perbaikan minimal
yang dilakukan adalah menambahkan `id("org.jetbrains.kotlin.android")` pada blok
`plugins`. Setelah itu APK dan AAB berhasil dibangun.