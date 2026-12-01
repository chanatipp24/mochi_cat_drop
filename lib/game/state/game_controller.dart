import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../services/storage_service.dart';
import '../config/cat_tiers.dart';

enum PowerUpMode { none, remove, upgrade }

enum GamePhase { playing, revivePrompt, gameOver }

/// Result returned when a merge is processed by [GameController].
class MergeScoreEvent {
  const MergeScoreEvent({
    required this.pointsAwarded,
    required this.comboCount,
    required this.feverTriggered,
    required this.newTierUnlocked,
    required this.resultingTier,
  });

  final int pointsAwarded;
  final int comboCount;
  final bool feverTriggered;
  final bool newTierUnlocked;
  final int resultingTier;
}

/// Bridges the Flame Forge2D simulation with Flutter HUD overlays and persistence.
class GameController extends ChangeNotifier {
  GameController({
    required this.storage,
    Random? random,
  }) : _random = random ?? Random() {
    _bestScore = storage.bestScore;
    _unlockedTiers = Set<int>.from(storage.unlockedTiers);
    if (_unlockedTiers.isEmpty) {
      _unlockedTiers.add(1);
    }
    _gamesPlayed = storage.gamesPlayed;
    _rollInitialCats();
  }

  final StorageService storage;
  final Random _random;

  int _score = 0;
  int _bestScore = 0;
  int _highestTierThisRun = 1;
  int _currentTier = 1;
  int _nextTier = 1;
  int _dropsCount = 0;

  // Combo & Fever (10s x2 Score bonus when Fever bar hits 100% — never deletes player's cats!)
  static const double feverDurationSeconds = 10.0;
  int _comboCount = 0;
  double _comboTimeLeft = 0;
  double _feverProgress = 0; // 0.0 .. 1.0
  double _feverTimeLeft = 0; // > 0 while FEVER x2 is active

  // Danger line state
  double _dangerProgress = 0; // 0.0 .. 1.0

  // Power-ups & Revive (VIP No-Ads players receive generous per-run quotas with zero ads)
  static const int vipShakePerRun = 3;
  static const int vipRemovePerRun = 2;
  static const int vipUpgradePerRun = 2;

  int _shakeQuota = 1;
  int _removeQuota = 0;
  int _upgradeQuota = 0;
  PowerUpMode _powerUpMode = PowerUpMode.none;
  bool _reviveUsed = false;
  GamePhase _phase = GamePhase.playing;
  bool _newBestThisRun = false;

  // Collection & Session tracking
  Set<int> _unlockedTiers = {1};
  int _gamesPlayed = 0;

  // Getters
  int get score => _score;
  int get bestScore => _bestScore;
  int get highestTierThisRun => _highestTierThisRun;
  int get currentTier => _currentTier;
  int get nextTier => _nextTier;
  int get dropsCount => _dropsCount;
  int get comboCount => _comboCount;
  bool get isFeverActive => _feverTimeLeft > 0;
  double get feverTimeLeft => _feverTimeLeft;
  double get feverProgress => isFeverActive
      ? (_feverTimeLeft / feverDurationSeconds).clamp(0.0, 1.0)
      : _feverProgress;
  int get feverPercent => (feverProgress * 100).round().clamp(0, 100);
  double get dangerProgress => _dangerProgress;
  bool get isInDanger => _dangerProgress > 0.05;
  int get shakeQuota => _shakeQuota;
  int get removeQuota => _removeQuota;
  int get upgradeQuota => _upgradeQuota;
  PowerUpMode get powerUpMode => _powerUpMode;
  bool get reviveUsed => _reviveUsed;
  GamePhase get phase => _phase;
  bool get isPlaying => _phase == GamePhase.playing;
  bool get newBestThisRun => _newBestThisRun;
  Set<int> get unlockedTiers => Set.unmodifiable(_unlockedTiers);
  int get gamesPlayed => _gamesPlayed;

  void _rollInitialCats() {
    _currentTier = CatTiers.randomDroppableTier(_random, dropsSoFar: 0);
    _nextTier = CatTiers.randomDroppableTier(_random, dropsSoFar: 1);
    _unlockTier(_currentTier);
    _unlockTier(_nextTier);
  }

