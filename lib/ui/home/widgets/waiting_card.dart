import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../../theme/app_theme.dart';

class WaitingCard extends StatelessWidget {
  final String inviteCode;
  const WaitingCard({super.key, required this.inviteCode});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.favorite_border, color: AppColors.accent, size: 16),
            const SizedBox(width: 8),
            Text('Menunggu Pasangan Bergabung',
                style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
          ]),
          const SizedBox(height: 8),
          Text('Bagikan kode ini ke pasanganmu:',
              style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 12),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(12)),
              child: Text(inviteCode,
                  style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 3, color: AppColors.accent)),
            ),
            const Spacer(),
            FilledButton.icon(
              icon: const Icon(Icons.share_rounded, size: 14, color: AppColors.bg),
              label: Text('Bagikan', style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.bg, fontWeight: FontWeight.w600)),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: () => SharePlus.instance.share(ShareParams(
                text: 'Yuk gabung di ruang privat kita di OurSpace! Kode: $inviteCode',
                subject: 'Undangan OurSpace',
              )),
            ),
          ]),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════
// HERO CARD PARTNER
// ═══════════════════════════════════════
