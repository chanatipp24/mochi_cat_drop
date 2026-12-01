import 'package:material_ui/material_ui.dart';

import '../../game/state/game_controller.dart';
import '../../theme/mochi_theme.dart';
import '../widgets/mochi_background.dart';

/// Instruction bar displayed over the play area while selecting a cat for Remove or Upgrade.
class PowerUpSelectionBanner extends StatelessWidget {
  const PowerUpSelectionBanner({
    super.key,
    required this.mode,
    required this.onCancel,
  });

  final PowerUpMode mode;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    if (mode == PowerUpMode.none) return const SizedBox.shrink();

    final isRemove = mode == PowerUpMode.remove;
    final title = isRemove
        ? 'แตะน้องแมว 1 ตัวเพื่ออุ้มออก'
        : 'แตะน้องแมว 1 ตัวเพื่ออัปเกรด +1 ขั้น';
    final badgeColor = isRemove ? MochiColors.peachButton : MochiColors.sakuraPink;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: MochiPillBox(
          backgroundColor: badgeColor,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(
                isRemove ? Icons.pets_rounded : Icons.auto_fix_high_rounded,
                color: MochiColors.espresso,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: MochiColors.espresso,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              BouncyTap(
                onTap: onCancel,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: MochiColors.creamCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: MochiColors.espresso, width: 2),
                  ),
                  child: const Text(
                    'ยกเลิก',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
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
