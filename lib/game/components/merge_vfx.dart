import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/mochi_theme.dart';
import '../art/cat_painter.dart';
import '../config/cat_tiers.dart';

class _SparkleParticle {
  _SparkleParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.rotation,
    required this.spin,
    required this.isStar,
  });

  double x;
  double y;
  double vx;
  double vy;
  final double size;
  final Color color;
  double rotation;
  final double spin;
  final bool isStar;
}

/// Pastel sparkle & star burst spawned on cat merge, power-up, or Fever pop.
class MergeSparkleVfx extends Component {
  MergeSparkleVfx({
    required Vector2 worldPosition,
    required this.radius,
    this.particleCount = 12,
    this.golden = false,
  })  : _origin = worldPosition.clone(),
        super(priority: 30);

  final Vector2 _origin;
  final double radius;
  final int particleCount;
  final bool golden;

  final List<_SparkleParticle> _particles = [];
  double _elapsed = 0;
  static const double _duration = 0.68;

  static const _pastelColors = [
    Color(0xFFFFE57F), // pastel yellow
    Color(0xFFFF9EBB), // sakura pink
    Color(0xFF9BE7FF), // sky cyan
    Color(0xFFCBB2FF), // lavender
    Color(0xFFA8F0C6), // mint
  ];

  static const _goldColors = [
    Color(0xFFFFF176),
    Color(0xFFFFD54F),
    Color(0xFFFFB74D),
    Color(0xFFFFFFFF),
  ];

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final rng = math.Random();
    final palette = golden ? _goldColors : _pastelColors;

    for (var i = 0; i < particleCount; i++) {
      final angle = (i / particleCount) * math.pi * 2 + (rng.nextDouble() - 0.5) * 0.4;
      final speed = (1.6 + rng.nextDouble() * 3.0) * (0.75 + radius * 0.35);
      _particles.add(
        _SparkleParticle(
          x: _origin.x + math.cos(angle) * radius * 0.25,
          y: _origin.y + math.sin(angle) * radius * 0.25,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed - 0.8,
          size: (0.20 + rng.nextDouble() * 0.24) * (0.85 + radius * 0.2),
          color: palette[rng.nextInt(palette.length)],
          rotation: rng.nextDouble() * math.pi,
          spin: (rng.nextDouble() - 0.5) * 6.0,
          isStar: i % 3 != 0,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= _duration) {
      removeFromParent();
      return;
    }

    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vx *= 0.94;
      p.vy = p.vy * 0.94 + 2.4 * dt;
      p.rotation += p.spin * dt;
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / _duration).clamp(0.0, 1.0);
    final alpha = (1.0 - t * t).clamp(0.0, 1.0);

    // Expanding soft pastel glow ring
    final ringRadius = radius * (0.55 + t * 1.15);
    canvas.drawCircle(
      Offset(_origin.x, _origin.y),
      ringRadius,
      Paint()
        ..color = (golden ? MochiColors.feverGoldLight : Colors.white)
            .withValues(alpha: alpha * 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.14 * (1.0 - t),
    );

    for (final p in _particles) {
      final s = p.size * (1.0 - t * 0.55);
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);

      final fill = Paint()..color = p.color.withValues(alpha: alpha);
      final outline = Paint()
        ..color = MochiColors.espresso.withValues(alpha: alpha * 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.035;

      if (p.isStar) {
        final star = _fourPointStar(s);
        canvas.drawPath(star, fill);
        canvas.drawPath(star, outline);
      } else {
        canvas.drawCircle(Offset.zero, s * 0.52, fill);
      }

      canvas.restore();
    }
  }

  Path _fourPointStar(double r) {
    final inner = r * 0.36;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = (i * math.pi) / 4;
      final rad = i.isEven ? r : inner;
      final px = math.cos(angle) * rad;
      final py = math.sin(angle) * rad;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    return path;
  }
}

/// Floating outlined score & combo text popup (e.g. "+120\nCOMBO x3!").
class FloatingScorePopup extends Component {
  FloatingScorePopup({
    required Vector2 worldPosition,
    required this.headline,
    this.subtitle,
    this.accentColor = MochiColors.feverGoldLight,
  })  : _pos = worldPosition.clone(),
        super(priority: 35);

  final Vector2 _pos;
  final String headline;
  final String? subtitle;
  final Color accentColor;

  double _elapsed = 0;
  static const double _duration = 0.95;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    _pos.y -= 1.25 * dt;
    if (_elapsed >= _duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / _duration).clamp(0.0, 1.0);
    final alpha = t < 0.7 ? 1.0 : ((1.0 - t) / 0.3).clamp(0.0, 1.0);
    final scale = t < 0.18
        ? 0.6 + (t / 0.18) * 0.55
        : (t < 0.32 ? 1.15 - ((t - 0.18) / 0.14) * 0.15 : 1.0);

