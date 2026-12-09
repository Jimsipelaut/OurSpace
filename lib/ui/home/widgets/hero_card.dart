import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../home_provider.dart';
import '../../theme/app_theme.dart';

class HeroCard extends StatelessWidget {
  final HomeProvider hp;
  final DateTime now;
  final String Function(DateTime) formatTimeAgo;
  final Future<void> Function(String) onQuickReact;
  final String? lastReactedTag;
  final AnimationController rippleCtrl;

  const HeroCard({
    super.key,
    required this.hp,
    required this.now,
    required this.formatTimeAgo,
    required this.onQuickReact,
    required this.lastReactedTag,
    required this.rippleCtrl,
  });

  @override
  Widget build(BuildContext context) {
    final partner = hp.partnerMoment;
    final cachedBytes = partner != null ? hp.getCachedImage(partner) : null;
    final partnerReaction = hp.partnerReaction;

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        height: 400,
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // FOTO
            cachedBytes != null
                ? Image.memory(cachedBytes, fit: BoxFit.cover, gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => Placeholder())
                : Placeholder(),

            // GRADIENT SCRIM
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.38, 1.0],
                  colors: [Color(0x55000000), Color(0x00000000), Color(0xDD000000)],
                ),
              ),
            ),

            // PARTNER REACTION BADGE
            if (partnerReaction != null && partnerReaction.tag.isNotEmpty)
              Positioned(
                top: 16,
                left: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.bg.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.45)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.favorite_rounded, color: AppColors.accent, size: 13),
                    const SizedBox(width: 6),
                    Text(partnerReaction.tag,
                        style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.text)),
                  ]),
                ),
              ),

            // QUICK REACT BUTTON
            Positioned(
              top: 14,
              right: 16,
              child: QuickReactButton(
                tags: hp.reactionTags,
                myReaction: hp.myReaction?.tag,
                onReact: onQuickReact,
              ),
            ),

            // CAPTION + MOOD + WAKTU
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (partner?.mood != null && partner!.mood!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(partner.mood!, style: const TextStyle(fontSize: 22)),
                    ),
                  Text(
                    partner?.caption.isNotEmpty == true
                        ? partner!.caption
                        : (partner == null ? 'Belum ada moment dari pasangan' : 'Tanpa caption'),
                    style: GoogleFonts.dmSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: AppColors.text,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    partner != null ? formatTimeAgo(partner.updatedAt.toDate()) : 'Pasangan',
                    style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSoft),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Placeholder extends StatelessWidget {
  const Placeholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3B414B), Color(0xFF1E2228)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.favorite_border_rounded, size: 44, color: Color(0xFF5A626E)),
          const SizedBox(height: 10),
          Text('Menunggu foto dari pasangan',
              style: GoogleFonts.dmSans(fontSize: 13, color: const Color(0xFF5A626E))),
        ],
      ),
    );
  }
}

class QuickReactButton extends StatefulWidget {
  final List<String> tags;
  final String? myReaction;
  final Future<void> Function(String) onReact;
  const QuickReactButton({super.key, required this.tags, required this.myReaction, required this.onReact});

  @override
  State<QuickReactButton> createState() => QuickReactButtonState();
}

class QuickReactButtonState extends State<QuickReactButton> with SingleTickerProviderStateMixin {
  bool _open = false;
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _open = !_open);
    _open ? _ctrl.forward() : _ctrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final hasReaction = widget.myReaction != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        ScaleTransition(
          scale: _scale,
          alignment: Alignment.topRight,
          child: _open
              ? Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.bg.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                  ),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: widget.tags.map((tag) {
                      final sel = widget.myReaction == tag;
                      return GestureDetector(
                        onTap: () async {
                          _toggle();
                          await widget.onReact(tag);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: sel ? AppColors.accent.withValues(alpha: 0.2) : AppColors.surfaceHigh,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: sel ? AppColors.accent : Colors.transparent),
                          ),
                          child: Text(tag,
                              style: GoogleFonts.dmSans(fontSize: 12, color: sel ? AppColors.accent : AppColors.text)),
                        ),
                      );
                    }).toList(),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        GestureDetector(
          onTap: _toggle,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: hasReaction ? AppColors.accent.withValues(alpha: 0.2) : AppColors.bg.withValues(alpha: 0.7),
              shape: BoxShape.circle,
              border: Border.all(
                color: hasReaction ? AppColors.accent : AppColors.accent.withValues(alpha: 0.4),
                width: hasReaction ? 1.5 : 1,
              ),
            ),
            child: Icon(
              hasReaction ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: AppColors.accent,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════
// REACTION BAR
// ═══════════════════════════════════════
