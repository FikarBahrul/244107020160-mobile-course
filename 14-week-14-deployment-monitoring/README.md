# Week 14 - Deployment dan Monitoring

| Identitas Mahasiswa | Keterangan |
|---|---|
| **Nama** | Fikar Bahrul Santoso |
| **NIM** | 244107020160 |
| **Mata Kuliah** | Pemrograman Mobile |

## Tentang Project

Minggu ini menyiapkan kandidat rilis beta dari project Offline Notes yang sudah
memiliki pipeline CI dan pengujian. Versi dinaikkan menjadi `1.1.0+3`, AAB
release dibangun, lalu aplikasi diuji pada emulator Medium_Phone. Firebase
Crashlytics dan Analytics sudah ditambahkan pada kode, tetapi project Firebase
belum tersedia sehingga dashboard belum dapat diverifikasi.

Keterbatasan tersebut dicatat jujur pada laporan rilis. Tidak ada bukti
dashboard atau distribusi yang dibuat-buat.

## Fitur

- CRUD catatan offline dengan pencarian judul
- Mode offline/online dan simulasi sinkronisasi
- Pengaturan tema gelap dan waktu terakhir dibuka
- Kandidat rilis beta dengan versi `1.1.0+3`
- Telemetry Analytics untuk event `beta_app_opened`
- Penanganan error Crashlytics dengan jalur cadangan lokal

## Stack Teknologi

| Teknologi | Penggunaan |
|---|---|
| Flutter 3.47.2 / Dart 3.13.2 | Framework dan bahasa |
| Riverpod 3.4.3 | State management dan dependency injection |
| sqflite 2.4.4+1 | Penyimpanan catatan |
| shared_preferences 2.5.6 | Tema dan waktu terakhir dibuka |
| firebase_core 5.2.0 | Inisialisasi Firebase |
| firebase_analytics 13.1.0 | Event Analytics non-sensitif |
| firebase_crashlytics 6.1.0 | Pelaporan error dan crash |
| Android - emulator Medium_Phone | Perangkat uji (1080 x 2400) |

## Struktur Project

```text
14-week-14-deployment-monitoring/
├── README.md
├── docs/
│   ├── release-report.md
│   └── evidence/
│       ├── analyze.txt
│       ├── artifacts.txt
│       ├── build-aab.txt
│       ├── build-apk.txt
│       ├── build-debug-firebase.txt
│       ├── coverage-summary.txt
│       ├── format.txt
│       ├── install-apk.txt
│       ├── pub-add-firebase.txt
│       ├── pub-get.txt
│       ├── telemetry-logcat.txt
│       └── test.txt
├── screenshots/
│   ├── P1_01_aplikasi_beta_terpasang.png
│   ├── P1_02_catatan_uji_beta.png
│   └── P1_03_versi_aplikasi_1_1_0.png
├── integration_test/
├── test/
│   ├── telemetry_test.dart
│   └── ...pengujian Minggu 12
└── lib/
    ├── core/
    │   └── telemetry.dart
    └── ...kode Minggu 13
```

## Menjalankan Project

```bash
cd 14-week-14-deployment-monitoring/
flutter pub get
flutter run
```

## Praktikum 1 - Memahami Alur Rilis dan Monitoring

Alur yang dipakai :

1. Pastikan kandidat lulus analisis dan test.
2. Naikkan build number, lalu bangun AAB release.
3. Distribusikan ke penguji terbatas.
4. Kumpulkan laporan, crash, dan sinyal penggunaan.
5. Reproduksi masalah, perbaiki, lalu tentukan apakah rilis dilanjutkan.

Track Internal testing Google Play tidak tersedia pada sesi ini. Alternatif yang
dipakai adalah instalasi privat melalui ADB pada emulator Medium_Phone.
Keterbatasan alternatif ini dicatat pada [release report](docs/release-report.md).

## Praktikum 2 - Menyiapkan Kandidat Rilis

Versi pada `pubspec.yaml` :

```yaml
version: 1.1.0+3
```

Nama versi `1.1.0` dipakai karena ada penambahan telemetry untuk pengujian beta.
Build number `3` lebih besar dari build sebelumnya, yaitu `2`.

Pemeriksaan yang dijalankan :

