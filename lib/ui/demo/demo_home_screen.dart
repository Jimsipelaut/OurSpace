import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/app_widgets.dart';

/// Mode Demo OurSpace (Batch 2 / pra-pameran).
///
/// Layar mandiri berisi data contoh — TIDAK terhubung ke Firebase,
/// tidak perlu login, dan tidak menulis apa pun ke server. Tujuannya
/// untuk demo online/pameran: presenter (atau penonton yang menerima
/// APK) bisa merasakan alur NOW / US / CONNECTED dalam hitungan detik.
///
/// Keluar dari mode ini cukup tombol kembali; tidak ada state global
/// yang diubah.
class DemoHomeScreen extends StatefulWidget {
  const DemoHomeScreen({super.key});

  @override
  State<DemoHomeScreen> createState() => _DemoHomeScreenState();
}

class _DemoHomeScreenState extends State<DemoHomeScreen> {
  // Countdown contoh: dihitung relatif dari saat demo dibuka,
  // supaya selalu terlihat "hidup" kapan pun demo dijalankan.
  late final DateTime _target =
      DateTime.now().add(const Duration(days: 23, hours: 4, minutes: 12));
  Timer? _ticker;
  Duration _remaining = Duration.zero;

  String? _sentReaction;
  int _myMomentIndex = 0;

  static const _reactions = <String>[
    'Peluk',
    'Kangen',
    'Semangat',
    'Sayang',
    'Bangga',
    'Hati-hati',
  ];

  static const _myMoments = <(String, String)>[
    ('Baru selesai ngoding buat pameran', 'Lelah'),
    ('Lagi makan siang di kantin', 'Senang'),
    ('Dalam perjalanan pulang', 'Sayang'),
  ];

  @override
  void initState() {
    super.initState();
    _remaining = _target.difference(DateTime.now());
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining = _target.difference(DateTime.now()));
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  void _sendReaction(String tag) {
    setState(() => _sentReaction = tag);
    AppSnack.show(
      context,
      'Reaksi "$tag" terkirim ke pasangan (demo)',
      type: AppSnackType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = _remaining.inDays;
    final clock =
        '${_two(_remaining.inHours % 24)}:${_two(_remaining.inMinutes % 60)}:${_two(_remaining.inSeconds % 60)}';
    final myMoment = _myMoments[_myMomentIndex];

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const AppBrand(),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, size: 18),
            label: const Text('Keluar Demo'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Banner mode demo
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'MODE DEMO — data contoh, tidak terhubung ke server',
                  textAlign: TextAlign.center,
                  style: AppText.body(12,
                      weight: FontWeight.w600, color: AppColors.onAccent),
                ),
              ),
              const SizedBox(height: 20),

              // NOW — hero moment pasangan (contoh)
              Text('SEKARANG • PASANGAN', style: AppText.label()),
              const SizedBox(height: 10),
              Container(
                height: 400,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.surfaceHigh, AppColors.surface],
                  ),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Stack(
                  children: [
                    const Center(
                      child: Icon(Icons.photo_outlined,
                          size: 72, color: AppColors.hint),
                    ),
                    // Mood pill kiri atas (seperti widget D-23)
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text('Senang',
                            style: AppText.body(12,
                                weight: FontWeight.w500)),
                      ),
                    ),
                    // Caption + waktu di bawah dengan scrim
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(20, 36, 20, 18),
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(28)),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.72),
                            ],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Lagi di kampus, habis kelas terakhir',
                                style: AppText.body(17,
                                    weight: FontWeight.w500)),
                            const SizedBox(height: 4),
                            Text('5 mnt lalu',
                                style: AppText.body(12,
                                    color: AppColors.textSoft)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // CONNECTED — reaksi cepat
              Text('BALAS CEPAT', style: AppText.label()),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _reactions.map((tag) {
                  final selected = _sentReaction == tag;
                  return ChoiceChip(
                    label: Text(tag),
                    selected: selected,
                    onSelected: (_) => _sendReaction(tag),
                    labelStyle: AppText.body(13,
                        color: selected
                            ? AppColors.onAccent
                            : AppColors.text),
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.accent,
                    side: const BorderSide(color: AppColors.outline),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // US — countdown tanggal penting (live)
              Text('MENUJU MOMEN PENTING', style: AppText.label()),
              const SizedBox(height: 10),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ANNIVERSARY',
                              style: AppText.label(
                                  color: AppColors.muted)),
                          const SizedBox(height: 6),
                          Text('Hari jadi kami',
                              style:
                                  AppText.body(15, weight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          Text('Berulang tiap tahun',
                              style: AppText.body(12,
                                  color: AppColors.muted)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('$days',
                            style: AppText.display(40,
                                color: AppColors.accent)),
                        Text('hari lagi • $clock',
                            style: AppText.body(12,
                                color: AppColors.muted)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Moment saya (bisa diganti-ganti secara lokal)
              Text('MOMENT SAYA', style: AppText.label()),
              const SizedBox(height: 10),
              AppCard(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const Icon(Icons.photo_camera_outlined,
                        color: AppColors.accent, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(myMoment.$1,
                              style: AppText.body(14,
                                  weight: FontWeight.w500)),
                          Text('Mood: ${myMoment.$2}',
                              style: AppText.body(12,
                                  color: AppColors.muted)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _myMomentIndex =
                          (_myMomentIndex + 1) % _myMoments.length),
                      child: const Text('Ganti'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Pratinjau widget 4x2 (daya jual utama konsep)
              Text('PRATINJAU WIDGET HOMESCREEN 4×2',
                  style: AppText.label()),
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 2 / 1,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.surfaceHigh, AppColors.surface],
                    ),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text('Senang',
                              style: AppText.body(11,
                                  weight: FontWeight.w500)),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text('$days hari lagi',
                              style: AppText.body(11,
                                  weight: FontWeight.w500)),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Lagi di kampus, habis kelas terakhir',
                                style: AppText.body(13,
                                    weight: FontWeight.w500)),
                            Text('5 mnt lalu',
                                style: AppText.body(11,
                                    color: AppColors.textSoft)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Di perangkat asli, widget ini tampil di homescreen dan '
                'menampilkan moment pasangan tanpa membuka aplikasi.',
                style: AppText.body(12, color: AppColors.muted, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
