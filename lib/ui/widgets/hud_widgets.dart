import 'package:material_ui/material_ui.dart';

import '../../game/art/cat_painter.dart';
import '../../theme/mochi_theme.dart';
import 'mochi_background.dart';

/// Top-left glossy cream SCORE + BEST pill matching the mockup.
class ScorePillCard extends StatelessWidget {
  const ScorePillCard({
    super.key,
    required this.score,
    required this.bestScore,
  });

  final int score;
  final int bestScore;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          decoration: BoxDecoration(
            color: MochiColors.creamCard,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: MochiColors.espresso, width: 2.6),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2E7A4E32),
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatScore(score),
                style: const TextStyle(
                  fontSize: 28,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  color: MochiColors.espresso,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                'BEST ${formatScore(bestScore)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: MochiColors.cocoa,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD8A8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MochiColors.espresso, width: 2),
            ),
            child: const Text(
              'SCORE',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: MochiColors.espresso,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Golden Fever progress bar matching the mockup ("FEVER 70%" or active "FEVER x2! 9s").
class FeverProgressBar extends StatelessWidget {
  const FeverProgressBar({
    super.key,
    required this.progress,
    required this.percent,
    this.isFeverActive = false,
    this.feverSecondsLeft = 0,
  });

  final double progress;
  final int percent;
  final bool isFeverActive;
  final int feverSecondsLeft;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return Container(
      height: 24,
      decoration: BoxDecoration(
        color: MochiColors.cocoa.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFeverActive ? MochiColors.feverGoldDark : MochiColors.espresso,
          width: isFeverActive ? 2.6 : 2.2,
        ),
        boxShadow: isFeverActive
            ? [
                BoxShadow(
                  color: MochiColors.feverGoldLight.withValues(alpha: 0.7),
                  blurRadius: 8,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: clamped,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isFeverActive
                        ? const [
                            Color(0xFFFF9EBB),
                            MochiColors.feverGoldLight,
                            MochiColors.feverGoldDark,
                          ]
                        : const [
                            MochiColors.feverGoldLight,
                            MochiColors.feverGoldDark,
                          ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedMochiText(
                    isFeverActive ? 'FEVER x2!' : 'FEVER',
                    fontSize: 11.5,
                    strokeWidth: 2.8,
                  ),
                  OutlinedMochiText(
                    isFeverActive ? '${feverSecondsLeft}s' : '$percent%',
                    fontSize: 11.5,
                    strokeWidth: 2.8,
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

/// Compact clickable mini evolution strip (opens Cat Book when tapped).
class MiniEvolutionStrip extends StatelessWidget {
  const MiniEvolutionStrip({
    super.key,
    required this.unlockedTiers,
    required this.onTap,
  });

  final Set<int> unlockedTiers;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: MochiColors.creamCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MochiColors.espresso.withValues(alpha: 0.75), width: 1.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var tier = 1; tier <= 5; tier++) ...[
              MochiCatWidget(
                tier: tier,
                size: 18 + tier * 1.6,
                silhouette: !unlockedTiers.contains(tier),
              ),
              if (tier < 5)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 1),
                  child: Icon(
                    Icons.arrow_right_rounded,
                    size: 13,
                    color: MochiColors.softCocoa,
                  ),
                ),
            ],
            const SizedBox(width: 4),
            const Icon(
              Icons.menu_book_rounded,
              size: 15,
              color: MochiColors.cocoa,
            ),
          ],
        ),
      ),
    );
  }
}

/// Glossy round peach-pink circular icon button (Settings / Cat Book / Home).
class RoundMochiIconButton extends StatelessWidget {
  const RoundMochiIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 46,
    this.color = MochiColors.peachButton,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = BouncyTap(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(color, Colors.white, 0.28)!,
              color,
            ],
          ),
          border: Border.all(color: MochiColors.espresso, width: 2.4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x307A4E32),
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.56, shadows: const [
          Shadow(color: MochiColors.espresso, blurRadius: 0, offset: Offset(0, 1.5)),
        ]),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: btn) : btn;
  }
}

/// Circular speech bubble previewing the NEXT cat in the drop queue.
class NextCatBubble extends StatelessWidget {
  const NextCatBubble({super.key, required this.nextTier});

  final int nextTier;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 10),
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            color: MochiColors.creamCard,
            shape: BoxShape.circle,
            border: Border.all(color: MochiColors.espresso, width: 2.4),
            boxShadow: const [
              BoxShadow(
                color: Color(0x287A4E32),
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: MochiCatWidget(tier: nextTier, size: 46),
          ),
        ),
        const Positioned(
          top: -2,
          child: OutlinedMochiText(
            'NEXT',
            fontSize: 12.5,
            strokeWidth: 3.2,
          ),
        ),
      ],
    );
  }
}

/// Tactile power-up action card (Shake / Remove / Upgrade) with count or video ad badge.
class PowerUpActionButton extends StatelessWidget {
  const PowerUpActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.baseColor,
    required this.quota,
    required this.isActive,
    required this.onTap,
    this.isVipNoAds = false,
  });

  final String label;
  final IconData icon;
  final Color baseColor;
  final int quota;
  final bool isActive;
  final VoidCallback onTap;
  final bool isVipNoAds;

  @override
  Widget build(BuildContext context) {
    final depletedVip = isVipNoAds && quota <= 0;
    return BouncyTap(
      enabled: !depletedVip,
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: double.infinity,
            height: 76,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(baseColor, Colors.white, isActive ? 0.15 : 0.35)!,
                  baseColor,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isActive ? MochiColors.dangerRed : MochiColors.espresso,
                width: isActive ? 3.2 : 2.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x337A4E32),
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 30,
                  color: MochiColors.espresso,
                ),
                const SizedBox(height: 2),
                OutlinedMochiText(
                  label,
                  fontSize: 13.5,
                  strokeWidth: 3.0,
                ),
              ],
            ),
          ),
          // Top-right badge: count if quota > 0 (or VIP 0), else yellow video ad icon
          Positioned(
            top: -8,
            right: -6,
            child: (quota > 0 || isVipNoAds)
                ? Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: quota > 0 ? MochiColors.badgeOrange : MochiColors.softCocoa,
                      shape: BoxShape.circle,
                      border: Border.all(color: MochiColors.espresso, width: 2),
                    ),
                    child: Text(
                      '$quota',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: MochiColors.adBadgeYellow,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: MochiColors.espresso, width: 2),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      size: 16,
                      color: MochiColors.espresso,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
