import 'package:material_ui/material_ui.dart';

import '../../game/art/cat_painter.dart';
import '../../game/config/cat_tiers.dart';
import '../../game/state/game_controller.dart';
import '../../services/ad_service.dart';
import '../../services/audio_service.dart';
import '../../services/iap_service.dart';
import '../../theme/mochi_theme.dart';
import '../dialogs/settings_dialog.dart';
import '../dialogs/vip_dialog.dart';
import '../widgets/hud_widgets.dart';
import '../widgets/mochi_background.dart';
import 'cat_book_screen.dart';
import 'game_screen.dart';

/// Cozy Japanese cafe Home Screen with Play, Cat Book, No-Ads, and Settings.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.audio,
    required this.adService,
    required this.iapService,
  });

  final GameController controller;
  final AudioService audio;
  final AdService adService;
  final IapService iapService;

  void _openSettings(BuildContext context) {
    audio.playClick();
    showDialog<void>(
      context: context,
      builder: (_) => SettingsDialog(
        audio: audio,
        adService: adService,
        iapService: iapService,
      ),
    );
  }

  void _openVipDialog(BuildContext context) {
    audio.playClick();
    showDialog<void>(
      context: context,
      builder: (_) => VipPackDialog(
        audio: audio,
        adService: adService,
        iapService: iapService,
      ),
    );
  }

  void _openCatBook(BuildContext context) {
    audio.playClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatBookScreen(unlockedTiers: controller.unlockedTiers),
      ),
    );
  }

  void _startPlay(BuildContext context) {
    audio.playClick();
    controller.startNewGame();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          controller: controller,
          audio: audio,
          adService: adService,
          iapService: iapService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MochiCafeBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([controller, adService, iapService]),
            builder: (context, _) {
              return Column(
                children: [
                  // Top action row: Best score pill + Settings gear
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        MochiPillBox(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          borderRadius: 20,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.emoji_events_rounded,
                                color: MochiColors.feverGoldDark,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'BEST ${formatScore(controller.bestScore)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13.5,
                                  color: MochiColors.espresso,
                                ),
                              ),
                            ],
                          ),
                        ),
                        RoundMochiIconButton(
                          icon: Icons.settings_rounded,
                          onTap: () => _openSettings(context),
                          tooltip: 'Settings',
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Logo Title
                  const OutlinedMochiText(
                    'MOCHI CAT',
                    fontSize: 40,
                    fillColor: Color(0xFFFFFAF0),
                    strokeWidth: 7.0,
                    letterSpacing: 1.0,
                  ),
                  const SizedBox(height: 2),
                  const OutlinedMochiText(
                    'DROP!',
                    fontSize: 34,
                    fillColor: MochiColors.feverGoldLight,
                    strokeWidth: 6.5,
                    letterSpacing: 1.5,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'หย่อนน้องแมวโมจิ รวมร่างให้ครบ 11 ขั้น!',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: MochiColors.cocoa,
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Cute centerpiece cat trio showcase
                  SizedBox(
                    height: 175,
                    width: 280,
                    child: Stack(
                      alignment: Alignment.center,
                      children: const [
                        Positioned(
                          left: 16,
                          bottom: 14,
                          child: MochiCatWidget(tier: 4, size: 92),
                        ),
                        Positioned(
                          right: 16,
                          bottom: 14,
                          child: MochiCatWidget(tier: 3, size: 96),
                        ),
                        Positioned(
                          top: 8,
                          child: SoftHalo(
                            size: 148,
                            child: MochiCatWidget(tier: 11, size: 124),
                          ),
                        ),
                        Positioned(
                          bottom: 4,
                          child: MochiCatWidget(tier: 1, size: 64),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Primary PLAY Button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 38),
                    child: BouncyTap(
                      onTap: () => _startPlay(context),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [MochiColors.sakuraPink, MochiColors.sakuraDeep],
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: MochiColors.espresso, width: 3.0),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x3D7A4E32),
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 32,
                              shadows: [
                                Shadow(color: MochiColors.espresso, offset: Offset(0, 2)),
                              ],
                            ),
                            SizedBox(width: 6),
                            OutlinedMochiText(
                              'PLAY',
                              fontSize: 26,
                              strokeWidth: 4.5,
                              letterSpacing: 1.5,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Secondary row: Cat Book + No-Ads
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 38),
                    child: Row(
                      children: [
                        Expanded(
                          child: BouncyTap(
                            onTap: () => _openCatBook(context),
                            child: MochiPillBox(
                              borderRadius: 20,
                              backgroundColor: MochiColors.peachButton,
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.menu_book_rounded,
                                    color: MochiColors.espresso,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Cat Book ${controller.unlockedTiers.length}/${CatTiers.maxTier}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                      color: MochiColors.espresso,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: BouncyTap(
                            onTap: () => _openVipDialog(context),
                            child: MochiPillBox(
                              borderRadius: 20,
                              backgroundColor: adService.noAds
                                  ? MochiColors.mintSuccess
                                  : MochiColors.feverGoldLight,
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    adService.noAds
                                        ? Icons.verified_rounded
                                        : Icons.workspace_premium_rounded,
                                    color: MochiColors.espresso,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    adService.noAds ? 'VIP ★' : 'VIP No-Ads',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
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
                  ),

                  const Spacer(),
                  const SizedBox(height: 12),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
