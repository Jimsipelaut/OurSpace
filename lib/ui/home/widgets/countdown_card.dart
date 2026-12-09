import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../home_provider.dart';
import '../../../data/model/important_date_model.dart';
import '../../theme/app_theme.dart';

class CountdownCard extends StatelessWidget {
  final HomeProvider hp;
  final DateTime now;
  final String Function(String) formatDate;
  final String Function(DateTime) liveCountdown;
  final VoidCallback onTap;

  const CountdownCard({
    super.key,
    required this.hp,
    required this.now,
    required this.formatDate,
    required this.liveCountdown,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final upcoming = hp.dates.where((d) => d.daysUntil(now) >= 0).toList()
      ..sort((a, b) => a.daysUntil(now).compareTo(b.daysUntil(now)));
    final nearest = upcoming.isNotEmpty ? upcoming.first : null;
    final others = upcoming.length > 1 ? upcoming.sublist(1, upcoming.length > 4 ? 4 : upcoming.length) : <ImportantDateModel>[];
    final nearestDays = nearest != null ? nearest.daysUntil(now) : -1;
    final isToday = nearestDays == 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (nearest != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nearest.title.toUpperCase(),
                          style: GoogleFonts.dmSans(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.8,
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          formatDate(nearest.date),
                          style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.muted),
                        ),
                        if (isToday) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text('🎉 Hari ini!',
                                style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.accent, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (isToday)
                        Text(
                          liveCountdown(_parseDate(nearest.date)),
                          style: GoogleFonts.fraunces(
                            fontSize: 28,
                            height: 1,
                            fontWeight: FontWeight.w400,
                            color: AppColors.accent,
                          ),
                        )
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$nearestDays',
                              style: GoogleFonts.fraunces(
                                fontSize: 56,
                                height: 0.9,
                                fontWeight: FontWeight.w400,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text('hari lagi',
                                style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textSoft)),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('TANGGAL PENTING',
                      style: GoogleFonts.dmSans(fontSize: 10, letterSpacing: 2.4, fontWeight: FontWeight.w700, color: AppColors.accent)),
                  Text('Belum ada', style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.muted)),
                ],
              ),
            ],

            if (others.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(height: 1, color: Colors.white.withValues(alpha: 0.07)),
              const SizedBox(height: 10),
              ...others.map((item) {
                final d = item.daysUntil(now);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(width: 5, height: 5, decoration: BoxDecoration(color: AppColors.muted.withValues(alpha: 0.5), shape: BoxShape.circle)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(item.title, style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.text))),
                      Text(d == 0 ? 'Hari ini' : '$d hari',
                          style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                );
              }),
            ],

            if (nearest == null) ...[
              const SizedBox(height: 14),
              GestureDetector(
                onTap: onTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.add, color: AppColors.accent, size: 16),
                    const SizedBox(width: 6),
                    Text('Tambah tanggal penting',
                        style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.accent, fontWeight: FontWeight.w500)),
                  ]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  DateTime _parseDate(String s) {
    try {
      return DateFormat('yyyy-MM-dd').parseStrict(s);
    } catch (_) {
      return DateTime.now();
    }
  }
}

// ═══════════════════════════════════════
// MY MOMENT CARD
// ═══════════════════════════════════════
