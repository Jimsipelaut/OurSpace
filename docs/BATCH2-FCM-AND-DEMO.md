# Batch 2 — Mode Demo + Fondasi FCM (D-25)

> **Catatan migrasi (9 Desember 2026):** OurSpace adalah kelanjutan project Puvluf. Repository ini dimigrasikan dari `Jimsipelaut/PUFLUV-APPS` dengan seluruh histori commit yang utuh; catatan historis di bawah ini tetap merujuk nama Puvluf sesuai konteks waktunya.

Kode batch ini disiapkan untuk di-build dan diuji di mesin lokal
pemilik proyek (Flutter SDK tidak tersedia di lingkungan penyiapan).
Status: **belum terverifikasi build** sampai langkah verifikasi di
bawah dijalankan.

## 1. Mode Demo

- File baru: `lib/ui/demo/demo_home_screen.dart`.
- Pintu masuk: tombol **Coba Mode Demo** di layar Login
  (`lib/ui/auth/login_screen.dart`).
- Sifatnya: layar mandiri berisi data contoh. Tidak memanggil
  Firebase, tidak perlu login, tidak menulis apa pun ke server,
  dan tidak mengubah state global. Keluar = tombol kembali /
  "Keluar Demo".
- Isi demo mengikuti tiga pilar: NOW (hero moment pasangan +
  mood pill), CONNECTED (chip reaksi yang bisa diketuk, moment
  saya yang bisa diganti-ganti lokal), US (countdown anniversary
  yang dihitung relatif dari saat demo dibuka dan berjalan live
  per detik), plus pratinjau mock widget homescreen 4×2.

## 2. Fondasi FCM (menyegarkan widget seketika)

Yang sudah disiapkan:

- Dependensi `firebase_messaging: ^16.0.0` di `pubspec.yaml`
  (versi diselaraskan dengan generasi `firebase_core ^5` /
  `cloud_firestore ^7` yang sudah dipakai; bila `flutter pub get`
  menolak, jalankan `flutter pub add firebase_messaging` agar
  resolver memilih versi yang cocok).
- `lib/data/utils/fcm_service.dart`:
  - `firebaseMessagingBackgroundHandler` — handler latar
    (entry-point) yang menyegarkan widget dari payload data
    `moment_updated` (caption + mood) tanpa membuka aplikasi.
  - `FcmService.initialize()` — izin notifikasi + simpan token.
  - `FcmService.syncTokenForCurrentUser()` — simpan/segarkan
    `users/{uid}.fcmToken`; dipanggil dari `main.dart` dan setelah
    login berhasil di `login_screen.dart`.
- Registrasi handler di `lib/main.dart` (kegagalan FCM tidak
  menghalangi aplikasi berjalan).
- Meta-data kanal notifikasi di `AndroidManifest.xml`
  (kanal `puvluf_moment`, ikon & warna notifikasi).
- Security Rules: field `fcmToken` kini diizinkan pada dokumen
  `users` (string ≤ 512) di `firebase/firestore.rules`.
- Pengirim opsional di `firebase/functions/` — Cloud Function
  `notifyPartnerOnMoment`: setiap moment berubah, kirim data
  message ke token pasangan.

### Batasan jujur (penting)

- Pengiriman push **tidak bisa** dilakukan antar-klien secara
  aman. Cloud Functions mensyaratkan plan **Blaze**, yang
  bertentangan dengan keputusan Rp0 (D-02). Karena itu function
  di atas **belum di-deploy** dan batch ini tidak mengubah status
  Rp0 proyek.
- Selama function belum aktif, yang sudah berfungsi: izin
  notifikasi, registrasi token ke Firestore, dan handler latar
  yang siap menerima payload. Rantai ini bisa diuji ujung-ke-ujung
  memakai kiriman tes dari Firebase Console (Messaging → buat
  kampanye/pesan tes ke token yang tersimpan di dokumen user).
- Di foreground, push memang tidak dibutuhkan: stream Firestore
  HomeProvider sudah realtime dan widget disinkronkan dari sana.
  Push menutup celah latensi widget khusus saat aplikasi ditutup.
- Keputusan mengaktifkan Blaze demi function ini adalah keputusan
  pemilik proyek; catat sebagai keputusan baru di
  `docs/DECISIONS.md` bila diambil.

## 3. Langkah verifikasi lokal (VS Code)

```bash
git pull
flutter pub get
flutter analyze
flutter test
```

Lalu:

1. `flutter run` di perangkat fisik → buka aplikasi → pastikan
   tidak ada error FCM di log, dan setelah login periksa dokumen
   `users/{uid}` di Firebase Console: field `fcmToken` terisi.
2. Ketuk **Coba Mode Demo** di layar Login → demo tampil tanpa
   akun; countdown berjalan; chip reaksi merespons; tombol Ganti
   mengubah moment saya; keluar demo kembali ke Login.
3. Deploy rules terbaru: `firebase deploy --only firestore:rules`
   (atau tempel manual via Console) — wajib sebelum menguji
   `fcmToken`, karena rules lama menolak field tersebut.
4. Uji handler latar: kirim pesan tes data dari Firebase Console
   dengan payload `type=moment_updated`, `caption=...`, `mood=...`
   ke token perangkat, dengan aplikasi ditutup → widget harus
   berubah caption/mood-nya.
5. Build rilis: `flutter build apk --release --split-per-abi`.

## 4. Mengaktifkan pengirim (opsional, pasca-pameran)

```bash
# Syarat: project sudah di-upgrade ke Blaze.
cd firebase/functions
npm install
cd ../..
firebase deploy --only functions
```

Setelah deploy, setiap perubahan moment otomatis memicu push ke
pasangan dan widget-nya tersegar seketika.