  /// Resets state for a fresh game session.
  void startNewGame({bool? isVip}) {
    final vip = isVip ?? storage.noAds;
    _score = 0;
    _highestTierThisRun = 1;
    _dropsCount = 0;
    _comboCount = 0;
    _comboTimeLeft = 0;
    _feverProgress = 0;
    _feverTimeLeft = 0;
    _dangerProgress = 0;
    _shakeQuota = vip ? vipShakePerRun : 1;
    _removeQuota = vip ? vipRemovePerRun : 0;
    _upgradeQuota = vip ? vipUpgradePerRun : 0;
    _powerUpMode = PowerUpMode.none;
    _reviveUsed = false;
    _phase = GamePhase.playing;
    _newBestThisRun = false;
    _rollInitialCats();
    notifyListeners();
  }

  /// Grants VIP power-up quotas immediately if the player upgrades to No-Ads mid-run.
  void applyVipQuotas() {
    if (_shakeQuota < vipShakePerRun) _shakeQuota = vipShakePerRun;
    if (_removeQuota < vipRemovePerRun) _removeQuota = vipRemovePerRun;
    if (_upgradeQuota < vipUpgradePerRun) _upgradeQuota = vipUpgradePerRun;
    notifyListeners();
  }

  /// Advances current -> next cat after a drop and returns the tier that was dropped.
  int consumeDroppedCat() {
    final dropped = _currentTier;
    _dropsCount++;
    _currentTier = _nextTier;
    _nextTier = CatTiers.randomDroppableTier(_random, dropsSoFar: _dropsCount);
    _unlockTier(_nextTier);
    if (dropped > _highestTierThisRun) {
      _highestTierThisRun = dropped;
    }
    notifyListeners();
    return dropped;
  }

  /// Tick combo window and active Fever countdown from the game loop.
  void tick(double dt) {
    if (_comboTimeLeft > 0) {
      _comboTimeLeft -= dt;
      if (_comboTimeLeft <= 0) {
        _comboTimeLeft = 0;
        _comboCount = 0;
      }
    }
    if (_feverTimeLeft > 0) {
      final prevSec = _feverTimeLeft.ceil();
      _feverTimeLeft = max(0, _feverTimeLeft - dt);
      if (_feverTimeLeft == 0) {
        _feverProgress = 0;
        notifyListeners();
      } else if (_feverTimeLeft.ceil() != prevSec) {
        notifyListeners();
      }
    }
  }

  /// Updates danger progress (0..1) and transitions to revive/gameOver when full.
  void updateDangerProgress(double progress) {
    final clamped = progress.clamp(0.0, 1.0);
    if ((clamped - _dangerProgress).abs() > 0.01) {
      _dangerProgress = clamped;
      notifyListeners();
    }
  }

  /// Registers a merge between two cats of [sourceTier].
  MergeScoreEvent registerMerge(int sourceTier) {
    if (_comboTimeLeft > 0) {
      _comboCount++;
    } else {
      _comboCount = 1;
    }
    _comboTimeLeft = GamePhysicsConfig.comboWindowSeconds;

    final isMaxBurst = sourceTier >= CatTiers.maxTier;
    final resultingTier = isMaxBurst ? CatTiers.maxTier : sourceTier + 1;
    final baseScore = isMaxBurst
        ? GamePhysicsConfig.maxTierBurstBonus
        : CatTiers.byTier(resultingTier).mergeScore;

    // Combo bonus scaling: x1 = 100%, x2 = 150%, x3 = 200%, etc. (doubled during FEVER!)
    final comboMultiplier = 1.0 + (_comboCount - 1) * 0.5;
    final feverMultiplier = isFeverActive ? 2.0 : 1.0;
    final points = (baseScore * comboMultiplier * feverMultiplier).round();
    _addScore(points);

    if (resultingTier > _highestTierThisRun) {
      _highestTierThisRun = resultingTier;
    }
    final unlockedNow = _unlockTier(resultingTier);

    // Fever charge calculation (when not already in active Fever countdown)
    var feverTriggered = false;
    if (!isFeverActive) {
      final feverGain = isMaxBurst
          ? 0.50
          : (0.08 + sourceTier * 0.018 + (_comboCount - 1) * 0.035);
      _feverProgress += feverGain;
      if (_feverProgress >= 1.0) {
        _feverProgress = 1.0;
        _feverTimeLeft = feverDurationSeconds;
        feverTriggered = true;
      }
    }

    notifyListeners();
    return MergeScoreEvent(
      pointsAwarded: points,
      comboCount: _comboCount,
      feverTriggered: feverTriggered,
      newTierUnlocked: unlockedNow,
      resultingTier: resultingTier,
    );
  }

