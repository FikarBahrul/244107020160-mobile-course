# Release Report Week 14 - Deployment dan Monitoring

## 1. Kandidat rilis

| Item | Nilai |
|---|---|
| Nama aplikasi | Offline Notes AI |
| Package Android | `com.example.week14_deployment_monitoring` |
| Versi aplikasi | `1.1.0` |
| Build number | `3` |
| Versi pubspec | `1.1.0+3` |
| Tag yang direncanakan | `v1.1.0` |
| Commit kandidat | Belum dibuat pada sesi ini, menunggu push pengguna |
| Commit dasar | `be7fdf9` Jobsheet 13 |

Build number dinaikkan dari `2` menjadi `3` karena ini adalah kandidat unggahan
baru. Nama versi naik dari `1.0.1` menjadi `1.1.0` karena ada penambahan
telemetry untuk kebutuhan pengujian beta.

## 2. Pemeriksaan dan artefak

```text
flutter pub get                                    => berhasil
dart format --output=none --set-exit-if-changed .  => 0 file berubah
flutter analyze --fatal-infos                      => No issues found
flutter test --coverage                            => 40 test lulus
flutter build appbundle --release                  => app-release.aab 52.54 MB
flutter build apk --release                        => app-release.apk 52.76 MB
```

Cakupan baris : 49.82 persen.

| Berkas | Ukuran | SHA256 |
|---|---|---|
| `app-release.aab` | 52.54 MB | `a04eeaed8e33fc81403a373756c69ca2259c577cea3ac49fbbac42ea0fcb89c6` |
| `app-release.apk` | 52.76 MB | `bd6e5e03a5bdd3ac5e5ea9d9df90b956b00b5d24d1b89b0640135ade8421af2e` |

Bukti lengkap ada di `docs/evidence/`.

## 3. Distribusi

Play Console dan Firebase App Distribution tidak tersedia pada sesi ini. Jalur
alternatif yang benar-benar dilakukan adalah instalasi privat melalui ADB pada
emulator Medium_Phone. Langkahnya :

```text
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell monkey -p com.example.week14_deployment_monitoring \
  -c android.intent.category.LAUNCHER 1
```

Hasil instalasi : berhasil. Aplikasi menampilkan halaman Offline Notes, versi
`1.1.0` terlihat pada App info, dan satu catatan uji berhasil dibuat.

Keterbatasan : belum ada tester eksternal, belum ada tautan opt-in, dan build
belum melalui track Internal testing Google Play. Distribusi ini hanya bukti
instalasi pada perangkat uji.

## 4. Crashlytics dan Analytics

Dependency yang ditambahkan :

| Paket | Versi |
|---|---|
| `firebase_core` | 5.2.0 |
| `firebase_analytics` | 13.1.0 |
| `firebase_crashlytics` | 6.1.0 |

Kode telemetry ada di `lib/core/telemetry.dart`. Inisialisasi dipanggil dari
`main()` setelah `WidgetsFlutterBinding.ensureInitialized()`. Penanganan error
memakai `FlutterError.onError` dan `PlatformDispatcher.instance.onError` sesuai
Jobsheet 14.

Event Analytics yang dipakai :

| Nama event | Parameter | Kapan dicatat |
|---|---|---|
| `beta_app_opened` | `screen_name : home` | Setelah frame pertama aplikasi |

Event ini tidak memuat email, token, isi catatan, atau pengenal pribadi.

### Keterbatasan konfigurasi Firebase

Project Firebase dan berkas `google-services.json` tidak tersedia. Karena itu
`Firebase.initializeApp()` gagal dan telemetry memakai jalur cadangan, yaitu
mencatat event ke log perangkat. Bukti logcat :

```text
TELEMETRY_FIREBASE_UNAVAILABLE PlatformException(Exception,
  java.lang.Exception: Failed to load FirebaseOptions from resource.
TELEMETRY_EVENT name=beta_app_opened parameters={screen_name: home}
```

Dashboard Crashlytics dan Analytics belum diverifikasi karena layanan belum
terhubung. Tidak ada bukti dashboard yang dibuat atau dikarang.

Untuk menguji jalur non-fatal saat Firebase sudah tersedia, build dapat
dijalankan dengan :

```text
flutter run --dart-define=SEND_TEST_CRASH=true
```

Flag tersebut memanggil `Telemetry.recordNonFatal` satu kali. Pada sesi ini
jalur tersebut belum dikirim ke Crashlytics karena Firebase belum aktif.

## 5. Temuan dan keputusan

| Temuan | Dampak | Tindakan |
|---|---|---|
| Firebase belum dikonfigurasi | Crashlytics dan Analytics hanya mencatat lokal | Tahan perluasan beta sampai project Firebase tersedia |
| Build rilis masih memakai debug signing | Belum layak untuk distribusi publik | Buat keystore rilis dan signing config sebelum publikasi |
| Belum ada tester eksternal | Umpan balik penggunaan belum terkumpul | Undang tester setelah jalur distribusi disiapkan |
| Play Console tidak tersedia | Track Internal testing belum dipakai | Gunakan Firebase App Distribution atau ADB untuk uji privat |

Keputusan : build ini layak dipakai untuk uji internal pada perangkat sendiri,
tetapi belum layak diperluas ke tester eksternal. Perluasan ditahan sampai
Firebase terhubung, signing rilis disiapkan, dan dashboard telemetry dapat
diperiksa.

## 6. Langkah berikutnya

1. Buat project Firebase Android dan jalankan `flutterfire configure`.
2. Tambahkan `google-services.json` dan plugin Google Services pada Android.
3. Verifikasi event `beta_app_opened` serta satu non-fatal di dashboard.
4. Siapkan keystore rilis dan signing config.
5. Undang tester melalui Firebase App Distribution atau Play Console Internal testing.
6. Kumpulkan laporan tester, periksa crash-free users/sessions, lalu putuskan
   apakah rilis dilanjutkan.

## 7. Penggunaan AI

Tidak ada log mentah berisi kredensial atau data pribadi yang dikirim ke AI.
Analisis pada sesi ini dilakukan dengan memeriksa kode, hasil test, logcat, dan
dokumentasi resmi. Saran atau hipotesis dari AI, jika dipakai, harus diverifikasi
dengan reproduksi pada perangkat dan pemeriksaan kode.

## 8. Refleksi

### Bukti sebelum memperluas distribusi

Diperlukan hasil analisis dan test yang lulus, AAB dengan versi yang jelas,
instalasi pada perangkat uji, event Analytics yang terverifikasi, laporan crash
yang dapat dibaca, serta catatan tester. Data agregat saja tidak cukup tanpa
reproduksi masalah.

### Dasar menahan atau melanjutkan rilis

Rilis ditahan jika masalah menyentuh alur utama, crash berdampak pada banyak
pengguna, atau telemetry belum dapat diverifikasi. Rilis dilanjutkan jika alur
utama stabil, tidak ada crash baru yang serius, dan umpan balik tester dapat
ditindaklanjuti.

### Data yang tidak perlu dikirim ke monitoring

Isi catatan, email, token, ID pengguna, URL privat, dan data formulir tidak
perlu dikirim. Event cukup mencatat nama aksi dan nama layar yang tidak
mengungkap identitas.