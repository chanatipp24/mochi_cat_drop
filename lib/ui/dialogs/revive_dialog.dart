import 'package:material_ui/material_ui.dart';

import '../../game/art/cat_painter.dart';
import '../../theme/mochi_theme.dart';
import '../widgets/mochi_background.dart';

/// Modal prompting player to revive (instant free for VIP No-Ads, or Rewarded Ad) 1x per run.
class ReviveModalCard extends StatelessWidget {
  const ReviveModalCard({
    super.key,
    required this.score,
    required this.isLoadingAd,
    required this.onWatchAd,
    required this.onSkip,
    this.isVipNoAds = false,
  });

  final int score;
  final bool isLoadingAd;
  final VoidCallback onWatchAd;
  final VoidCallback onSkip;
  final bool isVipNoAds;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.45),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: MochiPillBox(
        borderRadius: 28,
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const OutlinedMochiText(
              'กล่องจะล้นแล้ว!',
              fontSize: 24,
              fillColor: Color(0xFFFFE57F),
              strokeWidth: 4.0,
            ),
            const SizedBox(height: 12),
            const MochiCatWidget(tier: 3, size: 88),
            const SizedBox(height: 10),
            Text(
              isVipNoAds
                  ? 'สิทธิ์ VIP No-Ads: เคลียร์น้องแมวแถวบนออก 30% ฟรีทันที\n(1 ครั้งต่อรอบ) แล้วเล่นทำคะแนนต่อได้เลย!'
                  : 'ดูโฆษณาสั้นๆ เพื่อเคลียร์น้องแมวแถวบนออก 30%\nแล้วเล่นทำคะแนนต่อได้เลย!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: MochiColors.cocoa,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'คะแนนปัจจุบัน: ${formatScore(score)}',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: MochiColors.espresso,
              ),
            ),
            const SizedBox(height: 18),
            BouncyTap(
              enabled: !isLoadingAd,
              onTap: onWatchAd,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [MochiColors.mintSuccess, Color(0xFF56BE91)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: MochiColors.espresso, width: 2.6),
                  boxShadow: const [
                    BoxShadow(color: Color(0x337A4E32), offset: Offset(0, 4)),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isLoadingAd)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    else
                      Icon(
                        isVipNoAds
                            ? Icons.auto_awesome_rounded
                            : Icons.play_circle_filled_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    const SizedBox(width: 8),
                    OutlinedMochiText(
                      isVipNoAds ? 'ชุบชีวิตฟรี (VIP)' : 'ชุบชีวิต (ดูโฆษณา)',
                      fontSize: 17,
                      strokeWidth: 3.2,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onSkip,
              child: const Text(
                'ไม่เป็นไร จบรอบนี้เลย',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: MochiColors.softCocoa,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
