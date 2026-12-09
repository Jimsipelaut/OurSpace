# Perbaikan Pra-Pameran (D-24)

> **Catatan migrasi (9 Desember 2026):** OurSpace adalah kelanjutan project Puvluf. Repository ini dimigrasikan dari `Jimsipelaut/PUFLUV-APPS` dengan seluruh histori commit yang utuh; catatan historis di bawah ini tetap merujuk nama Puvluf sesuai konteks waktunya.

Catatan perubahan dari audit menyeluruh PUFLUV-APPS menjelang pameran
mata kuliah Digital Kreatif (HIMSI). Keputusan ini melengkapi
`docs/DECISIONS.md` sebagai D-24.

## Yang diperbaiki

1. **Kode undangan kriptografis** — `_generateInviteCode()` di
   `lib/data/repository/couple_repository.dart` kini memakai
   `Random.secure()` (sebelumnya `Random()`). Kode undangan adalah
   satu-satunya kunci masuk Couple Space, jadi sumber acaknya tidak
   boleh bisa ditebak.

2. **Security Rules diperketat** (`firebase/firestore.rules`):
   - Skema dokumen dikunci dengan `keys().hasOnly(...)` persis field
     model: `users`, `couples` (create), `moments`, `importantDates`,
     `reactions`. Field liar dari klien tidak lagi bisa diselipkan.
   - Validasi tipe & ukuran ditambah: `mood` (string ≤ 32 atau null),
     `updatedAt`/`createdAt` wajib timestamp, `inviteCode` wajib
     string 6 karakter, nama ≤ 100, email ≤ 254, tag reaksi 1–16.
   - Batas foto moment diselaraskan ke D-03: ≤ 560.000 karakter
     Base64 (400 KB biner ≈ 533rb karakter, plus margin aman;
     sebelumnya 600.000).
   - Regex tanggal kini memvalidasi rentang bulan (01–12) dan hari
     (01–31); sebelumnya `2026-99-99` lolos.
   - Aturan BR-01 "satu user satu couple" kini ditegakkan juga di
     Rules, bukan hanya di transaksi klien: create couple dan join
     hanya lolos bila dokumen `users/{uid}` penulis berakhir menunjuk
     couple tersebut (`getAfter`), persis seperti yang dilakukan
     transaksi atomik di `CoupleRepository`. Risiko yang sebelumnya
     "diterima" di `docs/06-data-model.md` kini tertutup.

3. **Adaptive icon profesional** — sebelumnya hanya ada
   `ic_launcher.png` raster gaya lama. Kini ditambah:
   - `res/mipmap-anydpi-v26/ic_launcher.xml` — adaptive icon dengan
     layer background/foreground + `monochrome` untuk themed icons
     Android 13+.
   - `res/drawable/ic_launcher_foreground.xml` — vektor dua cincin
     sand (`#E6D3C3`) yang saling mengait dengan titik temu di
     tengah: dua orang, satu ruang privat. Seluruh gambar di zona
     aman tengah 66dp.
   - `res/values/ic_launcher_colors.xml` — latar `#0E1014`
     (Luxury Dark). PNG lama tetap dipakai perangkat di bawah API 26.

4. **Perapihan rilis** — `pubspec.yaml`: versi `0.1.0` →
   `1.0.0+1`, deskripsi template "A new Flutter project." diganti
   deskripsi Puvluf yang sebenarnya.

5. **README diselaraskan ke kode** — struktur proyek kini menyebut
   `splash/` hanya berisi SplashScreen (tidak ada SplashProvider)
   dan `theme/` berisi `app_theme.dart` + `app_widgets.dart`
   (bukan file AppColors/AppText terpisah).

## Cara memverifikasi

- `flutter analyze` dan `flutter test` harus tetap bersih/lulus
  (perubahan Dart hanya satu baris `Random.secure()`).
- Deploy rules ke Firebase project staging/demo terlebih dahulu,
  lalu ulangi 5 skenario Definition of Done di
  `docs/02-mvp-and-priorities.md` pada dua perangkat — terutama
  skenario 1 (create + join couple), karena rules create/join
  sekarang memeriksa `getAfter` dokumen user.
- Pasang APK di perangkat Android 8+ dan periksa ikon di launcher:
  bentuk mask lingkaran/kotak membulat harus memotong latar gelap
  dengan bersih dan dua cincin tetap utuh di tengah.

## Belum dikerjakan (sengaja, di luar batch ini)

- Mode demo pameran (masuk data contoh tanpa registrasi).
- FCM untuk menyegarkan widget seketika saat moment pasangan berubah.
- Reaksi langsung dari widget tanpa membuka aplikasi.
- Keluarga widget ukuran lain (2x2, 4x1, 4x4).
- Memecah `home_screen.dart` (43 KB) menjadi beberapa file widget.
- `lib/firebase_options.dart` tetap ter-commit (konfigurasi Firebase
  Android memang bukan rahasia; yang wajib adalah membatasi API key
  per aplikasi di Google Cloud Console). Komentar "sudah di-cover
  .gitignore" di file itu tidak akurat — file ini tidak ada di
  `.gitignore`.
