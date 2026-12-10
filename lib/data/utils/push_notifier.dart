import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http;

import 'app_log.dart';

/// Pemanggil pengirim push Cloudflare Worker (D-29).
///
/// Setelah moment disimpan / reaksi dikirim, aplikasi memberi tahu
/// Worker; Worker yang mengirim FCM ke pasangan (server key tidak
/// pernah ada di APK). Kegagalan di sini tidak boleh mengganggu alur
/// utama: semua error ditelan dan dicatat.
///
/// [pushEndpoint] diisi URL hasil `wrangler deploy` + `/notify`
/// (lihat cloudflare/README.md). Selama masih placeholder, pemanggilan
/// dilewati diam-diam.
class PushNotifier {
  PushNotifier._();

  static const String pushEndpoint =
      'https://ourspace-push.pashya-mahesa.workers.dev/notify';

  static bool get isConfigured => !pushEndpoint.contains('GANTI-SUBDOMAIN');

  static void notifyMoment({
    required String coupleId,
    required String caption,
    String? mood,
    String? photoBase64,
  }) {
    unawaited(() async {
      final thumb =
          photoBase64 == null ? null : await _makeThumbnail(photoBase64);
      await _notify({
        'coupleId': coupleId,
        'type': 'moment_updated',
        'caption': caption,
        'mood': mood ?? '',
        if (thumb != null) 'thumb': thumb,
      });
    }());
  }

  /// Thumbnail sangat kecil agar muat di payload data FCM (maks ±4 KB
  /// total). Widget 4x2 kecil, jadi 64-120px kualitas rendah cukup;
  /// foto penuh tetap dimuat saat aplikasi dibuka.
  static Future<String?> _makeThumbnail(String photoBase64) async {
    try {
      final bytes = base64Decode(photoBase64.replaceAll(RegExp(r'\s+'), ''));
      for (final (size, quality) in [(120, 40), (96, 32), (72, 26), (56, 20)]) {
        final out = await FlutterImageCompress.compressWithList(
          bytes,
          minWidth: size,
          minHeight: size,
          quality: quality,
        );
        final encoded = base64Encode(out);
        if (encoded.length <= 3000) return encoded;
      }
    } catch (e) {
      AppLog.error('Push', 'thumbnail gagal', e);
    }
    return null;
  }

  static void notifyReaction({required String coupleId, required String tag}) {
    unawaited(_notify({
      'coupleId': coupleId,
      'type': 'reaction',
      'tag': tag,
    }));
  }

  static Future<void> _notify(Map<String, String> payload) async {
    if (!isConfigured) return;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final idToken = await user.getIdToken();
      if (idToken == null) return;
      final response = await http
          .post(
            Uri.parse(pushEndpoint),
            headers: {
              'authorization': 'Bearer $idToken',
              'content-type': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        AppLog.error(
            'Push', 'Worker menolak: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      AppLog.error('Push', 'notify gagal', e);
    }
  }
}
