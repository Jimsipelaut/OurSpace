import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';
import '../../theme/app_theme.dart';

class InviteSheet extends StatelessWidget {
  final String inviteCode;
  const InviteSheet({super.key, required this.inviteCode});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4,
                decoration: BoxDecoration(color: AppColors.muted.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Text('Kode Undangan', style: GoogleFonts.fraunces(fontSize: 22, color: AppColors.text)),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(18)),
              child: Text(
                inviteCode,
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 5, color: AppColors.accent),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 16, color: AppColors.text),
                  label: Text('Salin', style: GoogleFonts.dmSans(color: AppColors.text)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF3B414B)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: inviteCode));
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(const SnackBar(content: Text('Kode disalin!'), duration: Duration(seconds: 1)));
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.share_rounded, size: 16, color: AppColors.bg),
                  label: Text('Bagikan', style: GoogleFonts.dmSans(color: AppColors.bg, fontWeight: FontWeight.w600)),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => SharePlus.instance.share(ShareParams(
                    text: 'Yuk gabung di ruang privat kita di OurSpace! Kode: $inviteCode',
                    subject: 'Undangan OurSpace',
                  )),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
