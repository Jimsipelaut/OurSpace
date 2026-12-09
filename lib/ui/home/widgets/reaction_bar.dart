import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../home_provider.dart';
import '../../theme/app_theme.dart';

class ReactionBar extends StatelessWidget {
  final HomeProvider hp;
  final String? lastReactedTag;
  final Future<void> Function(String) onReact;
  final VoidCallback onEditTags;

  const ReactionBar({
    super.key,
    required this.hp,
    required this.lastReactedTag,
    required this.onReact,
    required this.onEditTags,
  });

  @override
  Widget build(BuildContext context) {
    final tags = hp.reactionTags;
    final myReaction = hp.myReaction?.tag;

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ...tags.map((tag) {
            final selected = myReaction == tag;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ReactionChip(
                tag: tag,
                selected: selected,
                onTap: () => onReact(tag),
              ),
            );
          }),
          GestureDetector(
            onTap: onEditTags,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.6)),
              ),
              child: const Icon(Icons.add, color: AppColors.accent, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class ReactionChip extends StatefulWidget {
  final String tag;
  final bool selected;
  final VoidCallback onTap;
  const ReactionChip({super.key, required this.tag, required this.selected, required this.onTap});

  @override
  State<ReactionChip> createState() => ReactionChipState();
}

class ReactionChipState extends State<ReactionChip> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _scale = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.18), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.18, end: 0.95), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: GestureDetector(
        onTap: () {
          _ctrl.forward(from: 0);
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: widget.selected ? AppColors.accent.withValues(alpha: 0.15) : Colors.transparent,
            border: Border.all(
              color: widget.selected ? AppColors.accent : Colors.white.withValues(alpha: 0.15),
            ),
          ),
          child: Text(
            widget.tag,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: widget.selected ? FontWeight.w600 : FontWeight.normal,
              color: widget.selected ? AppColors.accent : AppColors.text,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// COUNTDOWN CARD
// ═══════════════════════════════════════
