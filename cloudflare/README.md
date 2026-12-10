# OurSpace push sender (Cloudflare Worker, gratis)

Pengirim push FCM tanpa Blaze (D-29). Paket Workers Free:
100.000 request/hari, tanpa kartu kredit — kebutuhan 2 pengguna
jauh di bawah itu.

## Deploy (sekali saja)

1. Buat akun gratis di dash.cloudflare.com.
2. Firebase Console → project **puvluf** → ⚙ Project settings →
   tab **Service accounts** → **Generate new private key**.
   File JSON yang terunduh adalah kunci server: **jangan** ditempel
   ke chat, jangan di-commit, jangan masuk APK.
3. Dari folder ini:
   ```bash
   npx wrangler login
   npx wrangler secret put FIREBASE_SERVICE_ACCOUNT_JSON
   # tempel SELURUH isi file JSON service account saat diminta
   npx wrangler deploy
   ```
4. Wrangler mencetak URL, misalnya
   `https://ourspace-push.<subdomain>.workers.dev`.
   Isi URL itu + `/notify` ke `pushEndpoint` di
   `lib/data/utils/push_notifier.dart`, lalu build ulang APK.

## Cara kerja

Aplikasi memanggil `POST /notify` dengan Firebase ID token setelah
moment disimpan / reaksi dikirim. Worker memverifikasi token,
memastikan pengirim member couple tersebut, membaca `fcmToken`
pasangan via Firestore REST, lalu mengirim FCM HTTP v1.
Moment dikirim data-only prioritas tinggi agar widget pasangan
tersegar walau aplikasi tertutup; reaksi dikirim sebagai notifikasi.

## Keamanan

- Service account hanya hidup sebagai secret Worker.
- ID token diverifikasi tanda tangan + aud/iss + masa berlaku;
  pengirim tidak bisa berpura-pura jadi member couple lain.
- Endpoint tidak menerima token tujuan dari klien — tujuan selalu
  diturunkan dari dokumen couple di server.
