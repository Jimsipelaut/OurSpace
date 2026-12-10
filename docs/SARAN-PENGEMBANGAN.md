# Saran Pengembangan OurSpace

Dokumen ini mencatat celah yang **sengaja belum dikerjakan** karena
keterbatasan budget (prinsip Rp0, D-02/D-03), beserta jalur
pengembangannya bila budget tersedia. Ditulis untuk bahan presentasi
pameran: keterbatasan disampaikan sebagai trade-off yang disadari,
bukan kekurangan yang disembunyikan.

## 1. Widget & notifikasi live end-to-end (sedang dikerjakan, D-29)

**Kondisi sekarang.** Fondasi FCM sudah terpasang di aplikasi
(`firebase_messaging`, token tersimpan di `users/{uid}.fcmToken`,
background handler me-refresh widget dari payload `moment_updated`).
Yang belum ada adalah **pengirim** push-nya: saat pasangan mengganti
moment, belum ada server yang mengirim notifikasi ke HP satunya.
Akibatnya widget home screen baru ter-update saat aplikasi dibuka.

**Kenapa belum dikerjakan.** Pengirim resmi yang disiapkan
(Cloud Function di `firebase/functions/`) membutuhkan Firebase
**Blaze** (paket berbayar), yang melanggar batas Rp0 proyek ini.
Menanam FCM server key di dalam APK bukan pilihan karena key itu
akan bisa diekstrak siapa pun dari file APK publik.

**Jalur pengembangan (berurutan dari termurah):**

1. **Cloudflare Worker sebagai pengirim (gratis) — DIPILIH & DIBANGUN
   (D-29, 10 Des 2026).** Kode Worker di `cloudflare/`, pemanggil di
   `lib/data/utils/push_notifier.dart`. Tinggal deploy: akun
   Cloudflare gratis + secret service account + isi endpoint,
   lalu uji dua HP. Kuota gratis 100 ribu request/hari. Tetap Rp0,
   tanpa Blaze. Alternatif migrasi Supabase dipertimbangkan dan
   ditolak untuk sekarang: terlalu besar menjelang pameran dan
   widget Android tetap membutuhkan FCM.
2. **WorkManager polling 15 menit (gratis, di perangkat).** Cadangan
   bila push gagal: aplikasi memeriksa moment pasangan secara berkala
   di latar belakang dan me-refresh widget. Tidak seketika, tapi
   widget tidak lagi bergantung pada aplikasi dibuka manual.
3. **Cloud Functions (Blaze).** Jalur resmi Firebase bila suatu hari
   proyek beralih ke paket berbayar; kode pengirimnya sudah disiapkan
   di `firebase/functions/` dan tinggal di-deploy.

## 2. Widget masih satu arah dan satu ukuran

Widget 4×2 saat ini hanya menampilkan; reaksi cepat belum bisa
dikirim dari widget, dan belum ada varian ukuran lain (2×2, 4×4).
Pengembangan: callback interaktif `home_widget` untuk tombol reaksi
di widget, lalu keluarga ukuran widget. Murni pekerjaan klien,
tidak butuh budget — hanya antrean prioritas setelah pengirim push.

## 3. Platform lain

Aplikasi saat ini Android dan membutuhkan Google Play Services.
iOS membutuhkan akun Apple Developer berbayar (US$99/tahun) sehingga
ditunda selama prinsip Rp0 berlaku; perangkat Huawei tanpa Play
Services (HMS saja) belum didukung.

## Sudah ditutup

- **Hapus ruang couple** (D-27): member dapat membubarkan ruang
  beserta seluruh isinya (moment, tanggal penting, reaksi, kode
  undangan) dalam satu batch atomik; coupleId kedua member
  dikosongkan. Sebelumnya couples tidak bisa dihapus siapa pun dan
  tidak ada jalan keluar dari ruang.
