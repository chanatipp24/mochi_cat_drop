import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart' show Anchor;
import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/audio_service.dart';
import 'components/aim_guide.dart';
import 'components/box_container.dart';
import 'components/cat_body.dart';
import 'components/merge_vfx.dart';
import 'config/cat_tiers.dart';
import 'state/game_controller.dart';

class _MergeRequest {
  const _MergeRequest(this.catA, this.catB);

  final CatBody catA;
  final CatBody catB;
}

/// Fixed-timestep Forge2D world tuned for Box2D v3 stack stability (zero jitter, zero tunneling).
class MochiPhysicsWorld extends Forge2DWorld {
  MochiPhysicsWorld()
      : super(
          gravity: Vector2(0, GamePhysicsConfig.gravityY),
          definition: WorldDef(
            gravity: Vector2(0, GamePhysicsConfig.gravityY),
            // Crisp, firm contacts prevent small cats from squeezing through narrow gaps.
            contactHertz: 45.0,
            contactDampingRatio: 12.0,
            maxContactPushSpeed: 8.0,
            // Ignore micro-bounces below 2 m/s so stacks settle & sleep immediately.
            restitutionThreshold: 2.0,
            enableSleep: true,
            enableContinuous: true,
          ),
        ) {
    subStepCount = 8;
  }

  static const double _fixedStep = 1.0 / 60.0;
  static const double _maxFrameDt = 0.05;
  double _accumulator = 0.0;

  @override
  void update(double dt) {
    _accumulator += math.min(dt, _maxFrameDt);
    while (_accumulator >= _fixedStep) {
      physicsWorld.step(_fixedStep, subStepCount: subStepCount);
      contactEventsDispatcher.dispatch(
        physicsWorld.contactEvents,
        physicsWorld.sensorEvents,
      );
      _accumulator -= _fixedStep;
    }
  }
}

/// Core Forge2D physics engine for Mochi Cat Drop.
class MochiCatGame extends Forge2DGame<MochiPhysicsWorld> with PanDetector, TapCallbacks {
  MochiCatGame({
    required this.controller,
    required this.audio,
    this.preloadSprites = true,
  }) : super(world: MochiPhysicsWorld());

  final GameController controller;
  final AudioService audio;
  final bool preloadSprites;

  final List<_MergeRequest> _pendingMerges = [];
  final Map<int, ui.Image> _catSprites = {};
  final math.Random _rng = math.Random();

  double _aimX = 0.0;
  double _dropCooldown = 0.0;
  double _dangerTimer = 0.0;
  double _shakeTimer = 0.0;
  bool _isDragging = false;

  double get aimX => _aimX;
  bool get canDropNow => _dropCooldown <= 0.0;

  ui.Image? getCatImage(int tier) => _catSprites[tier];

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    camera.viewfinder.anchor = Anchor.center;
    _updateCameraFraming(size);

    // Load pre-rendered high-res PNG cat sprites if bundled in assets/images/cats/
    if (preloadSprites) {
      await _preloadCatSprites();
    }

