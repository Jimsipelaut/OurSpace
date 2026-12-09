import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../home_provider.dart';
import '../../theme/app_theme.dart';

class MyMomentCard extends StatelessWidget {
  final HomeProvider hp;
  final String Function(DateTime) formatTimeAgo;
  final VoidCallback onEdit;

  const MyMomentCard({super.key, required this.hp, required this.formatTimeAgo, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final my = hp.myMoment;
    final cachedBytes = my != null ? hp.getCachedImage(my) : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 68,
              height: 68,
              color: AppColors.surfaceHigh,
              child: cachedBytes != null
                  ? Image.memory(cachedBytes, fit: BoxFit.cover, gaplessPlayback: true)
                  : const Icon(Icons.photo_camera_outlined, color: Color(0xFF5A626E), size: 28),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Moment Kamu',
                  style: GoogleFonts.dmSans(fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w600, color: AppColors.accent),
                ),
                const SizedBox(height: 4),
                Text(
                  my?.caption.isNotEmpty == true ? my!.caption : 'Belum ada moment hari ini',
                  style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.text),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (my != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    formatTimeAgo(my.updatedAt.toDate()),
                    style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onEdit,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: my != null ? AppColors.surfaceHigh : AppColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.6)),
              ),
              child: Text(
                my != null ? 'Ganti' : 'Tambah',
                style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.accent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════
// INVITE BOTTOM SHEET
// ═══════════════════════════════════════
