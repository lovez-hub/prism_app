import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/painting.dart';

import '../../core/stable_hash.dart';
import '../../data/models/generation_options.dart';

/// What a shape looks like. Kept deliberately small — a handful of primitives
/// combined with per-style palettes covers a surprising amount of ground.
enum ArtShapeKind { blob, disc, ring, bar, triangle, streak, arc, band }

class ArtShape {
  const ArtShape({
    required this.kind,
    required this.center,
    required this.size,
    required this.rotation,
    required this.color,
    required this.opacity,
    required this.blur,
    required this.stroke,
    required this.glow,
  });

  /// Normalised (0..1) position inside the canvas.
  final Offset center;

  /// Normalised against the shorter canvas side.
  final double size;

  final ArtShapeKind kind;
  final double rotation;
  final Color color;
  final double opacity;
  final double blur;
  final double stroke;
  final bool glow;
}

/// A fully resolved, deterministic description of one artwork.
///
/// Building it is pure and cheap, but it still gets memoised because history
/// grids paint dozens of thumbnails at once.
class ArtworkRecipe {
  ArtworkRecipe({
    required this.background,
    required this.backgroundAngle,
    required this.shapes,
    required this.vignette,
    required this.grain,
    required this.letterbox,
    required this.isDarkCanvas,
  });

  final List<Color> background;
  final double backgroundAngle;
  final List<ArtShape> shapes;
  final double vignette;
  final double grain;
  final bool letterbox;
  final bool isDarkCanvas;

  static const _cacheLimit = 128;
  static final Map<String, ArtworkRecipe> _cache = {};

  static ArtworkRecipe of({
    required String prompt,
    required int seed,
    required GenerationOptions options,
  }) {
    final key =
        '$seed|${options.style.name}|${options.quality.name}|'
        '${options.ratio.name}|${options.creativity}|'
        '${stableHash(prompt)}';
    final recipe =
        _cache.remove(key) ??
        _build(prompt: prompt, seed: seed, options: options);
    if (_cache.length == _cacheLimit) _cache.remove(_cache.keys.first);
    _cache[key] = recipe;
    return recipe;
  }

  static ArtworkRecipe _build({
    required String prompt,
    required int seed,
    required GenerationOptions options,
  }) {
    final random = Random(seed ^ stableHash(prompt));
    final palette = _palettes[options.style]!;
    final creativity = options.creativity.clamp(0.0, 1.0);

    // A tall or wide frame needs more elements to avoid looking empty.
    final ratio = options.ratio.value;
    final elongation = ratio > 1 ? ratio : 1 / ratio;

    // Quality buys detail; creativity buys clutter and asymmetry.
    final count =
        (palette.baseCount *
                options.quality.detailFactor *
                (0.7 + creativity) *
                (0.8 + elongation * 0.35))
            .round()
            .clamp(3, 48);

    final shapes = <ArtShape>[];

    // Scene styles get a ground plane and a light source before anything
    // random, so they read as a landscape rather than a smear.
    if (palette.scene) {
      shapes.add(
        ArtShape(
          kind: ArtShapeKind.band,
          center: Offset(0.5, 0.58 + random.nextDouble() * 0.16),
          size: 0.5,
          rotation: 0,
          color: _jitter(palette.colors.last, random, creativity * 0.5),
          opacity: 0.85,
          blur: palette.blur * 0.6,
          stroke: 0,
          glow: false,
        ),
      );
      shapes.add(
        ArtShape(
          kind: ArtShapeKind.disc,
          center: Offset(
            0.25 + random.nextDouble() * 0.5,
            0.18 + random.nextDouble() * 0.18,
          ),
          size: 0.2 + random.nextDouble() * 0.16,
          rotation: 0,
          color: _jitter(palette.colors.first, random, creativity * 0.4),
          opacity: 0.9,
          blur: palette.blur * 0.25,
          stroke: 0,
          glow: false,
        ),
      );
    }

    for (var i = 0; i < count; i++) {
      final kind = palette.kinds[random.nextInt(palette.kinds.length)];
      // Later shapes trend smaller: big anchors first, then detail on top.
      final progress = i / count;
      final size = lerpDouble(
        palette.maxSize,
        palette.minSize,
        progress * progress,
      )!;
      final spread = 0.18 + creativity * 0.34;
      shapes.add(
        ArtShape(
          kind: kind,
          center: Offset(
            0.5 + (random.nextDouble() - 0.5) * 2 * spread * 1.5,
            0.5 + (random.nextDouble() - 0.5) * 2 * spread * 1.5,
          ),
          size: size * (0.7 + random.nextDouble() * 0.6),
          rotation: (random.nextDouble() - 0.5) * pi * (0.3 + creativity),
          color: _jitter(
            palette.colors[random.nextInt(palette.colors.length)],
            random,
            creativity,
          ),
          opacity: lerpDouble(
            palette.minOpacity,
            palette.maxOpacity,
            random.nextDouble(),
          )!,
          blur: palette.blur * (0.4 + random.nextDouble()),
          stroke: palette.stroke,
          glow: palette.glow,
        ),
      );
    }

    return ArtworkRecipe(
      background: palette.background,
      backgroundAngle: random.nextDouble() * pi * 2,
      shapes: shapes,
      vignette: palette.vignette,
      grain: palette.grain * (0.6 + options.quality.detailFactor * 0.2),
      letterbox: palette.letterbox,
      isDarkCanvas: palette.isDark,
    );
  }

