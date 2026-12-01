import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/mochi_theme.dart';
import '../config/cat_tiers.dart';
import '../mochi_cat_game.dart';

/// Static physics walls (left, right, bottom) for the mochi box.
class BoxPhysicsWalls extends BodyComponent<MochiCatGame> {
  BoxPhysicsWalls() : super(renderBody: false);

  @override
  Body createBody() {
    const hw = GamePhysicsConfig.boxHalfWidth;
    const top = GamePhysicsConfig.boxTopY - 2.0; // Extend walls slightly up to prevent shake spill
    const bottom = GamePhysicsConfig.boxBottomY;
    const t = GamePhysicsConfig.wallThickness;

    final bodyDef = BodyDef(
      type: BodyType.static,
      position: Vector2.zero(),
      userData: this,
    );
    final body = world.createBody(bodyDef);

    // Bottom floor (sturdy base grip so bottom cats don't get shoved apart like hockey pucks)
    body.createShape(
      Polygon.offsetBox(
        hw + t,
        t / 2,
        center: Vector2(0, bottom + t / 2),
      ),
      ShapeDef(
        material: SurfaceMaterial(
          friction: 0.48,
          restitution: 0.04,
          rollingResistance: 0.14,
        ),
        enableContactEvents: true,
      ),
    );

    // Left wall
    final wallHalfH = (bottom - top) / 2 + t / 2;
    final wallCenterY = (bottom + top) / 2;
    body.createShape(
      Polygon.offsetBox(
        t / 2,
        wallHalfH,
        center: Vector2(-hw - t / 2, wallCenterY),
      ),
      ShapeDef(
        material: SurfaceMaterial(
          friction: 0.22,
          restitution: 0.05,
          rollingResistance: 0.04,
        ),
        enableContactEvents: true,
      ),
    );

    // Right wall
    body.createShape(
      Polygon.offsetBox(
        t / 2,
        wallHalfH,
        center: Vector2(hw + t / 2, wallCenterY),
      ),
      ShapeDef(
        material: SurfaceMaterial(
          friction: 0.22,
          restitution: 0.05,
          rollingResistance: 0.04,
        ),
        enableContactEvents: true,
      ),
    );

    return body;
  }
}

/// Visual backdrop layer of the Japanese wooden glass display box (behind cats).
class BoxBackdropVisual extends Component with HasGameReference<MochiCatGame> {
  BoxBackdropVisual() : super(priority: -10);

  @override
  void render(Canvas canvas) {
    const hw = GamePhysicsConfig.boxHalfWidth;
    const top = GamePhysicsConfig.boxTopY;
    const bottom = GamePhysicsConfig.boxBottomY;

    final innerRect = Rect.fromLTRB(-hw, top, hw, bottom);
    final innerRRect = RRect.fromRectAndRadius(innerRect, const Radius.circular(0.85));

    // Soft warm drop shadow under box
    final shadowRect = Rect.fromLTRB(-hw - 0.35, bottom - 0.1, hw + 0.35, bottom + 0.85);
    canvas.drawOval(
      shadowRect,
      Paint()..color = const Color(0x286D4329),
    );

    // Back translucent glass panel
    final glassGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0x99FFFDF9),
        Color(0x66FFF4E0),
        Color(0x88FCE7CA),
      ],
    ).createShader(innerRect);
    canvas.drawRRect(innerRRect, Paint()..shader = glassGradient);

    // Subtle glass top rim perspective line (like a real acrylic cafe jar)
    final topRimRect = Rect.fromLTRB(-hw + 0.22, top + 0.18, hw - 0.22, top + 1.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(topRimRect, const Radius.circular(0.45)),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.08,
    );

    // Diagonal glass sheen highlight
    canvas.save();
    canvas.clipRRect(innerRRect);
    final sheenPath = Path()
      ..moveTo(-hw + 0.45, top)
      ..lineTo(-hw + 1.65, top)
      ..lineTo(-hw + 0.95, bottom)
      ..lineTo(-hw + 0.15, bottom)
      ..close();
    canvas.drawPath(sheenPath, Paint()..color = Colors.white.withValues(alpha: 0.24));
    canvas.restore();
  }
}

/// Foreground wooden rim & animated red dashed danger line (rendered on top of cats).
class BoxForegroundVisual extends Component with HasGameReference<MochiCatGame> {
  BoxForegroundVisual() : super(priority: 20);

  double _pulseTime = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _pulseTime += dt;
  }

  @override
  void render(Canvas canvas) {
    const hw = GamePhysicsConfig.boxHalfWidth;
    const top = GamePhysicsConfig.boxTopY;
    const bottom = GamePhysicsConfig.boxBottomY;
    const dangerY = GamePhysicsConfig.dangerLineY;

    // 1. Dashed red danger line
    final dangerProgress = game.controller.dangerProgress;
    final inDanger = dangerProgress > 0.04;
    final blink = inDanger
        ? 0.55 + 0.45 * math.sin(_pulseTime * (8 + dangerProgress * 12)).abs()
        : 0.72;
    final lineColor = MochiColors.dangerRed.withValues(alpha: blink);

    final dashPaint = Paint()
      ..color = lineColor
      ..strokeWidth = inDanger ? 0.13 : 0.09
      ..strokeCap = StrokeCap.round;

    const dashLen = 0.36;
    const gapLen = 0.28;
    var x = -hw + 0.2;
    while (x < hw - 0.2) {
      final xEnd = math.min(x + dashLen, hw - 0.2);
      canvas.drawLine(Offset(x, dangerY), Offset(xEnd, dangerY), dashPaint);
      x += dashLen + gapLen;
    }

    // Danger countdown bar just above the red line when overflowing
    if (inDanger) {
      final barWidth = (hw * 1.4) * (1.0 - dangerProgress).clamp(0.0, 1.0);
      final bgRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, dangerY - 0.34), width: hw * 1.4, height: 0.20),
        const Radius.circular(0.10),
      );
      canvas.drawRRect(bgRect, Paint()..color = Colors.white.withValues(alpha: 0.85));
      if (barWidth > 0.05) {
        final fillRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(-hw * 0.7, dangerY - 0.44, barWidth, 0.20),
          const Radius.circular(0.10),
        );
        canvas.drawRRect(fillRect, Paint()..color = MochiColors.dangerRed);
      }
      canvas.drawRRect(
        bgRect,
        Paint()
          ..color = MochiColors.espresso
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.05,
      );
    }

    // 2. Warm wooden outer frame (matching mockup's chunky rounded wood jar)
    const frameW = 0.40;
    final frameRect = Rect.fromLTRB(
      -hw - frameW / 2,
      top - frameW / 2,
      hw + frameW / 2,
      bottom + frameW / 2,
    );
    final frameRRect = RRect.fromRectAndRadius(frameRect, const Radius.circular(1.05));

    // Wood base gradient stroke
    final woodGrad = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        MochiColors.woodLight,
        MochiColors.woodMid,
        MochiColors.woodDark,
      ],
    ).createShader(frameRect);

    // Outer espresso outline
    canvas.drawRRect(
      frameRRect,
      Paint()
        ..color = MochiColors.espresso
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameW + 0.16,
    );
    // Warm wood body
    canvas.drawRRect(
      frameRRect,
      Paint()
        ..shader = woodGrad
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameW,
    );
    // Inner subtle wood grain highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        frameRect.deflate(0.06),
        const Radius.circular(0.98),
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.07,
    );
    // Crisp inner glass rim line
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(-hw, top, hw, bottom),
        const Radius.circular(0.84),
      ),
      Paint()
        ..color = MochiColors.espresso.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.06,
    );
  }
}
