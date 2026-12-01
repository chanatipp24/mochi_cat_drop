import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/mochi_theme.dart';

/// Japanese mochi cafe pastel vertical-striped wallpaper with scattered soft paw prints.
class MochiCafeBackground extends StatelessWidget {
  const MochiCafeBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CafeWallpaperPainter(),
      child: child,
    );
  }
}

class _CafeWallpaperPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Base warm cream
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = MochiColors.creamBg,
    );

    // Soft pastel vertical stripes
    const stripeWidth = 34.0;
    final stripePaint = Paint()..color = MochiColors.creamStripe.withValues(alpha: 0.72);
    for (double x = 0; x < size.width; x += stripeWidth * 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, stripeWidth, size.height), stripePaint);
    }

    // Subtle warm sunlit radial vignette from top center
    final glowRect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      glowRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.55),
          radius: 1.05,
          colors: [
            Color(0x55FFFFFF),
            Color(0x00FFF4DC),
            Color(0x22E8B58A),
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(glowRect),
    );

    // Soft scattered paw prints
    final pawPaint = Paint()..color = MochiColors.pawTint.withValues(alpha: 0.42);
    const pawPositions = [
      (0.10, 0.08, -0.25, 13.0),
      (0.52, 0.05, 0.18, 12.0),
      (0.84, 0.14, -0.15, 14.0),
      (0.62, 0.11, 0.30, 11.0),
      (0.91, 0.25, -0.20, 14.0),
      (0.06, 0.36, 0.22, 12.0),
      (0.95, 0.50, -0.25, 12.0),
      (0.04, 0.58, 0.14, 13.0),
      (0.12, 0.86, -0.18, 13.0),
      (0.88, 0.84, 0.20, 14.0),
    ];

    for (final (nx, ny, rot, r) in pawPositions) {
      _drawPawPrint(
        canvas,
        Offset(size.width * nx, size.height * ny),
        r,
        rot,
        pawPaint,
      );
    }
  }

  void _drawPawPrint(
    Canvas canvas,
    Offset center,
    double r,
    double angle,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    // Main pad
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, r * 0.24), width: r * 1.1, height: r * 0.82),
      paint,
    );
    // 3 cute toe beans
    canvas.drawCircle(Offset(-r * 0.46, -r * 0.28), r * 0.24, paint);
    canvas.drawCircle(Offset(0, -r * 0.46), r * 0.26, paint);
    canvas.drawCircle(Offset(r * 0.46, -r * 0.28), r * 0.24, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Reusable glossy tactile kawaii card container matching the mockup's rounded wood-outlined pills.
class MochiPillBox extends StatelessWidget {
  const MochiPillBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    this.borderRadius = 24,
    this.backgroundColor = MochiColors.creamCard,
    this.borderColor = MochiColors.espresso,
    this.borderWidth = 2.6,
    this.shadowColor = const Color(0x308B5A3C),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final Color shadowColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            offset: const Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Outlined kawaii heading text (white/cream fill with crisp espresso border).
class OutlinedMochiText extends StatelessWidget {
  const OutlinedMochiText(
    this.text, {
    super.key,
    required this.fontSize,
    this.fillColor = Colors.white,
    this.strokeColor = MochiColors.espresso,
    this.strokeWidth = 3.5,
    this.fontWeight = FontWeight.w900,
    this.letterSpacing = 0.2,
  });

  final String text;
  final double fontSize;
  final Color fillColor;
  final Color strokeColor;
  final double strokeWidth;
  final FontWeight fontWeight;
  final double letterSpacing;

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: 1.05,
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          style: baseStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..color = strokeColor,
          ),
        ),
        Text(
          text,
          style: baseStyle.copyWith(color: fillColor),
        ),
      ],
    );
  }
}

/// Formats integer score with comma separators (e.g. 12450 -> "12,450").
String formatScore(int value) {
  final str = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    final rev = str.length - i;
    buf.write(str[i]);
    if (rev > 1 && rev % 3 == 1) {
      buf.write(',');
    }
  }
  return buf.toString();
}

/// Little animated scale-on-tap tactile wrapper for chunky kawaii buttons.
class BouncyTap extends StatefulWidget {
  const BouncyTap({
    super.key,
    required this.onTap,
    required this.child,
    this.enabled = true,
  });

  final VoidCallback? onTap;
  final Widget child;
  final bool enabled;

  @override
  State<BouncyTap> createState() => _BouncyTapState();
}

class _BouncyTapState extends State<BouncyTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            }
          : null,
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Opacity(
          opacity: widget.enabled ? 1.0 : 0.55,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Soft rotating sunburst glow used behind featured cats on Home & Game Over screens.
class SoftHalo extends StatelessWidget {
  const SoftHalo({super.key, required this.size, required this.child});

  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.9),
                  MochiColors.feverGoldLight.withValues(alpha: 0.25),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),
          Transform.rotate(angle: math.pi / 12, child: child),
        ],
      ),
    );
  }
}