  /// Nudges hue/lightness so two images in the same style never look identical.
  static Color _jitter(Color base, Random random, double creativity) {
    final hsl = HSLColor.fromColor(base);
    final hueShift = (random.nextDouble() - 0.5) * 60 * creativity;
    final lightShift = (random.nextDouble() - 0.5) * 0.12 * creativity;
    return hsl
        .withHue((hsl.hue + hueShift) % 360)
        .withLightness((hsl.lightness + lightShift).clamp(0.12, 0.92))
        .toColor();
  }
}

class _StylePalette {
  const _StylePalette({
    required this.background,
    required this.colors,
    required this.kinds,
    required this.baseCount,
    required this.minSize,
    required this.maxSize,
    required this.minOpacity,
    required this.maxOpacity,
    required this.blur,
    required this.vignette,
    required this.grain,
    this.stroke = 0,
    this.glow = false,
    this.letterbox = false,
    this.isDark = false,
    this.scene = false,
  });

  final List<Color> background;
  final List<Color> colors;
  final List<ArtShapeKind> kinds;
  final int baseCount;
  final double minSize;
  final double maxSize;
  final double minOpacity;
  final double maxOpacity;
  final double blur;
  final double vignette;
  final double grain;
  final double stroke;
  final bool glow;
  final bool letterbox;
  final bool isDark;

  /// Lays down a horizon and a light source before the random elements.
  final bool scene;
}

