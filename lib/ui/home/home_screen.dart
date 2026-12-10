import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:home_widget/home_widget.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../auth/login_screen.dart';
import '../couple/couple_setup_screen.dart';
import '../dates/date_list_screen.dart';
import '../moment/moment_edit_screen.dart';
import 'home_provider.dart';
import 'reaction_tag_bottom_sheet.dart';
import '../theme/app_theme.dart';
import 'widgets/top_bar.dart';
import 'widgets/waiting_card.dart';
import 'widgets/hero_card.dart';
import 'widgets/reaction_bar.dart';
import 'widgets/countdown_card.dart';
import 'widgets/my_moment_card.dart';
import 'widgets/invite_sheet.dart';
import 'widgets/menu_tile.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  late AnimationController _reactionRippleCtrl;
  String? _lastReactedTag;

  @override
  void initState() {
    super.initState();
    _reactionRippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _initHomeData());
    _listenWidgetDeepLink();
  }

  StreamSubscription<Uri?>? _widgetClickSub;

  /// Tombol "+ Moment" di widget: langsung buka layar ganti moment,
  /// tanpa mampir Home. Berlaku untuk cold start maupun aplikasi
  /// yang sudah berjalan di latar.
  void _listenWidgetDeepLink() {
    HomeWidget.initiallyLaunchedFromHomeWidget().then((uri) {
      if (uri?.host == 'moment-edit') _openMomentEdit();
    });
    _widgetClickSub = HomeWidget.widgetClicked.listen((uri) {
      if (uri?.host == 'moment-edit') _openMomentEdit();
    });
  }

  void _openMomentEdit() {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MomentEditScreen()),
    );
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    _clockTimer?.cancel();
    _reactionRippleCtrl.dispose();
    super.dispose();
  }

  void _initHomeData() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user;
    if (user != null) {
      Provider.of<HomeProvider>(context, listen: false).initialize(
        userId: user.uid,
        coupleId: user.coupleId,
      );
    }
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = _now.difference(dt);
    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  String _formatDate(String dateStr) {
    try {
      final p = DateFormat('yyyy-MM-dd').parseStrict(dateStr);
      return DateFormat('d MMMM yyyy', 'id_ID').format(p);
    } catch (_) {
      return dateStr;
    }
  }

  String _liveCountdown(DateTime targetDate) {
    final end = DateTime(targetDate.year, targetDate.month, targetDate.day, 23, 59, 59);
    final diff = end.difference(_now);
    if (diff.isNegative) return '00:00:00';
    final h = diff.inHours.toString().padLeft(2, '0');
    final m = (diff.inMinutes % 60).toString().padLeft(2, '0');
    final s = (diff.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    final hp = Provider.of<HomeProvider>(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: hp.isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
              : RefreshIndicator(
                  color: AppColors.accent,
                  backgroundColor: AppColors.surface,
                  onRefresh: () async => hp.initialize(
                    userId: user.uid,
                    coupleId: user.coupleId,
                  ),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      // TOP BAR
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 16, 0),
                          child: TopBar(
                            hp: hp,
                            onMenu: () => _showMenu(context, auth, hp),
                            onInvite: () => _showInvite(context, hp.couple?.inviteCode ?? ''),
                          ),
                        ),
                      ),

                      // WAITING CARD
                      if (hp.couple != null && !hp.couple!.isFull)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                            child: WaitingCard(inviteCode: hp.couple!.inviteCode),
                          ),
                        ),

                      // HERO CARD PARTNER
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                          child: HeroCard(
                            hp: hp,
                            now: _now,
                            formatTimeAgo: _formatTimeAgo,
                            onQuickReact: _sendReaction,
                            lastReactedTag: _lastReactedTag,
                            rippleCtrl: _reactionRippleCtrl,
                          ),
                        ),
                      ),

                      // REACTION TAGS
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                          child: ReactionBar(
                            hp: hp,
                            lastReactedTag: _lastReactedTag,
                            onReact: _sendReaction,
                            onEditTags: () => ReactionTagBottomSheet.show(
                              context,
                              currentTags: hp.reactionTags,
                              onSave: (t) async => hp.updateReactionTags(t),
                            ),
                          ),
                        ),
                      ),

                      // COUNTDOWN CARD
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                          child: CountdownCard(
                            hp: hp,
                            now: _now,
                            formatDate: _formatDate,
                            liveCountdown: _liveCountdown,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const DateListScreen()),
                            ),
                          ),
                        ),
                      ),

                      // MY MOMENT CARD
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                          child: MyMomentCard(
                            hp: hp,
                            formatTimeAgo: _formatTimeAgo,
                            onEdit: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const MomentEditScreen()),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _sendReaction(String tag) async {
    final hp = Provider.of<HomeProvider>(context, listen: false);
    setState(() => _lastReactedTag = tag);
    _reactionRippleCtrl.forward(from: 0);
    await hp.sendReaction(tag);
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
          content: Text('Reaksi "$tag" terkirim ke pasangan 💌'),
          duration: const Duration(seconds: 1),
          backgroundColor: AppColors.surface,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ));
    }
  }

  void _showInvite(BuildContext ctx, String code) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => InviteSheet(inviteCode: code),
    );
  }

  void _showMenu(BuildContext ctx, AuthProvider auth, HomeProvider hp) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.muted.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),
              MenuTile(icon: Icons.calendar_month, label: 'Daftar Tanggal Penting', onTap: () {
                Navigator.pop(sheetCtx);
                Navigator.of(ctx).push(MaterialPageRoute(builder: (_) => const DateListScreen()));
              }),
              MenuTile(icon: Icons.local_offer_outlined, label: 'Atur Tag Balasan', onTap: () {
                Navigator.pop(sheetCtx);
                ReactionTagBottomSheet.show(ctx, currentTags: hp.reactionTags, onSave: (t) => hp.updateReactionTags(t));
              }),
              if (hp.couple != null)
                MenuTile(icon: Icons.share_outlined, label: 'Bagikan Kode Pasangan', onTap: () {
                  Navigator.pop(sheetCtx);
                  _showInvite(ctx, hp.couple!.inviteCode);
                }),
              if (hp.couple != null)
                MenuTile(icon: Icons.delete_outline, label: 'Hapus Ruang Couple', destructive: true, onTap: () {
                  Navigator.pop(sheetCtx);
                  _confirmDeleteCouple(ctx, auth, hp);
                }),
              const Divider(height: 24, color: AppColors.surfaceHigh),
              MenuTile(icon: Icons.logout, label: 'Keluar dari Akun', destructive: true, onTap: () {
                Navigator.pop(sheetCtx);
                _confirmLogout(ctx, auth);
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteCouple(BuildContext ctx, AuthProvider auth, HomeProvider hp) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Hapus ruang couple?', style: AppFonts.fraunces(color: AppColors.text, fontSize: 22)),
        content: Text(
          'Ruang ini beserta semua moment, tanggal penting, dan reaksi di dalamnya akan dihapus permanen untuk kamu dan pasanganmu. Tindakan ini tidak bisa dibatalkan.',
          style: AppFonts.dmSans(color: AppColors.muted, fontSize: 14),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: Text('Batal', style: AppFonts.dmSans(color: AppColors.muted))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              try {
                await hp.deleteCouple();
                auth.clearCoupleId();
                if (ctx.mounted) {
                  Navigator.of(ctx).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const CoupleSetupScreen()),
                    (_) => false,
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                    content: Text('Gagal menghapus ruang: $e'),
                    backgroundColor: AppColors.surface,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ));
                }
              }
            },
            child: Text('Hapus Permanen', style: AppFonts.dmSans(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext ctx, AuthProvider auth) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Keluar?', style: AppFonts.fraunces(color: AppColors.text, fontSize: 22)),
        content: Text('Semua data tetap aman. Kamu bisa masuk kembali kapan saja.', style: AppFonts.dmSans(color: AppColors.muted, fontSize: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: Text('Batal', style: AppFonts.dmSans(color: AppColors.muted))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              await auth.logout();
              if (ctx.mounted) {
                Navigator.of(ctx).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              }
            },
            child: Text('Keluar', style: AppFonts.dmSans(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════
// TOP BAR
// ═══════════════════════════════════════