```text
flutter pub get                                    => berhasil
dart format --output=none --set-exit-if-changed .  => 0 file berubah
flutter analyze --fatal-infos                      => No issues found
flutter test --coverage                            => 40 test lulus
flutter build appbundle --release                  => app-release.aab 52.54 MB
flutter build apk --release                        => app-release.apk 52.76 MB
```

Artefak :

| Berkas | Ukuran | SHA256 |
|---|---|---|
| `app-release.aab` | 52.54 MB | `a04eeaed8e33fc81403a373756c69ca2259c577cea3ac49fbbac42ea0fcb89c6` |
| `app-release.apk` | 52.76 MB | `bd6e5e03a5bdd3ac5e5ea9d9df90b956b00b5d24d1b89b0640135ade8421af2e` |

Rincian ada di [artifacts.txt](docs/evidence/artifacts.txt). Build rilis masih
memakai debug signing, sehingga belum layak untuk publikasi.

## Praktikum 3 - Mendistribusikan melalui Pengujian Internal

Play Console dan Firebase App Distribution tidak tersedia. Distribusi privat
dilakukan dengan memasang APK pada emulator Medium_Phone :

```text
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell monkey -p com.example.week14_deployment_monitoring \
  -c android.intent.category.LAUNCHER 1
```

Hasil : instalasi berhasil, aplikasi berjalan, dan satu catatan uji berhasil
dibuat. Bukti instalasi ada di [install-apk.txt](docs/evidence/install-apk.txt).

Keterbatasan : belum ada tester eksternal, belum ada tautan opt-in, dan belum
ada rilis pada track Internal testing. Distribusi ini hanya bukti instalasi
pada perangkat uji.

## Praktikum 4 - Crashlytics dan Analytics

Dependency yang ditambahkan :

```text
firebase_core 5.2.0
firebase_analytics 13.1.0
firebase_crashlytics 6.1.0
```

Inisialisasi ada di `lib/core/telemetry.dart` dan dipanggil dari `main()` :

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Telemetry.initialize();
  runApp(const ProviderScope(child: OfflineNotesApp()));
}
```

Penanganan error mengikuti Jobsheet 14 :

```dart
FlutterError.onError =
    FirebaseCrashlytics.instance.recordFlutterFatalError;
