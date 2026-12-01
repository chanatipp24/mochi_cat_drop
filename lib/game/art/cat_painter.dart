import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/mochi_theme.dart';
import '../config/cat_tiers.dart';

/// Shared kawaii Japanese cafe mochi cat art renderer.
///
/// Draws each of the 11 tiers centered at [center] with physics body radius [radius].
/// Ears, crowns, leaves, and fluff sit neatly around the circle edge so visual shapes
/// align naturally with Forge2D circular hitboxes.
class MochiCatArt {
  MochiCatArt._();

  static const Color outlineColor = MochiColors.espresso;

  static void drawCat(
    Canvas canvas, {
    required int tier,
    required Offset center,
    required double radius,
    bool silhouette = false,
    bool isBlinking = false,
  }) {
    final data = CatTiers.byTier(tier);
    final strokeW = radius * 0.084;
    // Draw the body & outer stroke flush inside [radius] so the dark outer rim
    // matches the Forge2D circular collision hitbox 1:1 (zero visual overhang).
    final bodyR = radius - strokeW * 0.5;

    canvas.save();
    canvas.translate(center.dx, center.dy);

    if (silhouette) {
      _drawSilhouette(canvas, tier: tier, radius: bodyR);
      canvas.restore();
      return;
    }

    // 1. Back accessories (tail for Sakura Tabby, behind body)
    if (tier == 3) {
      _drawCurledTail(canvas, bodyR, data.primaryColor, data.secondaryColor, strokeW);
    }

    // 2. Ears (behind main head outline)
    _drawEars(canvas, tier: tier, data: data, r: bodyR, strokeW: strokeW);

    // 3. Main mochi body (scalloped cloud for Ragdoll tier 9, smooth squishy circle for others)
    if (tier == 9) {
      _drawFluffyRagdollBody(canvas, data: data, r: bodyR, strokeW: strokeW);
    } else {
      _drawStandardBody(canvas, tier: tier, data: data, r: bodyR, strokeW: strokeW);
    }

    // 4. Markings / patches / masks clipped inside main circle
    canvas.save();
    final clipPath = tier == 9
        ? _buildFluffyPath(bodyR)
        : (Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: bodyR * 0.985)));
    canvas.clipPath(clipPath);
    _drawMarkings(canvas, tier: tier, data: data, r: bodyR);
    _drawGlossAndShadow(canvas, r: bodyR);
    canvas.restore();

    // 5. Crisp espresso outer rim
    final rimPaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    if (tier == 9) {
      canvas.drawPath(_buildFluffyPath(bodyR), rimPaint);
    } else {
      canvas.drawCircle(Offset.zero, bodyR, rimPaint);
    }

    // 6. Facial features (cheeks, whiskers, eyes, nose & mouth)
    _drawFace(
      canvas,
      tier: tier,
      data: data,
      r: bodyR,
      strokeW: strokeW,
      isBlinking: isBlinking,
    );

    // 7. Signature front/top accessories
    if (tier == 7) {
      _drawBowTie(canvas, r: bodyR, strokeW: strokeW);
    } else if (tier == 8) {
      _drawMatchaLeaf(canvas, r: bodyR, strokeW: strokeW);
    } else if (tier == 10) {
      _drawTaiyaki(canvas, r: bodyR, strokeW: strokeW);
    } else if (tier == 11) {
      _drawCrown(canvas, r: bodyR, strokeW: strokeW);
    }

    canvas.restore();
  }

  static void _drawSilhouette(
    Canvas canvas, {
    required int tier,
    required double radius,
  }) {
    final fill = Paint()..color = const Color(0xFFDCC7B0);
    final stroke = Paint()
      ..color = const Color(0xFFB39478)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.08;

    _drawEarPairPaths(canvas, radius, fill, stroke, drawInner: false);
    if (tier == 9) {
      final path = _buildFluffyPath(radius);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    } else {
      canvas.drawCircle(Offset.zero, radius, fill);
      canvas.drawCircle(Offset.zero, radius, stroke);
    }

    // Cute '?' badge in the center
    final tp = TextPainter(
      text: TextSpan(
        text: '?',
        style: TextStyle(
          color: const Color(0xFF9E7B5E),
          fontSize: radius * 0.95,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
  }

  static void _drawCurledTail(
    Canvas canvas,
    double r,
    Color base,
    Color stripe,
    double strokeW,
  ) {
    final tailPath = Path()
      ..moveTo(r * 0.78, r * 0.35)
      ..quadraticBezierTo(r * 1.18, r * 0.12, r * 1.06, -r * 0.25);

    canvas.drawPath(
      tailPath,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.28 + strokeW
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      tailPath,
      Paint()
        ..color = base
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.22
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(r * 1.04, -r * 0.14),
      r * 0.07,
      Paint()..color = stripe,
    );
  }

  static void _drawEars(
    Canvas canvas, {
    required int tier,
    required CatTierData data,
    required double r,
    required double strokeW,
  }) {
    Color leftColor = data.primaryColor;
    Color rightColor = data.primaryColor;

    if (tier == 5) {
      // Calico: dark left ear, orange right ear
      leftColor = data.accentColor;
      rightColor = data.secondaryColor;
    } else if (tier == 6 || tier == 9) {
      // Siamese & Ragdoll: velvety cocoa ears
      leftColor = data.secondaryColor;
      rightColor = data.secondaryColor;
    }

    final strokePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeJoin = StrokeJoin.round;

    _drawSingleEar(
      canvas,
      r: r,
      side: -1,
      outerColor: leftColor,
      innerColor: const Color(0xFFFFC5CE),
      strokePaint: strokePaint,
    );
    _drawSingleEar(
      canvas,
      r: r,
      side: 1,
      outerColor: rightColor,
      innerColor: const Color(0xFFFFC5CE),
      strokePaint: strokePaint,
    );
  }

  static void _drawEarPairPaths(
    Canvas canvas,
    double r,
    Paint fill,
    Paint stroke, {
    bool drawInner = true,
  }) {
    for (final side in const [-1.0, 1.0]) {
      final path = _earPath(r, side);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }
  }

  static Path _earPath(double r, double side) {
    final baseOuter = Offset(side * r * 0.80, -r * 0.42);
    final tip = Offset(side * r * 0.64, -r * 1.14);
    final baseInner = Offset(side * r * 0.18, -r * 0.82);

    return Path()
      ..moveTo(baseOuter.dx, baseOuter.dy)
      ..quadraticBezierTo(
        side * r * 0.84,
        -r * 0.92,
        tip.dx,
        tip.dy,
      )
      ..quadraticBezierTo(
        side * r * 0.36,
        -r * 1.08,
        baseInner.dx,
        baseInner.dy,
      )
      ..close();
  }

  static void _drawSingleEar(
    Canvas canvas, {
    required double r,
    required double side,
    required Color outerColor,
    required Color innerColor,
    required Paint strokePaint,
  }) {
    final outerPath = _earPath(r, side);
    canvas.drawPath(outerPath, Paint()..color = outerColor);
    canvas.drawPath(outerPath, strokePaint);

    // Cute soft pink inner ear triangle
    final innerPath = Path()
      ..moveTo(side * r * 0.68, -r * 0.56)
      ..quadraticBezierTo(side * r * 0.62, -r * 0.94, side * r * 0.34, -r * 0.78)
      ..close();
    canvas.drawPath(innerPath, Paint()..color = innerColor.withValues(alpha: 0.82));
  }

  static void _drawStandardBody(
    Canvas canvas, {
    required int tier,
    required CatTierData data,
    required double r,
    required double strokeW,
  }) {
    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    final gradient = RadialGradient(
      center: const Alignment(-0.28, -0.32),
      radius: 1.05,
      colors: [
        Color.lerp(data.primaryColor, Colors.white, 0.25)!,
        data.primaryColor,
        Color.lerp(data.primaryColor, data.secondaryColor, tier == 1 ? 0.35 : 0.22)!,
      ],
      stops: const [0.0, 0.65, 1.0],
    );
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()..shader = gradient.createShader(rect),
    );
  }

  static Path _buildFluffyPath(double r) {
    final path = Path();
    const lobes = 16;
    for (var i = 0; i < lobes; i++) {
      final a1 = (i / lobes) * math.pi * 2;
      final aMid = ((i + 0.5) / lobes) * math.pi * 2;
      final a2 = ((i + 1) / lobes) * math.pi * 2;
      final p1 = Offset(math.cos(a1) * r * 0.91, math.sin(a1) * r * 0.91);
      final ctrl = Offset(math.cos(aMid) * r * 1.02, math.sin(aMid) * r * 1.02);
      final p2 = Offset(math.cos(a2) * r * 0.91, math.sin(a2) * r * 0.91);
      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      }
      path.quadraticBezierTo(ctrl.dx, ctrl.dy, p2.dx, p2.dy);
    }
    path.close();
    return path;
  }

  static void _drawFluffyRagdollBody(
    Canvas canvas, {
    required CatTierData data,
    required double r,
    required double strokeW,
  }) {
    final path = _buildFluffyPath(r);
    final rect = Rect.fromCircle(center: Offset.zero, radius: r * 1.08);
    final grad = RadialGradient(
      center: const Alignment(-0.25, -0.35),
      radius: 1.05,
      colors: [
        Colors.white,
        data.primaryColor,
        const Color(0xFFE7D3BE),
      ],
    );
    canvas.drawPath(path, Paint()..shader = grad.createShader(rect));
  }

  static void _drawMarkings(
    Canvas canvas, {
    required int tier,
    required CatTierData data,
    required double r,
  }) {
    switch (tier) {
      case 2:
        // Soft belly/chin crescent for Gray Mochi
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, r * 0.65), width: r * 1.2, height: r * 0.7),
          Paint()..color = data.accentColor.withValues(alpha: 0.45),
        );
      case 3:
      case 4:
      case 10:
      case 11:
        // Tabby forehead stripes (3 soft vertical/curved strokes)
        final stripeColor = tier == 11
            ? const Color(0xFFDF9E38).withValues(alpha: 0.55)
            : data.secondaryColor.withValues(alpha: 0.75);
        final stripePaint = Paint()
          ..color = stripeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.11
          ..strokeCap = StrokeCap.round;

        // Center stripe
        canvas.drawLine(Offset(0, -r * 0.98), Offset(0, -r * 0.62), stripePaint);
        // Side forehead stripes
        canvas.drawLine(
          Offset(-r * 0.24, -r * 0.94),
          Offset(-r * 0.19, -r * 0.68),
          stripePaint,
        );
        canvas.drawLine(
          Offset(r * 0.24, -r * 0.94),
          Offset(r * 0.19, -r * 0.68),
          stripePaint,
        );

        // Side cheek stripes for Tabby / Tangerine / Golden
        for (final side in const [-1.0, 1.0]) {
          canvas.drawLine(
            Offset(side * r * 0.98, -r * 0.05),
            Offset(side * r * 0.70, -r * 0.02),
            stripePaint..strokeWidth = r * 0.09,
          );
          canvas.drawLine(
            Offset(side * r * 0.98, r * 0.18),
            Offset(side * r * 0.73, r * 0.16),
            stripePaint,
          );
        }
      case 5:
        // Calico patches: charcoal top-left & warm tangerine top-right
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(-r * 0.58, -r * 0.52),
            width: r * 1.05,
            height: r * 0.95,
          ),
          Paint()..color = data.accentColor,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(r * 0.60, -r * 0.44),
            width: r * 1.0,
            height: r * 0.92,
          ),
          Paint()..color = data.secondaryColor,
        );
      case 6:
        // Siamese soft cocoa oval mask in center of face
        final maskRect = Rect.fromCenter(
          center: Offset(0, r * 0.04),
          width: r * 1.18,
          height: r * 0.90,
        );
        canvas.drawOval(
          maskRect,
          Paint()
            ..shader = RadialGradient(
              colors: [
                data.secondaryColor.withValues(alpha: 0.92),
                data.secondaryColor.withValues(alpha: 0.62),
                data.primaryColor.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.72, 1.0],
            ).createShader(maskRect),
        );
      case 7:
        // Tuxedo snowy muzzle & chest triangle
        final blazePath = Path()
          ..moveTo(0, -r * 0.08)
          ..quadraticBezierTo(-r * 0.68, r * 0.25, -r * 0.56, r * 1.05)
          ..lineTo(r * 0.56, r * 1.05)
          ..quadraticBezierTo(r * 0.68, r * 0.25, 0, -r * 0.08)
          ..close();
        canvas.drawPath(blazePath, Paint()..color = data.secondaryColor);
      case 8:
        // Matcha cream swirl belly & soft matcha dust top
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, r * 0.62), width: r * 1.32, height: r * 0.84),
          Paint()..color = data.accentColor.withValues(alpha: 0.75),
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: r),
          -math.pi * 0.85,
          math.pi * 0.70,
          false,
          Paint()
            ..color = data.secondaryColor.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.26,
        );
      case 9:
        // Ragdoll velvety brown face mask + subtle bottom paws
        final maskRect = Rect.fromCenter(
          center: Offset(0, -r * 0.06),
          width: r * 1.02,
          height: r * 0.78,
        );
        canvas.drawOval(
          maskRect,
          Paint()
            ..shader = RadialGradient(
              colors: [
                data.secondaryColor.withValues(alpha: 0.88),
                data.secondaryColor.withValues(alpha: 0.52),
                data.primaryColor.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.72, 1.0],
            ).createShader(maskRect),
        );
    }
  }

  static void _drawGlossAndShadow(Canvas canvas, {required double r}) {
    // Subtle bottom warm bounce shadow for 3D mochi squishiness
    canvas.drawArc(
      Rect.fromCircle(center: Offset(0, -r * 0.05), radius: r * 0.96),
      math.pi * 0.15,
      math.pi * 0.70,
      false,
      Paint()
        ..color = const Color(0x1E6D4329)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.16
        ..strokeCap = StrokeCap.round,
    );

    // Top-left kawaii mochi shine oval
    canvas.save();
    canvas.translate(-r * 0.36, -r * 0.44);
    canvas.rotate(-0.52);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 0.36, height: r * 0.17),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();
  }

  static void _drawFace(
    Canvas canvas, {
    required int tier,
    required CatTierData data,
    required double r,
    required double strokeW,
    required bool isBlinking,
  }) {
    final eyeY = tier == 9 ? -r * 0.08 : -r * 0.02;
    final eyeX = r * 0.32;
    final faceStroke = r * 0.065;

    // Rosy cheeks
    final cheekPaint = Paint()..color = data.cheekColor.withValues(alpha: 0.72);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-r * 0.52, eyeY + r * 0.19), width: r * 0.28, height: r * 0.16),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(r * 0.52, eyeY + r * 0.19), width: r * 0.28, height: r * 0.16),
      cheekPaint,
    );

    // Tiny kawaii whiskers
    final whiskerPaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = faceStroke * 0.72
      ..strokeCap = StrokeCap.round;
    for (final side in const [-1.0, 1.0]) {
      canvas.drawLine(
        Offset(side * r * 0.58, eyeY + r * 0.10),
        Offset(side * r * 0.78, eyeY + r * 0.06),
        whiskerPaint,
      );
      canvas.drawLine(
        Offset(side * r * 0.58, eyeY + r * 0.22),
        Offset(side * r * 0.78, eyeY + r * 0.25),
        whiskerPaint,
      );
    }

    // Eyes tailored per tier
    final eyePaint = Paint()..color = outlineColor;
    final arcPaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = faceStroke
      ..strokeCap = StrokeCap.round;

    if (isBlinking || tier == 2) {
      // Sleepy happy closed arcs (u u)
      for (final side in const [-1.0, 1.0]) {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(side * eyeX, eyeY), width: r * 0.24, height: r * 0.18),
          0.15,
          math.pi - 0.3,
          false,
          arcPaint,
        );
      }
    } else if (tier == 3) {
      // Sakura Tabby: left sparkly dot, right happy wink!
      _drawSparkleEye(canvas, Offset(-eyeX, eyeY), r * 0.105, eyePaint);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(eyeX, eyeY + r * 0.03), width: r * 0.24, height: r * 0.18),
        math.pi + 0.2,
        math.pi - 0.4,
        false,
        arcPaint,
      );
    } else if (tier == 4 || tier == 8) {
      // Happy upward squinting eyes (^ ^)
      for (final side in const [-1.0, 1.0]) {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(side * eyeX, eyeY + r * 0.05), width: r * 0.24, height: r * 0.20),
          math.pi + 0.22,
          math.pi - 0.44,
          false,
          arcPaint,
        );
      }
    } else if (tier == 9) {
      // Ragdoll dreamy sky-blue eyes
      for (final side in const [-1.0, 1.0]) {
        final pos = Offset(side * eyeX, eyeY);
        canvas.drawCircle(pos, r * 0.115, Paint()..color = const Color(0xFF473026));
        canvas.drawCircle(pos + Offset(0, r * 0.02), r * 0.075, Paint()..color = data.accentColor);
        canvas.drawCircle(pos + Offset(-r * 0.035, -r * 0.035), r * 0.04, Paint()..color = Colors.white);
      }
    } else if (tier == 10) {
      // Golden Taiyaki big starry shiny eyes
      for (final side in const [-1.0, 1.0]) {
        final pos = Offset(side * eyeX, eyeY);
        canvas.drawCircle(pos, r * 0.115, eyePaint);
        canvas.drawCircle(pos + Offset(-r * 0.035, -r * 0.035), r * 0.045, Paint()..color = Colors.white);
        canvas.drawCircle(pos + Offset(r * 0.03, r * 0.035), r * 0.022, Paint()..color = Colors.white);
      }
    } else {
      // Classic adorable glossy dot eyes (White Bean, Calico, Siamese, Tuxedo, Royal King)
      for (final side in const [-1.0, 1.0]) {
        _drawSparkleEye(canvas, Offset(side * eyeX, eyeY), r * 0.10, eyePaint);
      }
    }

    // Mouth & tiny nose
    final mouthY = eyeY + r * 0.14;
    if (tier == 6) {
      // Siamese cute tiny surprised 'o' mouth
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, mouthY + r * 0.06), width: r * 0.15, height: r * 0.18),
        Paint()..color = const Color(0xFFE97987),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, mouthY + r * 0.06), width: r * 0.15, height: r * 0.18),
        arcPaint..strokeWidth = faceStroke * 0.8,
      );
    } else if (tier == 3 || tier == 5) {
      // Open happy tongue smile (ω with pink tongue)
      final tongueRect = Rect.fromCenter(
        center: Offset(0, mouthY + r * 0.07),
        width: r * 0.16,
        height: r * 0.15,
      );
      canvas.drawArc(tongueRect, 0, math.pi, true, Paint()..color = const Color(0xFFFF7A93));
      _drawWCatMouth(canvas, Offset(0, mouthY), r * 0.11, arcPaint);
    } else {
      // Classic ':3' / 'ω' kawaii cat mouth
      _drawWCatMouth(canvas, Offset(0, mouthY), r * 0.105, arcPaint);
    }

    // Tiny triangular nose
    canvas.drawCircle(
      Offset(0, mouthY - r * 0.035),
      r * 0.044,
      Paint()..color = tier == 6 || tier == 9 ? const Color(0xFF473026) : outlineColor,
    );
  }

  static void _drawSparkleEye(Canvas canvas, Offset center, double eyeR, Paint eyePaint) {
    canvas.drawCircle(center, eyeR, eyePaint);
    canvas.drawCircle(
      center + Offset(-eyeR * 0.34, -eyeR * 0.32),
      eyeR * 0.36,
      Paint()..color = Colors.white,
    );
  }

  static void _drawWCatMouth(Canvas canvas, Offset center, double w, Paint paint) {
    final path = Path()
      ..moveTo(center.dx - w * 1.15, center.dy)
      ..quadraticBezierTo(center.dx - w * 0.55, center.dy + w * 0.95, center.dx, center.dy + w * 0.12)
      ..quadraticBezierTo(center.dx + w * 0.55, center.dy + w * 0.95, center.dx + w * 1.15, center.dy);
    canvas.drawPath(path, paint);
  }

  static void _drawBowTie(Canvas canvas, {required double r, required double strokeW}) {
    final center = Offset(0, r * 0.64);
    final fill = Paint()..color = const Color(0xFFE85D68);
    final stroke = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW * 0.72
      ..strokeJoin = StrokeJoin.round;

    final leftWing = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(center.dx - r * 0.28, center.dy - r * 0.14)
      ..lineTo(center.dx - r * 0.28, center.dy + r * 0.14)
      ..close();
    final rightWing = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(center.dx + r * 0.28, center.dy - r * 0.14)
      ..lineTo(center.dx + r * 0.28, center.dy + r * 0.14)
      ..close();

    canvas.drawPath(leftWing, fill);
    canvas.drawPath(rightWing, fill);
    canvas.drawPath(leftWing, stroke);
    canvas.drawPath(rightWing, stroke);
    canvas.drawCircle(center, r * 0.08, fill);
    canvas.drawCircle(center, r * 0.08, stroke);
  }

  static void _drawMatchaLeaf(Canvas canvas, {required double r, required double strokeW}) {
    final stroke = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW * 0.72
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Stem
    canvas.drawLine(Offset(0, -r * 0.95), Offset(0, -r * 1.15), stroke);

    // Leaf
    final leaf = Path()
      ..moveTo(0, -r * 1.12)
      ..quadraticBezierTo(r * 0.22, -r * 1.34, r * 0.34, -r * 1.12)
      ..quadraticBezierTo(r * 0.16, -r * 0.98, 0, -r * 1.12)
      ..close();
    canvas.drawPath(leaf, Paint()..color = const Color(0xFF66B357));
    canvas.drawPath(leaf, stroke);
  }

  static void _drawTaiyaki(Canvas canvas, {required double r, required double strokeW}) {
    // Cute mini Taiyaki pastry tucked at the bottom-right rim
    canvas.save();
    canvas.translate(r * 0.42, r * 0.52);
    canvas.rotate(-0.18);

    final fill = Paint()..color = const Color(0xFFF3B363);
    final stroke = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW * 0.68
      ..strokeJoin = StrokeJoin.round;

    // Fish body
    final bodyRect = Rect.fromCenter(center: Offset.zero, width: r * 0.56, height: r * 0.34);
    canvas.drawOval(bodyRect, fill);
    canvas.drawOval(bodyRect, stroke);

    // Tail fin
    final tail = Path()
      ..moveTo(r * 0.24, 0)
      ..lineTo(r * 0.40, -r * 0.14)
      ..lineTo(r * 0.40, r * 0.14)
      ..close();
    canvas.drawPath(tail, fill);
    canvas.drawPath(tail, stroke);

    // Eye & waffle scale marks
    canvas.drawCircle(Offset(-r * 0.14, -r * 0.03), r * 0.03, Paint()..color = outlineColor);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(r * 0.04, 0), width: r * 0.12, height: r * 0.14),
      -math.pi * 0.4,
      math.pi * 0.8,
      false,
      stroke..strokeWidth = strokeW * 0.45,
    );
    canvas.restore();
  }

  static void _drawCrown(Canvas canvas, {required double r, required double strokeW}) {
    final crown = Path()
      ..moveTo(-r * 0.30, -r * 0.86)
      ..lineTo(-r * 0.36, -r * 1.24)
      ..lineTo(-r * 0.14, -r * 1.06)
      ..lineTo(0, -r * 1.32)
      ..lineTo(r * 0.14, -r * 1.06)
      ..lineTo(r * 0.36, -r * 1.24)
      ..lineTo(r * 0.30, -r * 0.86)
      ..close();

    final grad = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFF176), Color(0xFFFFB74D)],
    ).createShader(Rect.fromLTWH(-r * 0.36, -r * 1.32, r * 0.72, r * 0.46));

    canvas.drawPath(crown, Paint()..shader = grad);
    canvas.drawPath(
      crown,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 0.75
        ..strokeJoin = StrokeJoin.round,
    );

    // Ruby gem in crown center
    canvas.drawCircle(
      Offset(0, -r * 0.99),
      r * 0.06,
      Paint()..color = const Color(0xFFFF5E7E),
    );
  }
}

/// Reusable Flutter widget for rendering any of the 11 mochi cats cleanly in HUD / Cat Book.
class MochiCatWidget extends StatelessWidget {
  const MochiCatWidget({
    super.key,
    required this.tier,
    required this.size,
    this.silhouette = false,
  });

  final int tier;
  final double size;
  final bool silhouette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MochiCatCustomPainter(
          tier: tier,
          silhouette: silhouette,
        ),
      ),
    );
  }
}

class _MochiCatCustomPainter extends CustomPainter {
  const _MochiCatCustomPainter({
    required this.tier,
    required this.silhouette,
  });

  final int tier;
  final bool silhouette;

  @override
  void paint(Canvas canvas, Size size) {
    // Leave generous headroom for ears / crown / matcha leaf
    final radius = math.min(size.width, size.height) * 0.38;
    final center = Offset(size.width / 2, size.height * 0.56);
    MochiCatArt.drawCat(
      canvas,
      tier: tier,
      center: center,
      radius: radius,
      silhouette: silhouette,
    );
  }

  @override
  bool shouldRepaint(covariant _MochiCatCustomPainter oldDelegate) =>
      oldDelegate.tier != tier || oldDelegate.silhouette != silhouette;
}
