import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/mochi_theme.dart';
import '../art/cat_painter.dart';
import '../config/cat_tiers.dart';
import '../mochi_cat_game.dart';
import '../state/game_controller.dart';

/// Displays the hovering cat ready to drop + vertical dotted aim line & pointer arrow.
class AimGuideComponent extends Component with HasGameReference<MochiCatGame> {
  AimGuideComponent() : super(priority: 15);

  double _hoverTime = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _hoverTime += dt;
  }

  @override
  void render(Canvas canvas) {
    if (!game.controller.isPlaying ||
        game.controller.powerUpMode != PowerUpMode.none ||
        !game.canDropNow) {
      return;
    }

    final tier = game.controller.currentTier;
    final tierData = CatTiers.byTier(tier);
    final aimX = game.aimX;
    const spawnY = GamePhysicsConfig.spawnY;

    // 1. Vertical dotted brown guide line down into the box (matching mockup)
    final dotPaint = Paint()
      ..color = MochiColors.cocoa.withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;

    final startY = spawnY + tierData.radius + 0.25;
    final endY = GamePhysicsConfig.boxBottomY - 0.6;
    const step = 0.34;
    for (var y = startY; y < endY - 0.4; y += step) {
      canvas.drawCircle(Offset(aimX, y), 0.055, dotPaint);
    }

    // Little downward arrowhead midway down the dotted line
    final arrowY = math.min(GamePhysicsConfig.dangerLineY + 1.5, endY - 0.5);
    final arrowPath = Path()
      ..moveTo(aimX - 0.18, arrowY - 0.14)
      ..lineTo(aimX + 0.18, arrowY - 0.14)
      ..lineTo(aimX, arrowY + 0.16)
      ..close();
    canvas.drawPath(arrowPath, dotPaint);

    // 2. Hovering mochi cat with gentle breathing bob
    final bobY = math.sin(_hoverTime * 3.6) * 0.08;
    MochiCatArt.drawCat(
      canvas,
      tier: tier,
      center: Offset(aimX, spawnY + bobY),
      radius: tierData.radius,
    );
  }
}
