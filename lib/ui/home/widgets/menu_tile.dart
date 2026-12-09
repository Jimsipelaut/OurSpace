import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/app_theme.dart';

// ═══════════════════════════════════════
// MENU TILE
// ═══════════════════════════════════════
class MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;
  const MenuTile({super.key, required this.icon, required this.label, required this.onTap, this.destructive = false});

  @override
  Widget build(BuildContext context) {
    final color = destructive ? Colors.redAccent : AppColors.text;
    return ListTile(
      leading: Icon(icon, color: destructive ? Colors.redAccent : AppColors.accent, size: 22),
      title: Text(label, style: GoogleFonts.dmSans(color: color, fontSize: 15)),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
