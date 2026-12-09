import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../home_provider.dart';
import '../../theme/app_theme.dart';

class TopBar extends StatelessWidget {
  final HomeProvider hp;
  final VoidCallback onMenu;
  final VoidCallback onInvite;
  const TopBar({super.key, required this.hp, required this.onMenu, required this.onInvite});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'OURSPACE',
          style: GoogleFonts.fraunces(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: 2.0,
            color: AppColors.accent,
          ),
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 24),
          onPressed: onMenu,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════
// WAITING CARD
// ═══════════════════════════════════════
