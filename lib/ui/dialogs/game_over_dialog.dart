import 'package:material_ui/material_ui.dart';

import '../../game/art/cat_painter.dart';
import '../../game/config/cat_tiers.dart';
import '../../theme/mochi_theme.dart';
import '../widgets/mochi_background.dart';

/// End-of-run summary overlay displaying final score, best record, highest cat reached, and Play Again.
class GameOverModalCard extends StatelessWidget {
  const GameOverModalCard({
    super.key,
    required this.score,
    required this.bestScore,
    required this.highestTier,
    required this.isNewBest,
    required this.onPlayAgain,
    required this.onGoHome,
    required this.onOpenCatBook,
  });

  final int score;
  final int bestScore;
  final int highestTier;
  final bool isNewBest;
  final VoidCallback onPlayAgain;
  final VoidCallback onGoHome;
  final VoidCallback onOpenCatBook;

  @override
  Widget build(BuildContext context) {
    final bestCat = CatTiers.byTier(highestTier);

    return Container(
      color: Colors.black.withValues(alpha: 0.48),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: MochiPillBox(
        borderRadius: 28,
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const OutlinedMochiText(
              'GAME OVER',
              fontSize: 28,
              fillColor: Color(0xFFFFD8A8),
              strokeWidth: 4.5,
            ),
            if (isNewBest) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                decoration: BoxDecoration(
                  color: MochiColors.feverGoldLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: MochiColors.espresso, width: 2),
                ),
                child: const Text(
                  '★ สถิติใหม่สูงสุด! ★',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: MochiColors.espresso,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            SoftHalo(
              size: 112,
              child: MochiCatWidget(tier: highestTier, size: 86),
            ),
            Text(
              'ขั้นสูงสุดรอบนี้: ${bestCat.nameTh}',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: MochiColors.cocoa,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: MochiColors.warmCream,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: MochiColors.espresso.withValues(alpha: 0.4),
                  width: 1.8,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatColumn(label: 'SCORE', value: formatScore(score)),
                  Container(
                    width: 1.5,
                    height: 36,
                    color: MochiColors.espresso.withValues(alpha: 0.2),
                  ),
                  _StatColumn(label: 'BEST', value: formatScore(bestScore)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            BouncyTap(
              onTap: onPlayAgain,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [MochiColors.sakuraPink, MochiColors.sakuraDeep],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: MochiColors.espresso, width: 2.6),
                  boxShadow: const [
                    BoxShadow(color: Color(0x337A4E32), offset: Offset(0, 4)),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.replay_rounded, color: Colors.white, size: 24),
                    SizedBox(width: 8),
                    OutlinedMochiText(
                      'เล่นอีกครั้ง',
                      fontSize: 19,
                      strokeWidth: 3.4,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: BouncyTap(
                    onTap: onOpenCatBook,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: MochiColors.peachButton,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: MochiColors.espresso, width: 2.2),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.menu_book_rounded, color: MochiColors.espresso, size: 18),
                          SizedBox(width: 6),
                          Text(
                            'สมุดแมว',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: MochiColors.espresso,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BouncyTap(
                    onTap: onGoHome,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: MochiColors.creamCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: MochiColors.espresso, width: 2.2),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.home_rounded, color: MochiColors.espresso, size: 18),
                          SizedBox(width: 6),
                          Text(
                            'หน้าหลัก',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: MochiColors.espresso,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: MochiColors.softCocoa,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: MochiColors.espresso,
          ),
        ),
      ],
    );
  }
}
