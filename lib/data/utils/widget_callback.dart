import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';
import '../firestore_collections.dart';
import '../repository/reaction_repository.dart';
import 'app_log.dart';

/// Callback latar tombol reaksi cepat di widget (home_widget
/// interactivity). Berjalan di isolate latar tanpa membuka aplikasi:
/// ketuk tag di widget -> reaksi terkirim ke pasangan + push.
@pragma('vm:entry-point')
Future<void> widgetInteractivityCallback(Uri? uri) async {
  if (uri == null || uri.host != 'reaction') return;
  final tag = uri.queryParameters['tag'];
  if (tag == null || tag.isEmpty) return;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection(FirestoreCollections.users)
        .doc(user.uid)
        .get();
    final coupleId = doc.data()?['coupleId'] as String?;
    if (coupleId == null || coupleId.isEmpty) return;
    await ReactionRepository().sendReaction(
      coupleId: coupleId,
      uid: user.uid,
      tag: tag,
    );
    AppLog.info('Widget', 'Reaksi cepat terkirim dari widget: $tag');
  } catch (e) {
    AppLog.error('Widget', 'Reaksi cepat dari widget gagal', e);
  }
}
