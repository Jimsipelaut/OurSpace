import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';
import '../firestore_collections.dart';
import 'app_log.dart';

/// Handler pesan FCM saat aplikasi di latar belakang / ditutup.
///
/// Hanya boleh memproses payload data ringan. Bila pengirim (Cloud
/// Function `notifyPartnerOnMoment`, lihat firebase/functions/)
/// menyertakan caption/mood, widget homescreen langsung disegarkan
/// dari sini — tanpa membuka aplikasi dan tanpa membaca Firestore
/// (isolate latar tidak membawa sesi login yang bisa diandalkan).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  final data = message.data;
  if (data['type'] == 'reaction') {
    try {
      final tag = data['tag'];
      if (tag != null && tag.isNotEmpty) {
        await HomeWidget.saveWidgetData<String>('partner_reaction_tag', tag);
        await HomeWidget.updateWidget(
          name: 'PufluvWidgetProvider',
          androidName: 'PufluvWidgetProvider',
          qualifiedAndroidName: 'com.pufluv.app.PufluvWidgetProvider',
        );
      }
    } catch (e) {
      AppLog.error('FCM', 'Background reaction handler gagal', e);
    }
    return;
  }
  if (data['type'] != 'moment_updated') return;

  try {
    final caption = data['caption'];
    if (caption != null && caption.isNotEmpty) {
      await HomeWidget.saveWidgetData<String>('partner_caption', caption);
    }
    final mood = data['mood'];
    if (mood != null) {
      await HomeWidget.saveWidgetData<String>(
        'partner_mood_emoji',
        mood.isEmpty ? null : mood,
      );
    }
    // Foto ikut live lewat thumbnail kecil di payload push: tulis ke
    // file widget yang sama seperti WidgetSyncManager, foto penuh
    // menyusul saat aplikasi dibuka.
    final thumb = data['thumb'];
    if (thumb != null && thumb.isNotEmpty) {
      final dir = await getApplicationSupportDirectory();
      final file = File('${dir.path}/partner_moment_widget.jpg');
      await file.writeAsBytes(base64Decode(thumb), flush: true);
      await HomeWidget.saveWidgetData<String>(
          'partner_image_path', file.absolute.path);
    }
    await HomeWidget.saveWidgetData<String>('partner_time_ago', 'Baru saja');
    await HomeWidget.updateWidget(
      name: 'PufluvWidgetProvider',
      androidName: 'PufluvWidgetProvider',
      qualifiedAndroidName: 'com.pufluv.app.PufluvWidgetProvider',
    );
  } catch (e) {
    AppLog.error('FCM', 'Background handler gagal', e);
  }
}

/// Fondasi FCM sisi klien (Batch 2):
/// - meminta izin notifikasi,
/// - mengambil token perangkat dan menyimpannya ke `users/{uid}.fcmToken`
///   (field ini sudah diizinkan Security Rules D-24),
/// - menyegarkan token otomatis saat FCM menggantinya.
///
/// Saat aplikasi di foreground, UI tidak bergantung pada push:
/// stream Firestore di HomeProvider sudah realtime dan widget
/// disinkronkan dari sana. Push berperan saat aplikasi ditutup —
/// itulah celah latensi widget yang ditutup batch ini.
///
/// PENGIRIMAN push tidak bisa dilakukan antar-klien secara aman;
/// sisi pengirim disiapkan sebagai Cloud Function opsional di
/// `firebase/functions/` (butuh plan Blaze — lihat
/// docs/BATCH2-FCM-AND-DEMO.md sebelum mengaktifkannya).
class FcmService {
  FcmService._();

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await syncTokenForCurrentUser();
      messaging.onTokenRefresh.listen((_) => syncTokenForCurrentUser());
    } catch (e) {
      AppLog.error('FCM', 'initialize gagal', e);
    }
  }

  /// Simpan/segarkan token perangkat milik user yang sedang login.
  /// Aman dipanggil berulang kali (setelah login, register, atau
  /// saat aplikasi dibuka dengan sesi yang masih tersimpan).
  static Future<void> syncTokenForCurrentUser() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      // set+merge, bukan update: update gagal bila dokumen belum ada
      // dan kegagalannya dulu tertelan diam-diam (0/17 user punya token).
      await FirebaseFirestore.instance
          .collection(FirestoreCollections.users)
          .doc(user.uid)
          .set({'fcmToken': token}, SetOptions(merge: true));
      AppLog.info('FCM', 'fcmToken tersimpan untuk ${user.uid}');
    } catch (e) {
      // Dokumen user belum ada / sedang offline: token akan dicoba
      // lagi pada initialize() berikutnya. Jangan ganggu alur login.
      AppLog.error('FCM', 'syncTokenForCurrentUser gagal', e);
    }
  }
}