    canvas.save();
    canvas.translate(_pos.x, _pos.y);
    // Scale from pixel space (~32px per world unit) so Skia text renders ultra crisp
    canvas.scale(scale / 34.0, scale / 34.0);

    _drawOutlinedText(
      canvas,
      text: headline,
      fontSize: 30,
      fillColor: Colors.white.withValues(alpha: alpha),
      strokeColor: MochiColors.espresso.withValues(alpha: alpha),
      yOffset: subtitle != null ? -14 : 0,
    );

    if (subtitle != null) {
      _drawOutlinedText(
        canvas,
        text: subtitle!,
        fontSize: 20,
        fillColor: accentColor.withValues(alpha: alpha),
        strokeColor: MochiColors.espresso.withValues(alpha: alpha),
        yOffset: 16,
      );
    }

    canvas.restore();
  }

  void _drawOutlinedText(
    Canvas canvas, {
    required String text,
    required double fontSize,
    required Color fillColor,
    required Color strokeColor,
    required double yOffset,
  }) {
    final strokeTp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6.0
            ..strokeJoin = StrokeJoin.round
            ..color = strokeColor,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();

    final fillTp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          color: fillColor,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();

    final offset = Offset(-fillTp.width / 2, yOffset - fillTp.height / 2);
    strokeTp.paint(canvas, offset);
    fillTp.paint(canvas, offset);
  }
}

/// Full-box golden shimmer overlay triggered when the Fever bar hits 100%.
class FeverFlashVfx extends Component {
  FeverFlashVfx() : super(priority: 32);

  double _elapsed = 0;
  static const double _duration = 0.85;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= _duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / _duration).clamp(0.0, 1.0);
    final alpha = math.sin(t * math.pi) * 0.42;
    const hw = GamePhysicsConfig.boxHalfWidth;
    final rect = Rect.fromLTRB(
      -hw,
      GamePhysicsConfig.boxTopY,
      hw,
      GamePhysicsConfig.boxBottomY,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(0.85)),
      Paint()..color = MochiColors.feverGoldLight.withValues(alpha: alpha),
    );
  }
}

/// Visual-only pull-together animation showing two exact same-tier cats gliding
/// into their midpoint before popping into the next tier.
class MergePullAnimation extends Component {
  MergePullAnimation({
    required this.tier,
    required Vector2 posA,
    required this.angleA,
    required Vector2 posB,
    required this.angleB,
    required Vector2 targetPos,
    required this.onComplete,
    this.duration = GamePhysicsConfig.mergePullDurationSeconds,
  })  : _posA = posA.clone(),
        _posB = posB.clone(),
        _target = targetPos.clone(),
        _radius = CatTiers.byTier(tier).radius,
        super(priority: 12);

  final int tier;
  final Vector2 _posA;
  final double angleA;
  final Vector2 _posB;
  final double angleB;
  final Vector2 _target;
  final double _radius;
  final double duration;
  final VoidCallback onComplete;

  double _elapsed = 0;
  bool _completed = false;

  @override
  void update(double dt) {
    super.update(dt);
    if (_completed) return;
    _elapsed += dt;
    if (_elapsed >= duration) {
      _completed = true;
      removeFromParent();
      onComplete();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / duration).clamp(0.0, 1.0);
    // Smooth ease-in-out glide into midpoint
    final ease = t * t * (3 - 2 * t);
    final curA = _posA + (_target - _posA) * ease;
    final curB = _posB + (_target - _posB) * ease;
    final scale = 1.0 + 0.08 * math.sin(t * math.pi);

    // Soft glowing merge halo at midpoint
    canvas.drawCircle(
      Offset(_target.x, _target.y),
      _radius * (0.9 + 0.55 * ease),
      Paint()..color = MochiColors.feverGoldLight.withValues(alpha: 0.32 * ease),
    );

    _drawCatAt(canvas, curA, angleA * (1.0 - ease), scale);
    _drawCatAt(canvas, curB, angleB * (1.0 - ease), scale);
  }

  void _drawCatAt(Canvas canvas, Vector2 pos, double angle, double scale) {
    canvas.save();
    canvas.translate(pos.x, pos.y);
    canvas.rotate(angle);
    canvas.scale(scale, scale);
    MochiCatArt.drawCat(
      canvas,
      tier: tier,
      center: Offset.zero,
      radius: _radius,
    );
    canvas.restore();
  }
}