const _palettes = <ArtStyle, _StylePalette>{
  ArtStyle.photoreal: _StylePalette(
    background: [Color(0xFFD6E4F0), Color(0xFFF0D6B4), Color(0xFF8A7B6B)],
    colors: [
      Color(0xFFFFF3DA),
      Color(0xFFD79A5B),
      Color(0xFF7E9484),
      Color(0xFF33414D),
      Color(0xFF2E2A26),
    ],
    kinds: [ArtShapeKind.blob, ArtShapeKind.disc, ArtShapeKind.streak],
    baseCount: 8,
    minSize: 0.1,
    maxSize: 0.5,
    minOpacity: 0.4,
    maxOpacity: 0.85,
    blur: 11,
    vignette: 0.38,
    grain: 0.09,
    isDark: true,
    scene: true,
  ),
  ArtStyle.illustration: _StylePalette(
    background: [Color(0xFFFDF3E3), Color(0xFFFAE3C8)],
    colors: [
      Color(0xFFFF6B6B),
      Color(0xFFFFC93C),
      Color(0xFF4D96FF),
      Color(0xFF3BB273),
      Color(0xFF1A1A2E),
    ],
    kinds: [
      ArtShapeKind.disc,
      ArtShapeKind.triangle,
      ArtShapeKind.bar,
      ArtShapeKind.ring,
    ],
    baseCount: 9,
    minSize: 0.12,
    maxSize: 0.7,
    minOpacity: 0.85,
    maxOpacity: 1,
    blur: 0,
    vignette: 0,
    grain: 0.05,
  ),
  ArtStyle.anime: _StylePalette(
    background: [Color(0xFFFFC1DD), Color(0xFF9B7BEA), Color(0xFF2B2D6E)],
    colors: [
      Color(0xFFFFE7F3),
      Color(0xFFFFFFFF),
      Color(0xFFFFE08A),
      Color(0xFF7DF9FF),
      Color(0xFFFF7EB6),
    ],
    kinds: [ArtShapeKind.disc, ArtShapeKind.blob, ArtShapeKind.streak],
    baseCount: 9,
    minSize: 0.08,
    maxSize: 0.52,
    minOpacity: 0.45,
    maxOpacity: 0.95,
    blur: 7,
    vignette: 0.18,
    grain: 0.04,
    scene: true,
  ),
  ArtStyle.minimal: _StylePalette(
    background: [Color(0xFFF4F1EA), Color(0xFFE9E4DA)],
    colors: [Color(0xFF14110F), Color(0xFFE63946), Color(0xFFBFB8AC)],
    kinds: [ArtShapeKind.disc, ArtShapeKind.bar, ArtShapeKind.arc],
    baseCount: 4,
    minSize: 0.16,
    maxSize: 0.72,
    minOpacity: 0.9,
    maxOpacity: 1,
    blur: 0,
    vignette: 0,
    grain: 0.02,
  ),
  ArtStyle.cinematic: _StylePalette(
    background: [Color(0xFF06131C), Color(0xFF10323F), Color(0xFF1B4B5A)],
    colors: [
      Color(0xFF2A7F8F),
      Color(0xFFFF8C42),
      Color(0xFFFFC17A),
      Color(0xFF0E2733),
      Color(0xFF63C7D6),
    ],
    kinds: [ArtShapeKind.streak, ArtShapeKind.blob, ArtShapeKind.disc],
    baseCount: 9,
    minSize: 0.09,
    maxSize: 0.6,
    minOpacity: 0.35,
    maxOpacity: 0.85,
    blur: 16,
    vignette: 0.7,
    grain: 0.13,
    letterbox: true,
    isDark: true,
    scene: true,
  ),
  ArtStyle.render3d: _StylePalette(
    background: [Color(0xFFEDF1F7), Color(0xFFD8DFEC)],
    colors: [
      Color(0xFFFF9AA2),
      Color(0xFFB5EAD7),
      Color(0xFFC7CEEA),
      Color(0xFFFFDAC1),
      Color(0xFF8E9AAF),
    ],
    kinds: [ArtShapeKind.disc, ArtShapeKind.ring, ArtShapeKind.blob],
    baseCount: 9,
    minSize: 0.14,
    maxSize: 0.62,
    minOpacity: 0.85,
    maxOpacity: 1,
    blur: 4,
    vignette: 0.18,
    grain: 0.03,
  ),
  ArtStyle.watercolor: _StylePalette(
    background: [Color(0xFFF8F3E8), Color(0xFFF1E8D8)],
    colors: [
      Color(0xFF4C6EF5),
      Color(0xFFE8590C),
      Color(0xFF2F9E44),
      Color(0xFFC2255C),
      Color(0xFF9C36B5),
    ],
    kinds: [ArtShapeKind.blob, ArtShapeKind.arc],
    baseCount: 11,
    minSize: 0.13,
    maxSize: 0.6,
    minOpacity: 0.2,
    maxOpacity: 0.5,
    blur: 12,
    vignette: 0.1,
    grain: 0.22,
  ),
  ArtStyle.neonNoir: _StylePalette(
    background: [Color(0xFF05060E), Color(0xFF0D0A22), Color(0xFF160B2B)],
    colors: [
      Color(0xFFFF2E97),
      Color(0xFF00F0FF),
      Color(0xFF7B2FF7),
      Color(0xFFFFFFFF),
      Color(0xFFFFC300),
    ],
    kinds: [
      ArtShapeKind.bar,
      ArtShapeKind.ring,
      ArtShapeKind.streak,
      ArtShapeKind.disc,
    ],
    baseCount: 11,
    minSize: 0.08,
    maxSize: 0.78,
    minOpacity: 0.55,
    maxOpacity: 1,
    blur: 0,
    vignette: 0.6,
    grain: 0.12,
    stroke: 3,
    glow: true,
    isDark: true,
  ),
};
