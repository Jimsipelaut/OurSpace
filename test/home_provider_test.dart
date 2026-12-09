import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puvluf/data/model/couple_model.dart';
import 'package:puvluf/data/model/important_date_model.dart';
import 'package:puvluf/data/model/moment_model.dart';
import 'package:puvluf/data/model/reaction_model.dart';
import 'package:puvluf/data/repository/couple_repository.dart';
import 'package:puvluf/data/repository/date_repository.dart';
import 'package:puvluf/data/repository/moment_repository.dart';
import 'package:puvluf/data/repository/reaction_repository.dart';
import 'package:puvluf/ui/home/home_provider.dart';

// Fake repository manual (tanpa mockito/Firebase): hanya method yang
// dipakai HomeProvider yang diimplementasikan, sisanya noSuchMethod.
class FakeCoupleRepository implements CoupleRepository {
  CoupleModel? couple;
  final coupleController = StreamController<CoupleModel?>.broadcast();
  List<String>? updatedTags;

  @override
  Future<CoupleModel?> getCouple(String coupleId) async => couple;

  @override
  Stream<CoupleModel?> observeCouple(String coupleId) =>
      coupleController.stream;

  @override
  Future<void> updateReactionTags(String coupleId, List<String> tags) async {
    updatedTags = tags;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeMomentRepository implements MomentRepository {
  final controller = StreamController<List<MomentModel>>.broadcast();

  @override
  Stream<List<MomentModel>> observeCoupleMoments({required String coupleId}) =>
      controller.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDateRepository implements DateRepository {
  final controller = StreamController<List<ImportantDateModel>>.broadcast();

  @override
  Stream<List<ImportantDateModel>> observeDates({required String coupleId}) =>
      controller.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeReactionRepository implements ReactionRepository {
  final controller = StreamController<List<ReactionModel>>.broadcast();
  String? sentTag;
  bool failSend = false;

  @override
  Stream<List<ReactionModel>> getReactionsStream(String coupleId) =>
      controller.stream;

  @override
  Future<void> sendReaction({
    required String coupleId,
    required String uid,
    required String tag,
  }) async {
    if (failSend) throw Exception('network');
    sentTag = tag;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CoupleModel makeCouple({List<dynamic>? reactionTags}) => CoupleModel(
      coupleId: 'c1',
      memberA: 'me',
      memberB: 'partner',
      inviteCode: 'ABC123',
      createdAt: Timestamp.fromDate(DateTime(2026, 1, 1)),
      reactionTags: reactionTags,
    );

MomentModel makeMoment(String uid, {String caption = 'halo'}) => MomentModel(
      uid: uid,
      photoBase64: '',
      caption: caption,
      updatedAt: Timestamp.fromDate(DateTime(2026, 12, 9)),
    );

ImportantDateModel makeDate(String id, DateTime date,
        {bool recurring = false}) =>
    ImportantDateModel(
      dateId: id,
      title: 'Tanggal $id',
      date: '${date.year}-${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}',
      recurring: recurring,
      createdAt: Timestamp.fromDate(DateTime(2026, 1, 1)),
    );

void main() {
  late FakeCoupleRepository coupleRepo;
  late FakeMomentRepository momentRepo;
  late FakeDateRepository dateRepo;
  late FakeReactionRepository reactionRepo;
  late HomeProvider provider;

  setUp(() {
    coupleRepo = FakeCoupleRepository()..couple = makeCouple();
    momentRepo = FakeMomentRepository();
    dateRepo = FakeDateRepository();
    reactionRepo = FakeReactionRepository();
    provider = HomeProvider(
      coupleRepository: coupleRepo,
      momentRepository: momentRepo,
      dateRepository: dateRepo,
      reactionRepository: reactionRepo,
    );
  });

  tearDown(() => provider.dispose());

  Future<void> init() async {
    provider.initialize(userId: 'me', coupleId: 'c1');
    // Beri kesempatan _loadCoupleAndSubscribe selesai berlangganan.
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  group('HomeProvider', () {
    test('initialize tanpa coupleId berhenti loading tanpa error', () async {
      provider.initialize(userId: 'me', coupleId: null);
      expect(provider.isLoading, isFalse);
      expect(provider.couple, isNull);
      expect(provider.errorMessage, isNull);
    });

    test('memuat couple dan reactionTags default', () async {
      await init();
      expect(provider.couple?.coupleId, 'c1');
      expect(provider.isLoading, isFalse);
      expect(provider.reactionTags, ['Peluk', 'Kangen', 'Semangat', 'Hati-hati']);
    });

    test('reactionTags kustom dari couple dipakai', () async {
      coupleRepo.couple = makeCouple(reactionTags: ['Sayang', 'Semangat']);
      await init();
      expect(provider.reactionTags, ['Sayang', 'Semangat']);
    });

    test('stream moment membedakan myMoment dan partnerMoment', () async {
      await init();
      momentRepo.controller.add([makeMoment('partner', caption: 'dia')]);
      await Future<void>.delayed(Duration.zero);
      expect(provider.myMoment, isNull);
      expect(provider.partnerMoment?.caption, 'dia');

      momentRepo.controller
          .add([makeMoment('me', caption: 'aku'), makeMoment('partner')]);
      await Future<void>.delayed(Duration.zero);
      expect(provider.myMoment?.caption, 'aku');
      expect(provider.partnerMoment?.uid, 'partner');
    });

    test('nearestDate memilih tanggal mendatang terdekat, abaikan lampau',
        () async {
      await init();
      final now = DateTime.now();
      dateRepo.controller.add([
        makeDate('lampau', now.subtract(const Duration(days: 10))),
        makeDate('jauh', now.add(const Duration(days: 30))),
        makeDate('dekat', now.add(const Duration(days: 5))),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(provider.nearestDate?.dateId, 'dekat');
    });

    test('nearestDate null bila semua tanggal lampau', () async {
      await init();
      dateRepo.controller.add([
        makeDate('lampau', DateTime.now().subtract(const Duration(days: 1))),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(provider.nearestDate, isNull);
    });

    test('reaksi membedakan myReaction dan partnerReaction', () async {
      await init();
      reactionRepo.controller.add([
        ReactionModel(uid: 'partner', tag: 'Kangen', updatedAt: Timestamp.now()),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(provider.myReaction, isNull);
      expect(provider.partnerReaction?.tag, 'Kangen');
    });

    test('sendReaction meneruskan tag ke repository', () async {
      await init();
      await provider.sendReaction('Peluk');
      expect(reactionRepo.sentTag, 'Peluk');
    });

    test('sendReaction gagal tidak melempar error ke UI', () async {
      await init();
      reactionRepo.failSend = true;
      await provider.sendReaction('Peluk'); // tidak boleh throw
      expect(reactionRepo.sentTag, isNull);
    });

    test('updateReactionTags meneruskan ke repository', () async {
      await init();
      await provider.updateReactionTags(['A', 'B']);
      expect(coupleRepo.updatedTags, ['A', 'B']);
    });

    test('live update couple mengganti reactionTags', () async {
      await init();
      coupleRepo.coupleController
          .add(makeCouple(reactionTags: ['Baru']));
      await Future<void>.delayed(Duration.zero);
      expect(provider.reactionTags, ['Baru']);
    });
  });
}