PlatformDispatcher.instance.onError = (error, stack) {
  FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
  return true;
};
```

Event Analytics yang dicatat :

| Nama event | Parameter | Kapan |
|---|---|---|
| `beta_app_opened` | `screen_name : home` | Setelah frame pertama aplikasi |

Event tidak memuat isi catatan, email, token, atau pengenal pribadi.

### Keterbatasan Firebase

Project Firebase dan `google-services.json` tidak tersedia. Saat aplikasi
dijalankan, `Firebase.initializeApp()` gagal dan telemetry beralih ke jalur
cadangan lokal. Log perangkat mencatat :

```text
TELEMETRY_FIREBASE_UNAVAILABLE PlatformException(Exception,
  java.lang.Exception: Failed to load FirebaseOptions from resource.
TELEMETRY_EVENT name=beta_app_opened parameters={screen_name: home}
```

Dashboard Crashlytics dan Analytics belum diverifikasi. Tidak ada bukti
dashboard yang dibuat. Untuk menguji jalur non-fatal setelah Firebase aktif,
build dapat dijalankan dengan `--dart-define=SEND_TEST_CRASH=true`.

## Praktikum 5 - Menguji Telemetry dan Mengambil Keputusan

Verifikasi yang dilakukan :

1. Event `beta_app_opened` tercatat pada log perangkat.
2. Jalur cadangan berjalan tanpa membuat aplikasi berhenti.
3. Unit test memastikan event tetap tercatat saat Firebase tidak aktif.
4. Tidak ada kredensial atau data pribadi pada log.

Bukti : [telemetry-logcat.txt](docs/evidence/telemetry-logcat.txt)

Keputusan rilis : tahan perluasan ke tester eksternal. Alasan utamanya adalah
Firebase belum terhubung, signing rilis belum disiapkan, dan belum ada umpan
balik tester. Build masih layak untuk uji internal pada perangkat sendiri.

## Praktikum 6 - Tugas, Refleksi, dan Dokumentasi

| Butir tugas | Status | Bukti |
|---|---|---|
| Kandidat beta dengan versi, build, AAB, dan hasil pemeriksaan | Selesai | [artifacts.txt](docs/evidence/artifacts.txt) |
| Distribusi ke pengujian internal atau alternatif | Selesai secara alternatif | [install-apk.txt](docs/evidence/install-apk.txt) |
| Crashlytics dan satu event Analytics | Kode selesai, dashboard belum tersedia | [telemetry-logcat.txt](docs/evidence/telemetry-logcat.txt) |
| `docs/release-report.md` | Selesai | [release-report.md](docs/release-report.md) |
| Catatan penggunaan AI dan verifikasi | Selesai | [release-report.md](docs/release-report.md) |

### Refleksi

Bukti yang diperlukan sebelum memperluas distribusi adalah hasil analisis dan
test yang lulus, AAB dengan versi yang jelas, instalasi pada perangkat uji,
event Analytics yang terverifikasi, laporan crash yang dapat dibaca, dan catatan
tester. Data agregat saja tidak cukup tanpa reproduksi masalah.

Rilis ditahan jika masalah menyentuh alur utama, crash berdampak pada banyak
pengguna, atau telemetry belum dapat diverifikasi. Rilis dilanjutkan jika alur
utama stabil, tidak ada crash baru yang serius, dan umpan balik tester dapat
ditindaklanjuti.

Data yang tidak perlu dikirim ke monitoring adalah isi catatan, email, token,
ID pengguna, URL privat, dan data formulir. Event cukup mencatat nama aksi dan
nama layar yang tidak mengungkap identitas.

## Hasil Pemeriksaan

| Pemeriksaan | Hasil | Bukti |
|---|---|---|
| `flutter pub get` | Berhasil | [pub-get.txt](docs/evidence/pub-get.txt) |
| Tambah dependency Firebase | Berhasil | [pub-add-firebase.txt](docs/evidence/pub-add-firebase.txt) |
| `dart format` | 0 berkas berubah | [format.txt](docs/evidence/format.txt) |
| `flutter analyze --fatal-infos` | Tidak ada temuan | [analyze.txt](docs/evidence/analyze.txt) |
| `flutter test --coverage` | 40 test lulus | [test.txt](docs/evidence/test.txt) |
| Cakupan baris | 49.82 persen | [coverage-summary.txt](docs/evidence/coverage-summary.txt) |
| Build AAB | 52.54 MB | [build-aab.txt](docs/evidence/build-aab.txt) |
| Build APK | 52.76 MB | [build-apk.txt](docs/evidence/build-apk.txt) |
| Instalasi APK | Berhasil | [install-apk.txt](docs/evidence/install-apk.txt) |
| Telemetry lokal | Tercatat, Firebase belum aktif | [telemetry-logcat.txt](docs/evidence/telemetry-logcat.txt) |

## Bukti Tampilan Aplikasi

APK kandidat beta terpasang dan berjalan pada emulator Medium_Phone :

![Aplikasi beta terpasang](screenshots/P1_01_aplikasi_beta_terpasang.png)

Catatan uji berhasil dibuat pada build kandidat :

![Catatan uji beta](screenshots/P1_02_catatan_uji_beta.png)

Versi aplikasi pada App info menunjukkan `1.1.0` :

![Versi aplikasi 1.1.0](screenshots/P1_03_versi_aplikasi_1_1_0.png)

## Checklist

- [Berhasil] `flutter analyze` bersih
- [Berhasil] `flutter test` semua lulus
- [Berhasil] Build AAB dan APK rilis
- [Berhasil] APK terinstal dan dijalankan pada emulator Medium_Phone
- [Berhasil] Semua screenshot ada di `screenshots/`
- [Berhasil] `README.md` dan `docs/release-report.md` tersedia
- [Berhasil] Event Analytics tercatat pada jalur cadangan lokal
- [Tidak tersedia] Dashboard Crashlytics dan Analytics karena Firebase belum dikonfigurasi
- [Tidak tersedia] Play Console dan Firebase App Distribution pada sesi ini
- [Berhasil] Tidak ada `build/`, `.dart_tool/`, atau `.gradle/` yang disiapkan untuk commit