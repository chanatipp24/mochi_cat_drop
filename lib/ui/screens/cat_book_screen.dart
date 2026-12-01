import 'package:material_ui/material_ui.dart';

import '../../game/art/cat_painter.dart';
import '../../game/config/cat_tiers.dart';
import '../../theme/mochi_theme.dart';
import '../widgets/hud_widgets.dart';
import '../widgets/mochi_background.dart';

/// Collection book showcasing all 11 mochi cat tiers (silhouettes for locked, details for unlocked).
class CatBookScreen extends StatelessWidget {
  const CatBookScreen({
    super.key,
    required this.unlockedTiers,
  });

  final Set<int> unlockedTiers;

  @override
  Widget build(BuildContext context) {
    final unlockedCount = unlockedTiers.length.clamp(0, CatTiers.maxTier);

    return Scaffold(
      body: MochiCafeBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    RoundMochiIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).pop(),
                      size: 42,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OutlinedMochiText(
                            'CAT BOOK',
                            fontSize: 24,
                            fillColor: Color(0xFFFFE57F),
                            strokeWidth: 4.0,
                          ),
                          Text(
                            'สมุดสะสมน้องแมวโมจิ 11 ขั้น',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: MochiColors.cocoa,
                            ),
                          ),
                        ],
                      ),
                    ),
                    MochiPillBox(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      borderRadius: 16,
                      child: Text(
                        '$unlockedCount / ${CatTiers.maxTier}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: MochiColors.espresso,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.86,
                  ),
                  itemCount: CatTiers.all.length,
                  itemBuilder: (context, index) {
                    final cat = CatTiers.all[index];
                    final unlocked = unlockedTiers.contains(cat.tier);
                    return _CatBookCard(cat: cat, unlocked: unlocked);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatBookCard extends StatelessWidget {
  const _CatBookCard({
    required this.cat,
    required this.unlocked,
  });

  final CatTierData cat;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: () => _showCatDetails(context),
      child: MochiPillBox(
        borderRadius: 22,
        padding: const EdgeInsets.all(12),
        backgroundColor: unlocked ? MochiColors.creamCard : const Color(0xFFF3E6D4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: unlocked ? MochiColors.peachButton : const Color(0xFFD9C5AE),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: MochiColors.espresso, width: 1.6),
                  ),
                  child: Text(
                    'Lv.${cat.tier}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: MochiColors.espresso,
                    ),
                  ),
                ),
                Text(
                  '+${formatScore(cat.mergeScore)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: MochiColors.softCocoa,
                  ),
                ),
              ],
            ),
            MochiCatWidget(
              tier: cat.tier,
              size: 86,
              silhouette: !unlocked,
            ),
            Column(
              children: [
                Text(
                  unlocked ? cat.nameEn : '???',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: MochiColors.espresso,
                  ),
                ),
                Text(
                  unlocked ? cat.nameTh : 'รวมร่างเพื่อปลดล็อก',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: MochiColors.cocoa,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showCatDetails(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: MochiPillBox(
          borderRadius: 26,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Tier ${cat.tier} • ${unlocked ? cat.nameEn : "???"}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: MochiColors.espresso,
                ),
              ),
              const SizedBox(height: 10),
              MochiCatWidget(
                tier: cat.tier,
                size: 120,
                silhouette: !unlocked,
              ),
              const SizedBox(height: 10),
              Text(
                unlocked
                    ? cat.nameTh
                    : 'รวมร่างน้องแมว Lv.${cat.tier - 1} สองตัวเพื่อค้นพบน้องคนนี้!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: MochiColors.espresso,
                ),
              ),
              if (unlocked) ...[
                const SizedBox(height: 6),
                Text(
                  cat.descriptionTh,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: MochiColors.cocoa,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                'แต้มรวมร่างพื้นฐาน: +${formatScore(cat.mergeScore)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: MochiColors.softCocoa,
                ),
              ),
              const SizedBox(height: 14),
              BouncyTap(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                  decoration: BoxDecoration(
                    color: MochiColors.sakuraPink,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: MochiColors.espresso, width: 2.2),
                  ),
                  child: const Text(
                    'ปิด',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: MochiColors.espresso,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
