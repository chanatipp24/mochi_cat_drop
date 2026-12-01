import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mochi_cat_drop/game/config/cat_tiers.dart';
import 'package:mochi_cat_drop/game/state/game_controller.dart';
import 'package:mochi_cat_drop/services/ad_service.dart';
import 'package:mochi_cat_drop/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CatTiers configuration', () {
    test('has 11 tiers with strictly increasing radii and scores', () {
      expect(CatTiers.all.length, 11);
      for (var i = 1; i < CatTiers.all.length; i++) {
        expect(CatTiers.all[i].tier, i + 1);
        expect(CatTiers.all[i].radius, greaterThan(CatTiers.all[i - 1].radius));
        expect(CatTiers.all[i].mergeScore, greaterThan(CatTiers.all[i - 1].mergeScore));
      }
    });

    test('randomDroppableTier only spawns droppable tiers 1..5', () {
      final rng = Random(42);
      for (var i = 0; i < 200; i++) {
        final tier = CatTiers.randomDroppableTier(rng, dropsSoFar: 20);
        expect(tier, inInclusiveRange(1, CatTiers.maxDroppableTier));
      }
    });
  });

  group('GameController logic', () {
    late StorageService storage;
    late GameController controller;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = await StorageService.create();
      controller = GameController(storage: storage, random: Random(7));
      controller.startNewGame();
    });

    test('computes merge score with chain combo multiplier and resets after window', () {
      // First merge: tier 1 + tier 1 -> tier 2 (base score 4, combo x1 -> 4)
      final e1 = controller.registerMerge(1);
      expect(e1.resultingTier, 2);
      expect(e1.comboCount, 1);
      expect(e1.pointsAwarded, 4);

      // Second merge within 1.8s: tier 2 + tier 2 -> tier 3 (base 8 * 1.5 = 12)
      controller.tick(0.5);
      final e2 = controller.registerMerge(2);
      expect(e2.resultingTier, 3);
      expect(e2.comboCount, 2);
      expect(e2.pointsAwarded, 12);

      // Wait beyond combo window -> resets to x1
      controller.tick(2.0);
      final e3 = controller.registerMerge(2);
      expect(e3.comboCount, 1);
      expect(e3.pointsAwarded, 8);
      expect(controller.score, 24);
      expect(controller.bestScore, 24);
      expect(controller.unlockedTiers.contains(3), isTrue);
    });

    test('tier 11 double-merge awards +5000 Royal Mochi Burst bonus', () {
      final event = controller.registerMerge(CatTiers.maxTier);
      expect(event.resultingTier, CatTiers.maxTier);
      expect(event.pointsAwarded, GamePhysicsConfig.maxTierBurstBonus);
    });

    test('fever bar activates 10s x2 score mode at 100% and resets after countdown', () {
      var triggered = false;
      for (var i = 0; i < 15; i++) {
        final ev = controller.registerMerge(4);
        if (ev.feverTriggered) {
          triggered = true;
          break;
        }
      }
      expect(triggered, isTrue);
      expect(controller.isFeverActive, isTrue);

      // Wait beyond combo window so combo resets to x1, then merge during active Fever -> 2x score!
      controller.tick(2.0);
      expect(controller.isFeverActive, isTrue);
      final feverMerge = controller.registerMerge(1); // base 4 * x2 fever = 8
      expect(feverMerge.pointsAwarded, 8);

      // Tick remaining duration -> Fever ends cleanly
      controller.tick(GameController.feverDurationSeconds);
      expect(controller.isFeverActive, isFalse);
      expect(controller.feverProgress, 0.0);
    });

    test('power-up quotas and cancel preserve earned rewards', () {
      expect(controller.shakeQuota, 1);
      expect(controller.consumeShake(), isTrue);
      expect(controller.consumeShake(), isFalse);

      // Grant Remove via ad, cancel targeting -> quota must still be 1!
      controller.grantRemoveReward();
      expect(controller.powerUpMode, PowerUpMode.remove);
      expect(controller.removeQuota, 1);
      controller.cancelPowerUpMode();
      expect(controller.powerUpMode, PowerUpMode.none);
      expect(controller.removeQuota, 1);
      expect(controller.consumeRemove(), isTrue);
      expect(controller.removeQuota, 0);
    });

    test('revive is offered once per run then transitions to gameOver on second overflow', () {
      controller.triggerOverflow();
      expect(controller.phase, GamePhase.revivePrompt);

      controller.completeRevive();
      expect(controller.phase, GamePhase.playing);
      expect(controller.reviveUsed, isTrue);

      controller.triggerOverflow();
      expect(controller.phase, GamePhase.gameOver);
      expect(controller.gamesPlayed, 1);
    });

    test('VIP No-Ads grants per-run free quotas (Shake 3 / Remove 2 / Upgrade 2)', () {
      controller.startNewGame(isVip: false);
      expect(controller.shakeQuota, 1);
      expect(controller.removeQuota, 0);
      expect(controller.upgradeQuota, 0);

      controller.startNewGame(isVip: true);
      expect(controller.shakeQuota, GameController.vipShakePerRun);
      expect(controller.removeQuota, GameController.vipRemovePerRun);
      expect(controller.upgradeQuota, GameController.vipUpgradePerRun);
    });
  });

  group('InterstitialPolicy pacing rules', () {
    test('skips first 2 games, enforces 150s cooldown, and respects No-Ads', () {
      var currentTime = DateTime(2026, 12, 1, 12, 0, 0);
      final policy = InterstitialPolicy(
        nowProvider: () => currentTime,
      );

      // Games 1 & 2: never show
      expect(policy.canShow(noAds: false, gamesPlayed: 1), isFalse);
      expect(policy.canShow(noAds: false, gamesPlayed: 2), isFalse);

      // Game 3: allowed
      expect(policy.canShow(noAds: false, gamesPlayed: 3), isTrue);
      policy.markShown();

      // Within 150s cooldown: blocked
      currentTime = currentTime.add(const Duration(seconds: 120));
      expect(policy.canShow(noAds: false, gamesPlayed: 4), isFalse);

      // After 150s cooldown: allowed
      currentTime = currentTime.add(const Duration(seconds: 35));
      expect(policy.canShow(noAds: false, gamesPlayed: 5), isTrue);

      // No-Ads purchased: always blocked
      expect(policy.canShow(noAds: true, gamesPlayed: 99), isFalse);
    });
  });
}
