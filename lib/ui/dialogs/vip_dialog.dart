import 'package:material_ui/material_ui.dart';

import '../../game/art/cat_painter.dart';
import '../../game/state/game_controller.dart';
import '../../services/ad_service.dart';
import '../../services/audio_service.dart';
import '../../services/iap_service.dart';
import '../../theme/mochi_theme.dart';
import '../widgets/mochi_background.dart';

/// Kawaii VIP No-Ads showcase dialog explaining all permanent perks before purchasing.
class VipPackDialog extends StatefulWidget {
  const VipPackDialog({
    super.key,
    required this.audio,
    required this.adService,
    required this.iapService,
  });

  final AudioService audio;
  final AdService adService;
  final IapService iapService;

  @override
  State<VipPackDialog> createState() => _VipPackDialogState();
}

class _VipPackDialogState extends State<VipPackDialog> {
  String? _feedback;

  void _setFeedback(String message) {
    if (!mounted) return;
    setState(() => _feedback = message);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: ListenableBuilder(
        listenable: Listenable.merge([widget.adService, widget.iapService]),
        builder: (context, _) {
          final isVip = widget.adService.noAds;
          return MochiPillBox(
            borderRadius: 28,
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(width: 32),
                      const OutlinedMochiText(
                        'VIP NO-ADS',
                        fontSize: 23,
                        fillColor: MochiColors.feverGoldLight,
                        strokeWidth: 4.0,
                      ),
                      GestureDetector(
                        onTap: () {
                          widget.audio.playClick();
                          Navigator.of(context).pop();
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: MochiColors.peachButton,
                            shape: BoxShape.circle,
                            border: Border.all(color: MochiColors.espresso, width: 2),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: MochiColors.espresso,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'จ่ายครั้งเดียว ปลดล็อกถาวรตลอดชีพ!',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: MochiColors.cocoa,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const SoftHalo(
                    size: 102,
                    child: MochiCatWidget(tier: 11, size: 84),
                  ),
                  const SizedBox(height: 10),

                  // VIP Perks List
                  const _PerkRow(
                    icon: Icons.block_rounded,
                    iconBg: Color(0xFFFFD8A8),
                    title: 'ไร้โฆษณา 100%',
                    subtitle: 'ไม่มีโฆษณาคั่นและไม่ต้องดูโฆษณาอีกเลย',
                  ),
                  const SizedBox(height: 8),
                  const _PerkRow(
                    icon: Icons.vibration_rounded,
                    iconBg: MochiColors.creamBg,
                    title: 'Shake ฟรี ${GameController.vipShakePerRun} ครั้ง / รอบ',
                    subtitle: 'เขย่ากล่องจัดระเบียบน้องแมวได้ทันที',
                  ),
                  const SizedBox(height: 8),
                  const _PerkRow(
                    icon: Icons.auto_fix_high_rounded,
                    iconBg: MochiColors.sakuraPink,
                    title:
                        'Remove ${GameController.vipRemovePerRun} + Upgrade ${GameController.vipUpgradePerRun} ฟรี / รอบ',
                    subtitle: 'อุ้มน้องแมวออกหรืออัปเกรดขั้นได้ทุกเกม',
                  ),
                  const SizedBox(height: 8),
                  const _PerkRow(
                    icon: Icons.auto_awesome_rounded,
                    iconBg: MochiColors.mintSuccess,
                    title: 'Revive ชุบชีวิตฟรี 1 ครั้ง / รอบ',
                    subtitle: 'เคลียร์แมวแถวบน 30% ทันทีโดยไม่ต้องดูโฆษณา',
                  ),

                  const SizedBox(height: 16),

                  // Purchase / Active Button
                  BouncyTap(
                    enabled: !isVip && !widget.iapService.isPurchasing,
                    onTap: () async {
                      widget.audio.playClick();
                      final msg = await widget.iapService.buyRemoveAds();
                      _setFeedback(msg);
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isVip
                              ? [MochiColors.mintSuccess, const Color(0xFF58BE92)]
                              : [MochiColors.feverGoldLight, MochiColors.feverGoldDark],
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
                          Icon(
                            isVip ? Icons.verified_rounded : Icons.workspace_premium_rounded,
                            color: MochiColors.espresso,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isVip
                                ? 'คุณเป็น VIP No-Ads แล้ว ★'
                                : 'ซื้อ VIP No-Ads • ${widget.iapService.priceLabel}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: MochiColors.espresso,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_feedback != null || widget.iapService.statusMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _feedback ?? widget.iapService.statusMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: MochiColors.cocoa,
                      ),
                    ),
                  ],

                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: () async {
                      widget.audio.playClick();
                      final msg = await widget.iapService.restorePurchases();
                      _setFeedback(msg);
                    },
                    icon: const Icon(Icons.restore_rounded, size: 17, color: MochiColors.softCocoa),
                    label: const Text(
                      'Restore Purchases (กู้คืนการซื้อเดิม)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: MochiColors.softCocoa,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PerkRow extends StatelessWidget {
  const _PerkRow({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconBg;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: MochiColors.warmCream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: MochiColors.espresso.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
              border: Border.all(color: MochiColors.espresso, width: 1.8),
            ),
            child: Icon(icon, size: 18, color: MochiColors.espresso),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: MochiColors.espresso,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: MochiColors.cocoa,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
