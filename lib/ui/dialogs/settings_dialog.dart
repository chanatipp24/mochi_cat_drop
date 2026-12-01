import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/ad_service.dart';
import '../../services/audio_service.dart';
import '../../services/iap_service.dart';
import '../../theme/mochi_theme.dart';
import '../widgets/mochi_background.dart';

/// Settings dialog covering Audio toggles, No-Ads IAP, Restore Purchases, Privacy, and Restart.
class SettingsDialog extends StatefulWidget {
  const SettingsDialog({
    super.key,
    required this.audio,
    required this.adService,
    required this.iapService,
    this.onRestartGame,
    this.onOpenCatBook,
  });

  final AudioService audio;
  final AdService adService;
  final IapService iapService;
  final VoidCallback? onRestartGame;
  final VoidCallback? onOpenCatBook;

  /// Update this URL to your hosted GitHub Pages privacy policy before Go Live.
  static const String privacyPolicyUrl =
      'https://kenstudio.github.io/mochi-cat-drop/privacy_policy.html';

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  String? _feedback;

  void _showFeedback(String msg) {
    if (!mounted) return;
    setState(() => _feedback = msg);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: ListenableBuilder(
        listenable: Listenable.merge([widget.audio, widget.adService, widget.iapService]),
        builder: (context, _) {
          final isNoAds = widget.adService.noAds;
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
                        'SETTINGS',
                        fontSize: 22,
                        fillColor: Color(0xFFFFD8A8),
                        strokeWidth: 3.8,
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
                          child: const Icon(Icons.close_rounded, size: 18, color: MochiColors.espresso),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Audio Switches
                  _ToggleRow(
                    icon: Icons.volume_up_rounded,
                    label: 'เสียงเอฟเฟกต์ (SFX)',
                    value: widget.audio.sfxEnabled,
                    onChanged: (v) {
                      widget.audio.setSfxEnabled(v);
                      if (v) widget.audio.playClick();
                    },
                  ),
                  const SizedBox(height: 10),
                  _ToggleRow(
                    icon: Icons.music_note_rounded,
                    label: 'เพลงประกอบคาเฟ่ (BGM)',
                    value: widget.audio.bgmEnabled,
                    onChanged: (v) {
                      widget.audio.playClick();
                      widget.audio.setBgmEnabled(v);
                    },
                  ),
                  const SizedBox(height: 14),

                  // No-Ads IAP Button
                  BouncyTap(
                    enabled: !isNoAds && !widget.iapService.isPurchasing,
                    onTap: () async {
                      widget.audio.playClick();
                      final msg = await widget.iapService.buyRemoveAds();
                      _showFeedback(msg);
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isNoAds
                              ? [MochiColors.mintSuccess, const Color(0xFF63C39A)]
                              : [MochiColors.feverGoldLight, MochiColors.feverGoldDark],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: MochiColors.espresso, width: 2.3),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isNoAds ? Icons.verified_rounded : Icons.block_rounded,
                                color: MochiColors.espresso,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isNoAds
                                    ? 'VIP No-Ads เปิดใช้งานแล้ว ★'
                                    : 'VIP No-Ads (ไร้โฆษณา 100%) • ${widget.iapService.priceLabel}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13.5,
                                  color: MochiColors.espresso,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'ฟรีทุกรอบ: Shake 3 • Remove 2 • Upgrade 2 • Revive 1',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                              color: MochiColors.cocoa,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Restore Purchases (Required by Apple App Store)
                  TextButton.icon(
                    onPressed: () async {
                      widget.audio.playClick();
                      final msg = await widget.iapService.restorePurchases();
                      _showFeedback(msg);
                    },
                    icon: const Icon(Icons.restore_rounded, size: 18, color: MochiColors.cocoa),
                    label: const Text(
                      'Restore Purchases (กู้คืนการซื้อ)',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: MochiColors.cocoa,
                      ),
                    ),
                  ),

                  if (widget.onRestartGame != null) ...[
                    const SizedBox(height: 4),
                    BouncyTap(
                      onTap: () {
                        widget.audio.playClick();
                        Navigator.of(context).pop();
                        widget.onRestartGame!();
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: MochiColors.sakuraPink,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: MochiColors.espresso, width: 2.2),
                        ),
                        child: const Center(
                          child: Text(
                            'เริ่มรอบใหม่ (Restart)',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: MochiColors.espresso,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],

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

                  const Divider(height: 22, color: MochiColors.pawTint),

                  // Privacy Options & Policy
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () {
                          widget.audio.playClick();
                          widget.adService.showPrivacyOptionsIfAvailable();
                        },
                        child: const Text(
                          'Ad Privacy',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: MochiColors.softCocoa,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          widget.audio.playClick();
                          final uri = Uri.parse(SettingsDialog.privacyPolicyUrl);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        },
                        child: const Text(
                          'Privacy Policy',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: MochiColors.softCocoa,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'Mochi Cat Drop v1.0.0 • com.kenstudio.mochicatsdrop',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: MochiColors.softCocoa,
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

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: MochiColors.warmCream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MochiColors.espresso.withValues(alpha: 0.3), width: 1.6),
      ),
      child: Row(
        children: [
          Icon(icon, color: MochiColors.espresso, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: MochiColors.espresso,
              ),
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: MochiColors.creamCard,
            activeTrackColor: MochiColors.mintSuccess,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
