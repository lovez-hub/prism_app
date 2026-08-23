import 'dart:math';
import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

import 'artwork_recipe.dart';

/// Draws an [ArtworkRecipe]. Everything here is deterministic: the same recipe
/// always produces the same pixels, which is what lets the library redraw
/// images after a restart without storing any bitmaps.
class ArtworkPainter extends CustomPainter {
  const ArtworkPainter({required this.recipe, required this.watermarked});

  final ArtworkRecipe recipe;
  final bool watermarked;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.clipRect(bounds);
    _paintBackground(canvas, size, bounds);

    for (final shape in recipe.shapes) {
      _paintShape(canvas, size, shape);
    }

    if (recipe.letterbox) _paintLetterbox(canvas, size);
    if (recipe.vignette > 0) _paintVignette(canvas, size, bounds);
    if (recipe.grain > 0) _paintGrain(canvas, size);
    if (watermarked) _paintWatermark(canvas, size);
  }

  void _paintBackground(Canvas canvas, Size size, Rect bounds) {
    final angle = recipe.backgroundAngle;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(cos(angle), sin(angle)),
          end: Alignment(-cos(angle), -sin(angle)),
          colors: recipe.background,
        ).createShader(bounds),
    );
  }

  void _paintShape(Canvas canvas, Size size, ArtShape shape) {
    final unit = size.shortestSide;
    final center = Offset(
      shape.center.dx * size.width,
      shape.center.dy * size.height,
    );
    final radius = shape.size * unit / 2;
    final color = shape.color.withValues(alpha: shape.opacity);

    final paint = Paint()..color = color;
    if (shape.blur > 0) {
      paint.maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        shape.blur * unit / 400,
      );
    }
    if (shape.stroke > 0) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = shape.stroke * unit / 400
        ..strokeCap = StrokeCap.round;
    }

    if (shape.glow) {
      // A wide, faint copy underneath sells the neon.
      canvas.drawPath(
        _pathFor(shape, center, radius),
        Paint()
          ..color = color.withValues(alpha: shape.opacity * 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = shape.stroke * unit / 90
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit / 45),
      );
    }

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(shape.rotation);
    canvas.translate(-center.dx, -center.dy);

    switch (shape.kind) {
      case ArtShapeKind.disc:
        if (!shape.glow && shape.stroke == 0) {
          // Radial falloff reads as a lit volume rather than a flat dot.
          paint.shader = RadialGradient(
            colors: [
              _lighten(color, 0.18),
              color,
              color.withValues(alpha: shape.opacity * 0.75),
            ],
            stops: const [0, 0.65, 1],
            center: const Alignment(-0.35, -0.4),
          ).createShader(Rect.fromCircle(center: center, radius: radius));
        }
        canvas.drawCircle(center, radius, paint);
      case ArtShapeKind.blob:
        canvas.drawPath(_blobPath(center, radius, shape), paint);
      case ArtShapeKind.ring:
        canvas.drawCircle(
          center,
          radius,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(shape.stroke, 6) * unit / 400,
        );
      case ArtShapeKind.bar:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: center,
              width: radius * 2,
              height: radius * 0.34,
            ),
            Radius.circular(radius * 0.17),
          ),
          paint,
        );
      case ArtShapeKind.triangle:
        canvas.drawPath(_trianglePath(center, radius), paint);
      case ArtShapeKind.streak:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: center,
              width: radius * 3,
              height: radius * 0.12,
            ),
            Radius.circular(radius * 0.06),
          ),
          paint,
        );
      case ArtShapeKind.band:
        // A ground plane: soft at the horizon, solid to the bottom edge.
        final top = center.dy;
        canvas.drawRect(
          Rect.fromLTRB(-unit, top, size.width + unit, size.height + unit),
          paint
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: shape.opacity * 0.35),
                color,
              ],
            ).createShader(
              Rect.fromLTRB(0, top, size.width, size.height),
            ),
        );
      case ArtShapeKind.arc:
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          shape.rotation,
          pi * 1.2,
          false,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(shape.stroke, 10) * unit / 400
            ..strokeCap = StrokeCap.round,
        );
    }
    canvas.restore();
  }

  Path _pathFor(ArtShape shape, Offset center, double radius) {
    switch (shape.kind) {
      case ArtShapeKind.triangle:
        return _trianglePath(center, radius);
      case ArtShapeKind.blob:
        return _blobPath(center, radius, shape);
      case ArtShapeKind.bar:
      case ArtShapeKind.streak:
        return Path()
          ..addRect(
            Rect.fromCenter(
              center: center,
              width: radius * (shape.kind == ArtShapeKind.bar ? 2 : 3),
              height: radius * (shape.kind == ArtShapeKind.bar ? 0.34 : 0.12),
            ),
          );
      case ArtShapeKind.disc:
      case ArtShapeKind.ring:
      case ArtShapeKind.arc:
      case ArtShapeKind.band:
        return Path()..addOval(Rect.fromCircle(center: center, radius: radius));
    }
  }

  /// An organic lobed circle — the workhorse for painterly styles.
  Path _blobPath(Offset center, double radius, ArtShape shape) {
    final path = Path();
    const steps = 24;
    final lobes = 3 + (shape.size * 4).round() % 3;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps * 2 * pi;
      final wobble = 1 + 0.16 * sin(lobes * t + shape.rotation * 4);
      final point = Offset(
        center.dx + cos(t) * radius * wobble,
        center.dy + sin(t) * radius * wobble * 0.86,
      );
      i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  Path _trianglePath(Offset center, double radius) => Path()
    ..moveTo(center.dx, center.dy - radius)
    ..lineTo(center.dx + radius * 0.87, center.dy + radius * 0.5)
    ..lineTo(center.dx - radius * 0.87, center.dy + radius * 0.5)
    ..close();

  void _paintLetterbox(Canvas canvas, Size size) {
    final barHeight = size.height * 0.07;
    final paint = Paint()..color = const Color(0xFF04090D);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, barHeight), paint);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - barHeight, size.width, barHeight),
      paint,
    );
  }

  void _paintVignette(Canvas canvas, Size size, Rect bounds) {
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0x00000000),
            Colors.black.withValues(alpha: recipe.vignette),
          ],
          stops: const [0.55, 1],
        ).createShader(bounds),
    );
  }

  void _paintGrain(Canvas canvas, Size size) {
    // Seeded from the recipe so grain is stable across repaints too.
    final random = Random(recipe.shapes.length * 7919 + recipe.background.length);
    final speckCount = (size.width * size.height / 900).clamp(80, 900).round();
    final light = <Offset>[];
    final dark = <Offset>[];
    for (var i = 0; i < speckCount; i++) {
      final point = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      (random.nextBool() ? light : dark).add(point);
    }
    final radius = max(size.shortestSide / 320, 0.6);
    canvas.drawPoints(
      PointMode.points,
      light,
      Paint()
        ..color = Colors.white.withValues(alpha: recipe.grain * 0.5)
        ..strokeWidth = radius
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPoints(
      PointMode.points,
      dark,
      Paint()
        ..color = Colors.black.withValues(alpha: recipe.grain * 0.5)
        ..strokeWidth = radius
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintWatermark(Canvas canvas, Size size) {
    final fontSize = (size.shortestSide * 0.055).clamp(9.0, 22.0);
    final painter = TextPainter(
      text: TextSpan(
        text: 'PRISM',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: fontSize * 0.28,
          color: Colors.white.withValues(alpha: 0.82),
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: fontSize * 0.5,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final margin = size.shortestSide * 0.055;
    painter.paint(
      canvas,
      Offset(
        size.width - painter.width - margin,
        size.height - painter.height - margin,
      ),
    );
  }

  Color _lighten(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: color.a);
  }

  @override
  bool shouldRepaint(ArtworkPainter oldDelegate) =>
      oldDelegate.recipe != recipe || oldDelegate.watermarked != watermarked;
}