    // Build static walls, box visuals, and aim guide
    await world.add(BoxBackdropVisual());
    await world.add(BoxPhysicsWalls());
    await world.add(AimGuideComponent());
    await world.add(BoxForegroundVisual());
  }

  Future<void> _preloadCatSprites() async {
    for (final tier in CatTiers.all) {
      try {
        final data = await rootBundle.load(tier.assetPath);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        _catSprites[tier.tier] = frame.image;
      } catch (_) {
        // Fallback smoothly to scale-invariant vector renderer MochiCatArt.drawCat
      }
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _updateCameraFraming(size);
  }

  void _updateCameraFraming(Vector2 viewportSize) {
    if (viewportSize.x <= 0 || viewportSize.y <= 0) return;
    // World bounding box covering hovering aim cat (-7.2) down to box bottom shadow (+7.0)
    const visibleWidth = GamePhysicsConfig.boxWidth + 1.5;
    const visibleHeight = 14.3;
    final pxPerMeterX = viewportSize.x / visibleWidth;
    final pxPerMeterY = viewportSize.y / visibleHeight;
    metersToPixels = math.min(pxPerMeterX, pxPerMeterY);
    camera.viewfinder.zoom = 1.0;
    camera.viewfinder.position = Vector2(0, -0.15);
  }

  /// Safely queues a same-tier collision to be resolved outside Box2D's step callback.
  void enqueueMerge(CatBody a, CatBody b) {
    _pendingMerges.add(_MergeRequest(a, b));
  }

  @override
  void update(double dt) {
    // Pause physics simulation during Revive / Game Over dialogs
    if (!controller.isPlaying) {
      return;
    }

    super.update(dt);

    controller.tick(dt);

    if (_dropCooldown > 0) {
      _dropCooldown = math.max(0, _dropCooldown - dt);
    }

    // 1. Drain merge queue outside physics step (prevents Box2D world-lock crash)
    if (_pendingMerges.isNotEmpty) {
      final batch = List<_MergeRequest>.from(_pendingMerges);
      _pendingMerges.clear();
      for (final req in batch) {
        _startMergeTransition(req.catA, req.catB);
      }
    }

    // 2. Check already-touching same-tier cats whose post-merge cooldown just expired
    _checkReadySameTierPairs();

    // 3. Camera shake decay after Shake power-up
    if (_shakeTimer > 0) {
      _shakeTimer = math.max(0, _shakeTimer - dt);
      final intensity = (_shakeTimer / 0.45) * 0.28;
      camera.viewfinder.position = Vector2(
        (_rng.nextDouble() - 0.5) * 2 * intensity,
        -0.15 + (_rng.nextDouble() - 0.5) * 2 * intensity,
      );
      if (_shakeTimer == 0) {
        camera.viewfinder.position = Vector2(0, -0.15);
      }
    }

    // 5. Check danger line overflow timer
    _evaluateDangerLine(dt);
  }

  /// Scans for resting same-tier cats touching after their step-by-step cooldown expires.
  void _checkReadySameTierPairs() {
    final cats = _activeCats();
    for (var i = 0; i < cats.length; i++) {
      final a = cats[i];
      if (a.isMerging || a.mergeCooldown > 0 || !a.body.isValid) continue;
      for (var j = i + 1; j < cats.length; j++) {
        final b = cats[j];
        if (b.isMerging || b.mergeCooldown > 0 || !b.body.isValid) continue;
        if (a.tier != b.tier) continue;

        final dist = a.body.position.distanceTo(b.body.position);
        final maxTouchDist = a.radius + b.radius + 0.06;
        if (dist <= maxTouchDist) {
          a.isMerging = true;
          b.isMerging = true;
          _startMergeTransition(a, b);
          break;
        }
      }
    }
  }

  void _startMergeTransition(CatBody a, CatBody b) {
    if (a.isRemoved ||
        b.isRemoved ||
        !a.isMounted ||
        !b.isMounted ||
        !a.body.isValid ||
        !b.body.isValid ||
        a.tier != b.tier) {
      a.isMerging = false;
      b.isMerging = false;
      return;
    }

    // Sanity check distance (allowing Box2D single-step rebound separation).
    final dist = a.body.position.distanceTo(b.body.position);
    final maxMergeDist = a.radius + b.radius + 0.40;
    if (dist > maxMergeDist) {
      a.isMerging = false;
      b.isMerging = false;
      return;
    }

    final tier = a.tier;
    final posA = a.body.position.clone();
    final angleA = a.body.angle;
    final posB = b.body.position.clone();
    final angleB = b.body.angle;
    final rawMid = (posA + posB) * 0.5;
    final nextRadius = tier >= CatTiers.maxTier
        ? CatTiers.byTier(tier).radius
        : CatTiers.byTier(tier + 1).radius;
    final safeMid = _clampInsideBox(rawMid, nextRadius);

    // Immediately disable physics on both cats so they never kick neighbors during pull-in
    a.body.isEnabled = false;
    b.body.isEnabled = false;
    a.removeFromParent();
    b.removeFromParent();

    // Play visible pull-together animation (0.14s), then spawn next tier with post-merge cooldown
    world.add(
      MergePullAnimation(
        tier: tier,
        posA: posA,
        angleA: angleA,
        posB: posB,
        angleB: angleB,
        targetPos: safeMid,
        onComplete: () => _completeMerge(tier, safeMid),
      ),
    );
  }

  void _completeMerge(int tier, Vector2 safePos) {
    if (!controller.isPlaying) return;

    final scoreEvent = controller.registerMerge(tier);
    audio.playMerge(scoreEvent.comboCount);
    HapticFeedback.lightImpact();

    if (tier >= CatTiers.maxTier) {
      // Double Royal Mochi King explosion!
      world.add(
        MergeSparkleVfx(
          worldPosition: safePos,
          radius: CatTiers.byTier(tier).radius * 1.4,
          particleCount: 24,
          golden: true,
        ),
      );
      world.add(
        FloatingScorePopup(
          worldPosition: safePos,
          headline: '+${scoreEvent.pointsAwarded}',
          subtitle: 'ROYAL MOCHI BURST!',
          accentColor: const Color(0xFFFFE57F),
        ),
      );
    } else {
      final nextTier = tier + 1;
      final nextData = CatTiers.byTier(nextTier);

      world.add(
        CatBody(
          tier: nextTier,
          initialPosition: safePos,
          spawnPop: true,
          initialMergeCooldown: GamePhysicsConfig.postMergeCooldownSeconds,
        ),
      );

      world.add(
        MergeSparkleVfx(
          worldPosition: safePos,
          radius: nextData.radius,
          particleCount: 10 + nextTier,
          golden: controller.isFeverActive || scoreEvent.comboCount >= 3 || nextTier >= 9,
        ),
      );

      final comboLabel = scoreEvent.comboCount >= 2
          ? (controller.isFeverActive
              ? 'FEVER x2 • COMBO x${scoreEvent.comboCount}!'
              : 'COMBO x${scoreEvent.comboCount}!')
          : (scoreEvent.newTierUnlocked
              ? 'NEW! ${nextData.nameEn}'
              : (controller.isFeverActive ? 'FEVER x2!' : null));

      world.add(
        FloatingScorePopup(
          worldPosition: safePos + Vector2(0, -nextData.radius * 0.4),
          headline: '+${scoreEvent.pointsAwarded}',
          subtitle: comboLabel,
        ),
      );
    }

    if (scoreEvent.feverTriggered) {
      _triggerFeverCelebration();
    }
  }

  /// Celebrates FEVER x2 Score mode (10s) without ever deleting or disturbing cats on the board.
  void _triggerFeverCelebration() {
    audio.playFever();
    HapticFeedback.mediumImpact();
    world.add(FeverFlashVfx());
    world.add(
      FloatingScorePopup(
        worldPosition: Vector2(0, -1.0),
        headline: 'FEVER TIME!',
        subtitle: 'SCORE x2 (10s)!',
        accentColor: const Color(0xFFFFE57F),
      ),
    );
  }

  void _evaluateDangerLine(double dt) {
    final cats = _activeCats();
    var overflowing = false;
    for (final cat in cats) {
      if (cat.age < GamePhysicsConfig.newCatDangerImmunitySeconds) continue;
      final topEdge = cat.body.position.y - cat.radius * 0.85;
      if (topEdge < GamePhysicsConfig.dangerLineY) {
        overflowing = true;
        break;
      }
    }

    if (overflowing) {
      _dangerTimer += dt;
      final progress = _dangerTimer / GamePhysicsConfig.dangerGraceSeconds;
      controller.updateDangerProgress(progress);
      if (_dangerTimer >= GamePhysicsConfig.dangerGraceSeconds) {
        _dangerTimer = 0;
        audio.playGameOver();
        controller.triggerOverflow();
      }
    } else if (_dangerTimer > 0) {
      _dangerTimer = math.max(0, _dangerTimer - dt * 2.2);
      controller.updateDangerProgress(_dangerTimer / GamePhysicsConfig.dangerGraceSeconds);
    }
  }

  // --- Input Handling (Aim, Drop, and Power-Up Target Selection) ---

  Vector2 _screenToWorld(Vector2 localPos) {
    return camera.globalToLocal(localPos);
  }

  void _updateAimFromLocal(Vector2 localPos) {
    final worldPos = _screenToWorld(localPos);
    final r = CatTiers.byTier(controller.currentTier).radius;
    final limit = GamePhysicsConfig.boxHalfWidth - r - 0.08;
    _aimX = worldPos.x.clamp(-limit, limit);
  }

  @override
  void onPanStart(DragStartInfo info) {
    if (!controller.isPlaying || controller.powerUpMode != PowerUpMode.none) {
      return;
    }
    _isDragging = true;
    _updateAimFromLocal(info.eventPosition.widget);
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (!_isDragging || !controller.isPlaying || controller.powerUpMode != PowerUpMode.none) {
      return;
    }
    _updateAimFromLocal(info.eventPosition.widget);
  }

  @override
  void onPanEnd(DragEndInfo info) {
    if (!_isDragging) return;
    _isDragging = false;
    if (controller.isPlaying && controller.powerUpMode == PowerUpMode.none) {
      _dropCurrentCat();
    }
  }

  @override
  void onPanCancel() {
    _isDragging = false;
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (!controller.isPlaying) return;

    final worldPos = _screenToWorld(event.localPosition);

    if (controller.powerUpMode != PowerUpMode.none) {
      _handlePowerUpTap(worldPos);
      return;
    }

    _updateAimFromLocal(event.localPosition);
    _dropCurrentCat();
  }

  void _dropCurrentCat() {
    if (!canDropNow || !controller.isPlaying) return;
    final tier = controller.consumeDroppedCat();
    final data = CatTiers.byTier(tier);
    final limit = GamePhysicsConfig.boxHalfWidth - data.radius - 0.08;
    final spawnX = _aimX.clamp(-limit, limit);

    world.add(
      CatBody(
        tier: tier,
        initialPosition: Vector2(spawnX, GamePhysicsConfig.spawnY),
      ),
    );
    _dropCooldown = GamePhysicsConfig.dropCooldownSeconds;
    // Keep hovering aim marker clamped for the newly queued cat's radius.
    final nextR = CatTiers.byTier(controller.currentTier).radius;
    final nextLimit = GamePhysicsConfig.boxHalfWidth - nextR - 0.08;
    _aimX = _aimX.clamp(-nextLimit, nextLimit);
    audio.playDrop();
    HapticFeedback.selectionClick();
  }

  void _handlePowerUpTap(Vector2 worldTap) {
    final mode = controller.powerUpMode;
    final cats = _activeCats();
    CatBody? hitCat;
    double bestDist = double.infinity;

    for (final cat in cats) {
      if (mode == PowerUpMode.upgrade && cat.tier >= CatTiers.maxTier) {
        continue;
      }
      final dist = cat.body.position.distanceTo(worldTap);
      // Generous forgiving touch radius for small cats
      final hitRadius = math.max(cat.radius * 1.25, 0.85);
      if (dist <= hitRadius && dist < bestDist) {
        bestDist = dist;
        hitCat = cat;
      }
    }

    if (hitCat == null) return;

    if (mode == PowerUpMode.remove) {
      if (!controller.consumeRemove()) return;
      hitCat.isMerging = true;
      final pos = hitCat.body.position.clone();
      final r = hitCat.radius;
      hitCat.removeFromParent();
      audio.playPowerUp();
      HapticFeedback.mediumImpact();
      world.add(MergeSparkleVfx(worldPosition: pos, radius: r * 1.1, particleCount: 12));
      world.add(
        FloatingScorePopup(
          worldPosition: pos,
          headline: 'POOF!',
          accentColor: const Color(0xFFFFB7C5),
        ),
      );
    } else if (mode == PowerUpMode.upgrade) {
      if (!controller.consumeUpgrade()) return;
      hitCat.isMerging = true;
      final pos = hitCat.body.position.clone();
      final nextTier = (hitCat.tier + 1).clamp(1, CatTiers.maxTier);
      final nextData = CatTiers.byTier(nextTier);
      hitCat.removeFromParent();

      final safePos = _clampInsideBox(pos, nextData.radius);
      world.add(CatBody(tier: nextTier, initialPosition: safePos, spawnPop: true));
      final unlocked = controller.recordTierReached(nextTier);
      controller.addBonusScore(nextData.mergeScore);

      audio.playPowerUp();
      HapticFeedback.mediumImpact();
      world.add(
        MergeSparkleVfx(
          worldPosition: safePos,
          radius: nextData.radius * 1.1,
          particleCount: 16,
          golden: true,
        ),
      );
      world.add(
        FloatingScorePopup(
          worldPosition: safePos,
          headline: 'LEVEL UP!',
          subtitle: unlocked ? 'NEW! ${nextData.nameEn}' : nextData.nameEn,
        ),
      );
    }
  }

  // --- Power-Up, Revive & Reset Actions Called by UI ---

  /// Applies controlled horizontal + gentle upward impulses to jostle cats cleanly inside the box.
  void triggerShakeBox() {
    final cats = _activeCats();
    for (final cat in cats) {
      final mass = cat.body.mass;
      final ix = (_rng.nextDouble() - 0.5) * 14.0 * mass;
      final iy = -(3.5 + _rng.nextDouble() * 4.5) * mass;
      cat.body.applyLinearImpulse(Vector2(ix, iy));

      // Clamp velocity so cats can never tunnel or launch out of the box
      final v = cat.body.linearVelocity;
      if (v.length > 12.0) {
        v.scale(12.0 / v.length);
        cat.body.linearVelocity = v;
      }
    }
    _shakeTimer = 0.45;
    audio.playPowerUp();
    HapticFeedback.heavyImpact();
  }

  /// Clears the topmost ~30% of cats when the player watches a Revive ad.
  void executeReviveClear() {
    final cats = _activeCats();
    cats.sort((a, b) => a.body.position.y.compareTo(b.body.position.y));
    final countToRemove = math.max(2, (cats.length * 0.35).ceil());
    final targets = cats.take(countToRemove).toList();

    for (final cat in targets) {
      if (cat.isRemoved) continue;
      cat.isMerging = true;
      final pos = cat.body.position.clone();
      final r = cat.radius;
      cat.removeFromParent();
      world.add(
        MergeSparkleVfx(
          worldPosition: pos,
          radius: r * 1.2,
          particleCount: 12,
          golden: true,
        ),
      );
    }

    _dangerTimer = 0;
    _dropCooldown = 0.5;
    controller.completeRevive();
    audio.playFever();
    world.add(
      FloatingScorePopup(
        worldPosition: Vector2(0, -1.5),
        headline: 'REVIVED!',
        subtitle: 'Keep Dropping!',
      ),
    );
  }

  /// Clears all cats & VFX for a brand-new run.
  void restartGame() {
    _pendingMerges.clear();
    _dangerTimer = 0;
    _dropCooldown = 0.25;
    _aimX = 0;
    _shakeTimer = 0;
    camera.viewfinder.position = Vector2(0, -0.15);

    for (final child in world.children.toList()) {
      if (child is CatBody ||
          child is MergePullAnimation ||
          child is MergeSparkleVfx ||
          child is FloatingScorePopup ||
          child is FeverFlashVfx) {
        child.removeFromParent();
      }
    }
    controller.startNewGame();
  }

  List<CatBody> _activeCats() {
    return world.children.whereType<CatBody>().where((c) => !c.isRemoved && c.isMounted).toList();
  }

  Vector2 _clampInsideBox(Vector2 pos, double radius) {
    final maxX = GamePhysicsConfig.boxHalfWidth - radius - 0.04;
    final clampedX = pos.x.clamp(-maxX, maxX).toDouble();
    final clampedY = pos.y
        .clamp(
          GamePhysicsConfig.boxTopY + radius * 0.5,
          GamePhysicsConfig.boxBottomY - radius - 0.04,
        )
        .toDouble();
    return Vector2(clampedX, clampedY);
  }
}
