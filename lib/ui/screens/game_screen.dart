import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/mochi_cat_game.dart';
import '../../game/state/game_controller.dart';
import '../../services/ad_service.dart';
import '../../services/audio_service.dart';
import '../../services/iap_service.dart';
import '../../theme/mochi_theme.dart';
import '../dialogs/game_over_dialog.dart';
import '../dialogs/revive_dialog.dart';
import '../dialogs/settings_dialog.dart';
import '../overlays/power_up_overlay.dart';
import '../widgets/hud_widgets.dart';
import '../widgets/mochi_background.dart';
import 'cat_book_screen.dart';

/// Main Gameplay Screen faithfully following the Japanese cafe mockup layout.
class GameScreen extends StatefulWidget {
  const GameScreen({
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

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final MochiCatGame _game;
  bool _isShowingRewarded = false;

  @override
  void initState() {
    super.initState();
    _game = MochiCatGame(
      controller: widget.controller,
      audio: widget.audio,
    );
    widget.adService.addListener(_onAdServiceUpdated);
  }

  void _onAdServiceUpdated() {
    if (widget.adService.noAds) {
      widget.controller.applyVipQuotas();
    }
  }

  @override
  void dispose() {
    widget.adService.removeListener(_onAdServiceUpdated);
    super.dispose();
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: MochiColors.espresso,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  /// Safely runs a Rewarded Ad with guaranteed spinner cleanup even if an error occurs.
  Future<bool> _runRewardedAd() async {
    if (_isShowingRewarded) return false;
    setState(() => _isShowingRewarded = true);
    try {
      return await widget.adService.showRewardedAd();
    } catch (_) {
      return false;
    } finally {
      if (mounted) {
        setState(() => _isShowingRewarded = false);
      }
    }
  }

  Future<void> _handleShakeTap() async {
    widget.audio.playClick();
    if (!widget.controller.isPlaying || _isShowingRewarded) return;

    if (widget.controller.consumeShake()) {
      _game.triggerShakeBox();
      return;
    }

    if (widget.adService.noAds) {
      _showToast('ใช้โควตา Shake VIP ครบแล้วในรอบนี้');
      return;
    }

    // Watch Rewarded Ad for an extra Shake
    final earned = await _runRewardedAd();
    if (earned) {
      widget.controller.grantShakeReward();
      if (widget.controller.consumeShake()) {
        _game.triggerShakeBox();
      }
    } else {
      _showToast('ยังไม่พบโฆษณาในขณะนี้ (ลองใหม่เมื่อเชื่อมต่ออินเทอร์เน็ต)');
    }
  }

  Future<void> _handleRemoveTap() async {
    widget.audio.playClick();
    if (!widget.controller.isPlaying || _isShowingRewarded) return;

    if (widget.controller.powerUpMode == PowerUpMode.remove) {
      widget.controller.cancelPowerUpMode();
      return;
    }

    if (widget.controller.removeQuota > 0) {
      widget.controller.enterPowerUpMode(PowerUpMode.remove);
      return;
    }

    if (widget.adService.noAds) {
      _showToast('ใช้โควตา Remove VIP ครบแล้วในรอบนี้');
      return;
    }

    final earned = await _runRewardedAd();
    if (earned) {
      widget.controller.grantRemoveReward();
    } else {
      _showToast('ยังไม่พบโฆษณาในขณะนี้ (ลองใหม่เมื่อเชื่อมต่ออินเทอร์เน็ต)');
    }
  }

  Future<void> _handleUpgradeTap() async {
    widget.audio.playClick();
    if (!widget.controller.isPlaying || _isShowingRewarded) return;

    if (widget.controller.powerUpMode == PowerUpMode.upgrade) {
      widget.controller.cancelPowerUpMode();
      return;
    }

    if (widget.controller.upgradeQuota > 0) {
      widget.controller.enterPowerUpMode(PowerUpMode.upgrade);
      return;
    }

    if (widget.adService.noAds) {
      _showToast('ใช้โควตา Upgrade VIP ครบแล้วในรอบนี้');
      return;
    }

    final earned = await _runRewardedAd();
    if (earned) {
      widget.controller.grantUpgradeReward();
    } else {
      _showToast('ยังไม่พบโฆษณาในขณะนี้ (ลองใหม่เมื่อเชื่อมต่ออินเทอร์เน็ต)');
    }
  }

  Future<void> _handleReviveWatchAd() async {
    if (_isShowingRewarded) return;
    widget.audio.playClick();

    // VIP No-Ads: instant free revive with zero ads!
    if (widget.adService.noAds) {
      _game.executeReviveClear();
      return;
    }

    final earned = await _runRewardedAd();
    if (earned) {
      _game.executeReviveClear();
    } else {
      _showToast('ไม่สามารถโหลดโฆษณาได้ในขณะนี้ กรุณาลองใหม่หรือกดข้าม');
    }
  }

  Future<void> _handlePlayAgain() async {
    widget.audio.playClick();
    await widget.adService.maybeShowInterstitial(
      gamesPlayed: widget.controller.gamesPlayed,
    );
    if (!mounted) return;
    _game.restartGame();
  }

  void _openCatBook() {
    widget.audio.playClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatBookScreen(
          unlockedTiers: widget.controller.unlockedTiers,
        ),
      ),
    );
  }

  void _openSettings() {
    widget.audio.playClick();
    showDialog<void>(
      context: context,
      builder: (_) => SettingsDialog(
        audio: widget.audio,
        adService: widget.adService,
        iapService: widget.iapService,
        onRestartGame: _game.restartGame,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MochiCafeBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([widget.controller, widget.adService]),
          builder: (context, _) {
            final c = widget.controller;
            final isVip = widget.adService.noAds;
            return Stack(
              children: [
                SafeArea(
                  child: Column(
                    children: [
                      // --- TOP HUD AREA ---
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left column: Score pill, Fever bar, Mini Evolution strip
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ScorePillCard(
                                    score: c.score,
                                    bestScore: c.bestScore,
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: 178,
                                    child: FeverProgressBar(
                                      progress: c.feverProgress,
                                      percent: c.feverPercent,
                                      isFeverActive: c.isFeverActive,
                                      feverSecondsLeft: c.feverTimeLeft.ceil(),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  MiniEvolutionStrip(
                                    unlockedTiers: c.unlockedTiers,
                                    onTap: _openCatBook,
                                  ),
                                ],
                              ),
                            ),

                            // Right column: Settings + NEXT bubble
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    RoundMochiIconButton(
                                      icon: Icons.home_rounded,
                                      size: 40,
                                      color: MochiColors.sakuraPink,
                                      onTap: () {
                                        widget.audio.playClick();
                                        Navigator.of(context).pop();
                                      },
                                      tooltip: 'Home',
                                    ),
                                    const SizedBox(width: 8),
                                    RoundMochiIconButton(
                                      icon: Icons.settings_rounded,
                                      size: 44,
                                      onTap: _openSettings,
                                      tooltip: 'Settings',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                NextCatBubble(nextTier: c.nextTier),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // --- FLAME PHYSICS BOX CANVAS ---
                      Expanded(
                        child: Stack(
                          children: [
                            GameWidget(game: _game),
                            if (c.powerUpMode != PowerUpMode.none)
                              Align(
                                alignment: Alignment.topCenter,
                                child: PowerUpSelectionBanner(
                                  mode: c.powerUpMode,
                                  onCancel: () {
                                    widget.audio.playClick();
                                    c.cancelPowerUpMode();
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),

                      // --- BOTTOM POWER-UPS BAR ---
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: PowerUpActionButton(
                                label: 'Shake',
                                icon: Icons.vibration_rounded,
                                baseColor: MochiColors.creamCard,
                                quota: c.shakeQuota,
                                isActive: false,
                                isVipNoAds: isVip,
                                onTap: _handleShakeTap,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: PowerUpActionButton(
                                label: 'Remove',
                                icon: Icons.pets_rounded,
                                baseColor: MochiColors.peachButton,
                                quota: c.removeQuota,
                                isActive: c.powerUpMode == PowerUpMode.remove,
                                isVipNoAds: isVip,
                                onTap: _handleRemoveTap,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: PowerUpActionButton(
                                label: 'Upgrade',
                                icon: Icons.auto_fix_high_rounded,
                                baseColor: MochiColors.sakuraPink,
                                quota: c.upgradeQuota,
                                isActive: c.powerUpMode == PowerUpMode.upgrade,
                                isVipNoAds: isVip,
                                onTap: _handleUpgradeTap,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // --- REVIVE MODAL OVERLAY ---
                if (c.phase == GamePhase.revivePrompt)
                  Positioned.fill(
                    child: ReviveModalCard(
                      score: c.score,
                      isLoadingAd: _isShowingRewarded,
                      isVipNoAds: isVip,
                      onWatchAd: _handleReviveWatchAd,
                      onSkip: () {
                        widget.audio.playClick();
                        c.declineRevive();
                      },
                    ),
                  ),

                // --- GAME OVER SUMMARY OVERLAY ---
                if (c.phase == GamePhase.gameOver)
                  Positioned.fill(
                    child: GameOverModalCard(
                      score: c.score,
                      bestScore: c.bestScore,
                      highestTier: c.highestTierThisRun,
                      isNewBest: c.newBestThisRun,
                      onPlayAgain: _handlePlayAgain,
                      onOpenCatBook: _openCatBook,
                      onGoHome: () {
                        widget.audio.playClick();
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
