/**
 * Pengirim push OurSpace (OPSIONAL — butuh plan Blaze).
 *
 * Trigger: setiap penulisan couples/{cid}/moments/{uid}.
 * Aksi: kirim data message FCM ke token pasangan (users/{partner}.fcmToken)
 * agar widget homescreen pasangan tersegar seketika lewat
 * firebaseMessagingBackgroundHandler di aplikasi.
 *
 * File ini SENGAJA belum di-deploy. Cloud Functions mensyaratkan
 * billing aktif (Blaze), yang bertentangan dengan keputusan Rp0
 * (D-02) selama pameran. Lihat docs/BATCH2-FCM-AND-DEMO.md.
 */
const { onDocumentWritten } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

exports.notifyPartnerOnMoment = onDocumentWritten(
  { document: "couples/{cid}/moments/{uid}", region: "asia-southeast2" },
  async (event) => {
    const { cid, uid } = event.params;
    const db = getFirestore();

    const coupleSnap = await db.doc(`couples/${cid}`).get();
    if (!coupleSnap.exists) return;
    const { memberA, memberB } = coupleSnap.data();
    const partnerUid = uid === memberA ? memberB : memberA;
    if (!partnerUid) return;

    const userSnap = await db.doc(`users/${partnerUid}`).get();
    const token = userSnap.exists ? userSnap.data().fcmToken : null;
    if (!token) return;

    const after =
      event.data && event.data.after.exists ? event.data.after.data() : null;

    await getMessaging().send({
      token,
      data: {
        type: "moment_updated",
        coupleId: cid,
        fromUid: uid,
        caption: after && after.caption ? String(after.caption).slice(0, 120) : "",
        mood: after && after.mood ? String(after.mood) : "",
      },
      android: { priority: "high" },
    });
  }
);
