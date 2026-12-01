import 'dart:math' as math;

import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/mochi_theme.dart';
import '../art/cat_painter.dart';
import '../config/cat_tiers.dart';
import '../mochi_cat_game.dart';
import '../state/game_controller.dart';

/// Physics body + kawaii renderer for a single dropped or merged mochi cat.
class CatBody extends BodyComponent<MochiCatGame> with ContactCallbacks {
  CatBody({
    required this.tier,
    required Vector2 initialPosition,
    this.spawnPop = false,
    double initialMergeCooldown = 0.0,
  })  : _initialPosition = initialPosition.clone(),
        _tierData = CatTiers.byTier(tier),
        mergeCooldown = initialMergeCooldown,
        super(renderBody: false, priority: 5);

  final int tier;
  final Vector2 _initialPosition;
  final CatTierData _tierData;
  final bool spawnPop;

  /// Guard preventing both cats in a contact pair from double-triggering a merge.
  bool isMerging = false;

  /// Short cooldown after spawning from a merge so chain combos step visually one tier at a time.
  double mergeCooldown;

  /// Seconds alive in the box (used for danger-line grace period on fresh drops).
  double age = 0;

  // Squash & stretch animation state
  double _popTimer = 0;
  double _squishAmount = 0;
  double _blinkTimer = 2.0;
  bool _isBlinking = false;

  double get radius => _tierData.radius;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _popTimer = spawnPop ? 0.28 : 0.0;
    _blinkTimer = 1.8 + (hashCode % 35) * 0.11;
  }

  @override
  Body createBody() {
    final shapeDef = ShapeDef(
      density: GamePhysicsConfig.catDensity,
      material: SurfaceMaterial(
        friction: GamePhysicsConfig.catFriction,
        restitution: GamePhysicsConfig.catRestitution,
        rollingResistance: GamePhysicsConfig.catRollingResistance,
      ),
      enableContactEvents: true,
    );

    final bodyDef = BodyDef(
      position: _initialPosition,
      type: BodyType.dynamic,
      userData: this,
      linearDamping: GamePhysicsConfig.catLinearDamping,
      angularDamping: GamePhysicsConfig.catAngularDamping,
      sleepThreshold: GamePhysicsConfig.catSleepThreshold,
      enableSleep: true,
      // Enable continuous collision detection so dropped cats never tunnel through narrow gaps.
      isBullet: true,
    );

    return world.createBody(bodyDef)
      ..createShape(Circle(radius: _tierData.radius), shapeDef);
  }

  @override
  void beginContact(Object other, Contact contact) {
    if (other is CatBody) {
      if (!body.isValid || !other.body.isValid) return;

      // Gentle mochi impact squish on hard hits
      final relVel = (body.linearVelocity - other.body.linearVelocity).length;
      if (relVel > 3.5) {
        _squishAmount = math.min(0.16, relVel * 0.012);
      }

      if (other.tier == tier &&
          !isMerging &&
          !other.isMerging &&
          !isRemoved &&
          !other.isRemoved &&
          mergeCooldown <= 0 &&
          other.mergeCooldown <= 0 &&
          !contact.isSensorEvent) {
        // Box2D v3 dispatches beginContact AFTER the solver resolves bounce separation,
        // so allow normal single-step rebound margin while still guarding against stale positions.
        final dist = body.position.distanceTo(other.body.position);
        final maxReboundDist = radius + other.radius + 0.35;
        if (dist <= maxReboundDist) {
          isMerging = true;
          other.isMerging = true;
          game.enqueueMerge(this, other);
        }
      }
    } else {
      // Floor or wall hit squish
      if (body.isValid && body.linearVelocity.length > 4.0) {
        _squishAmount = math.min(0.14, body.linearVelocity.length * 0.010);
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    age += dt;
    if (mergeCooldown > 0) {
      mergeCooldown = math.max(0, mergeCooldown - dt);
    }

    if (body.isValid) {
      // Cap terminal speed so falling cats cannot wedge/tunnel through tight gaps.
      final vel = body.linearVelocity;
      if (vel.length2 > GamePhysicsConfig.maxFallSpeed * GamePhysicsConfig.maxFallSpeed) {
        vel.scale(GamePhysicsConfig.maxFallSpeed / vel.length);
        body.linearVelocity = vel;
      }

      // Gently suppress only tiny micro-tremors while allowing natural rolling into pockets.
      if (age > 0.6 && body.isAwake) {
        final speed = vel.length;
        final angSpeed = body.angularVelocity.abs();
        if (speed < 0.045 && angSpeed < 0.08) {
          body.linearVelocity = vel * 0.85;
          body.angularVelocity = body.angularVelocity * 0.80;
        }
      }
    }

    if (_popTimer > 0) {
      _popTimer = math.max(0, _popTimer - dt);
    }
    if (_squishAmount > 0.001) {
      _squishAmount = math.max(0, _squishAmount - dt * 1.1);
    }

    // Subtle idle blink animation
    _blinkTimer -= dt;
    if (_blinkTimer <= 0) {
      _isBlinking = !_isBlinking;
      _blinkTimer = _isBlinking ? 0.14 : (2.6 + (hashCode % 25) * 0.12);
    }
  }

  @override
  void render(Canvas canvas) {
    // Compute elastic pop + impact squish scale
    double scaleX = 1.0;
    double scaleY = 1.0;

    if (_popTimer > 0) {
      final t = 1.0 - (_popTimer / 0.28);
      // Overshoot bounce curve: 0.45 -> 1.15 -> 1.0
      final bounce = t < 0.65
          ? 0.45 + (t / 0.65) * 0.70
          : 1.15 - ((t - 0.65) / 0.35) * 0.15;
      scaleX = bounce;
      scaleY = bounce;
    } else if (_squishAmount > 0.001) {
      scaleX = 1.0 + _squishAmount;
      scaleY = 1.0 - _squishAmount * 0.75;
    }

    canvas.save();
    canvas.scale(scaleX, scaleY);

    // Highlight halo when player is selecting a cat for Remove or Upgrade
    final mode = game.controller.powerUpMode;
    final canTarget = (mode == PowerUpMode.remove) ||
        (mode == PowerUpMode.upgrade && tier < CatTiers.maxTier);
    if (canTarget) {
      final pulse = 1.08 + 0.06 * math.sin(age * 7.5);
      final ringColor = mode == PowerUpMode.remove
          ? MochiColors.dangerRed
          : MochiColors.sakuraDeep;
      canvas.drawCircle(
        Offset.zero,
        radius * pulse,
        Paint()
          ..color = ringColor.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * 0.16,
      );
    }

    // Use cached crisp sprite if available; otherwise draw directly with scale-invariant vector art
    final cachedSprite = game.getCatImage(tier);
    if (cachedSprite != null && !_isBlinking) {
      // Sprite canvas is 512x512 where body radius = 0.355 * 512 centered at (256, 286)
      // Align exact circle center and radius to world (0,0) and radius.
      final drawSize = radius / 0.355;
      final offsetX = -drawSize * 0.5;
      final offsetY = -drawSize * (286.0 / 512.0);
      paintImage(
        canvas: canvas,
        rect: Rect.fromLTWH(offsetX, offsetY, drawSize, drawSize),
        image: cachedSprite,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      );
    } else {
      MochiCatArt.drawCat(
        canvas,
        tier: tier,
        center: Offset.zero,
        radius: radius,
        isBlinking: _isBlinking,
      );
    }

    canvas.restore();
  }
}