  /// Awards bonus score (e.g., Fever clear or Upgrade).
  void addBonusScore(int points) {
    if (points <= 0) return;
    _addScore(points);
    notifyListeners();
  }

  /// Unlocks a tier (e.g. via Upgrade power-up).
  bool recordTierReached(int tier) {
    if (tier > _highestTierThisRun) {
      _highestTierThisRun = tier;
    }
    final unlocked = _unlockTier(tier);
    notifyListeners();
    return unlocked;
  }

  void _addScore(int delta) {
    _score += delta;
    if (_score > _bestScore) {
      _bestScore = _score;
      _newBestThisRun = true;
      storage.setBestScore(_bestScore);
    }
  }

  bool _unlockTier(int tier) {
    if (tier < 1 || tier > CatTiers.maxTier) return false;
    final added = _unlockedTiers.add(tier);
    if (added) {
      storage.setUnlockedTiers(_unlockedTiers);
    }
    return added;
  }

  // --- Power-Up Quotas & Targeting ---

  bool consumeShake() {
    if (_shakeQuota <= 0) return false;
    _shakeQuota--;
    notifyListeners();
    return true;
  }

  void grantShakeReward() {
    _shakeQuota++;
    notifyListeners();
  }

  void grantRemoveReward() {
    _removeQuota++;
    _powerUpMode = PowerUpMode.remove;
    notifyListeners();
  }

  void grantUpgradeReward() {
    _upgradeQuota++;
    _powerUpMode = PowerUpMode.upgrade;
    notifyListeners();
  }

  void enterPowerUpMode(PowerUpMode mode) {
    if (_phase != GamePhase.playing) return;
    _powerUpMode = mode;
    notifyListeners();
  }

  void cancelPowerUpMode() {
    if (_powerUpMode == PowerUpMode.none) return;
    _powerUpMode = PowerUpMode.none;
    notifyListeners();
  }

  bool consumeRemove() {
    if (_removeQuota <= 0) return false;
    _removeQuota--;
    _powerUpMode = PowerUpMode.none;
    notifyListeners();
    return true;
  }

  bool consumeUpgrade() {
    if (_upgradeQuota <= 0) return false;
    _upgradeQuota--;
    _powerUpMode = PowerUpMode.none;
    notifyListeners();
    return true;
  }

  // --- Game Over & Revive ---

  void triggerOverflow() {
    if (_phase != GamePhase.playing) return;
    _powerUpMode = PowerUpMode.none;
    if (!_reviveUsed) {
      _phase = GamePhase.revivePrompt;
    } else {
      _finalizeGameOver();
    }
    notifyListeners();
  }

  void completeRevive() {
    _reviveUsed = true;
    _dangerProgress = 0;
    _phase = GamePhase.playing;
    notifyListeners();
  }

  void declineRevive() {
    _finalizeGameOver();
    notifyListeners();
  }

  void _finalizeGameOver() {
    _phase = GamePhase.gameOver;
    _gamesPlayed++;
    storage.setGamesPlayed(_gamesPlayed);
  }

  /// Clears saved progress when user requests reset in Settings.
  Future<void> resetCollectionAndBest() async {
    await storage.resetProgress();
    _bestScore = 0;
    _unlockedTiers = {1, _currentTier, _nextTier};
    await storage.setUnlockedTiers(_unlockedTiers);
    notifyListeners();
  }
}
